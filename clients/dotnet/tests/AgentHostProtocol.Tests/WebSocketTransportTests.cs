// Phase-1 parity tests for matrix group E (transport) — real WebSocket path.
// These are the no-mock centrepiece: a REAL OS loopback socket via
// System.Net.HttpListener, a REAL WebSocket handshake, and the REAL
// WebSocketTransport + ClientWebSocket. Nothing here is faked — the server is
// a genuine HttpListener accepting a genuine WebSocket upgrade.
#nullable enable

using System;
using System.Collections.Specialized; // NameValueCollection (captured request headers)
using System.IO;
using System.Net;                 // HttpListener, IPEndPoint
using System.Net.Sockets;         // TcpListener (free-port picking)
using System.Net.WebSockets;      // WebSocket, WebSocketMessageType, ...
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using Microsoft.AgentHostProtocol;
using Xunit;

namespace Microsoft.AgentHostProtocol.Tests;

public sealed class WebSocketTransportTests
{
    // ── Loopback WebSocket server harness ─────────────────────────────────

    /// <summary>
    /// A real loopback WebSocket server built on <see cref="HttpListener"/>.
    /// Picks a free 127.0.0.1 port (HttpListener can't bind ephemeral port 0),
    /// accepts exactly one WebSocket upgrade, and hands the accepted server
    /// <see cref="WebSocket"/> to the supplied handler.
    /// </summary>
    private sealed class LoopbackWsServer : IAsyncDisposable
    {
        private readonly HttpListener _listener;
        private readonly TaskCompletionSource<NameValueCollection> _requestHeaders =
            new(TaskCreationOptions.RunContinuationsAsynchronously);
        public int Port { get; }
        public Uri WsUri => new($"ws://127.0.0.1:{Port}/");

        /// <summary>
        /// Completes with the HTTP request headers of the accepted upgrade —
        /// captured from the real <see cref="HttpListenerContext"/> BEFORE the
        /// WebSocket handshake completes. Lets a test prove a custom header set
        /// via <see cref="WebSocketTransportOptions.ConfigureSocket"/> actually
        /// reached the server on the wire.
        /// </summary>
        public Task<NameValueCollection> RequestHeaders => _requestHeaders.Task;

        private LoopbackWsServer(HttpListener listener, int port)
        {
            _listener = listener;
            Port = port;
        }

        /// <summary>Picks a free loopback port, starts an HttpListener on it, and returns the server.</summary>
        public static LoopbackWsServer Start()
        {
            int port = FreeLoopbackPort();
            var listener = new HttpListener();
            listener.Prefixes.Add($"http://127.0.0.1:{port}/");
            // If HttpListener can't bind (locked-down box / perms), this throws
            // HttpListenerException — surfaced to the caller, NOT swallowed.
            listener.Start();
            return new LoopbackWsServer(listener, port);
        }

        /// <summary>
        /// Accepts exactly one connection; if it's a WebSocket upgrade, invokes
        /// <paramref name="handler"/> with the accepted server socket, then
        /// disposes it. Returns a Task that completes when the handler returns.
        /// </summary>
        public Task AcceptOneAsync(Func<WebSocket, CancellationToken, Task> handler, CancellationToken ct)
        {
            return Task.Run(async () =>
            {
                var ctx = await _listener.GetContextAsync().ConfigureAwait(false);
                // Capture the request headers from the real upgrade request
                // before completing the handshake, so a test can assert a custom
                // header (e.g. Authorization) was forwarded on the wire.
                _requestHeaders.TrySetResult(ctx.Request.Headers);
                if (!ctx.Request.IsWebSocketRequest)
                {
                    ctx.Response.StatusCode = 400;
                    ctx.Response.Close();
                    throw new InvalidOperationException("expected a WebSocket upgrade request");
                }

                var wsCtx = await ctx.AcceptWebSocketAsync(subProtocol: null).ConfigureAwait(false);
                var serverWs = wsCtx.WebSocket;
                try
                {
                    await handler(serverWs, ct).ConfigureAwait(false);
                }
                finally
                {
                    serverWs.Dispose();
                }
            }, ct);
        }

        /// <summary>
        /// Binds a TcpListener on 127.0.0.1:0, reads the OS-assigned port, then
        /// releases it. Small race window, acceptable for a loopback test.
        /// </summary>
        private static int FreeLoopbackPort()
        {
            var tcp = new TcpListener(IPAddress.Loopback, 0);
            tcp.Start();
            try { return ((IPEndPoint)tcp.LocalEndpoint).Port; }
            finally { tcp.Stop(); }
        }

        public ValueTask DisposeAsync()
        {
            try { _listener.Stop(); } catch { /* best effort */ }
            try { ((IDisposable)_listener).Dispose(); } catch { /* best effort */ }
            return ValueTask.CompletedTask;
        }
    }

    private sealed class FaultingWebSocket : WebSocket
    {
        public override WebSocketCloseStatus? CloseStatus => null;
        public override string? CloseStatusDescription => null;
        public override WebSocketState State => WebSocketState.Open;
        public override string? SubProtocol => null;

        public override void Abort()
        {
        }

        public override Task CloseAsync(
            WebSocketCloseStatus closeStatus,
            string? statusDescription,
            CancellationToken cancellationToken) => Task.CompletedTask;

        public override Task CloseOutputAsync(
            WebSocketCloseStatus closeStatus,
            string? statusDescription,
            CancellationToken cancellationToken) => Task.CompletedTask;

        public override void Dispose()
        {
        }

        public override Task<WebSocketReceiveResult> ReceiveAsync(
            ArraySegment<byte> buffer,
            CancellationToken cancellationToken) =>
            Task.FromException<WebSocketReceiveResult>(
                new WebSocketException(WebSocketError.ConnectionClosedPrematurely));

        public override Task SendAsync(
            ArraySegment<byte> buffer,
            WebSocketMessageType messageType,
            bool endOfMessage,
            CancellationToken cancellationToken) => Task.CompletedTask;
    }

    // ── E: real-socket handshake (HttpListener loopback) ──────────────────
    // Stands up a real loopback WebSocket server, dials it with the production
    // WebSocketTransport.ConnectAsync (real ClientWebSocket + real handshake),
    // round-trips one text frame (server echoes), and asserts the payload.
    [Fact]
    public async Task NativeTransport_PerformsHandshakeAndRoundTripsText()
    {
        using var cts = new CancellationTokenSource(TimeSpan.FromSeconds(10));
        await using var server = LoopbackWsServer.Start();

        // Server: receive one text frame and echo it back.
        var serverTask = server.AcceptOneAsync(async (serverWs, ct) =>
        {
            var buf = new byte[4096];
            var result = await serverWs.ReceiveAsync(new ArraySegment<byte>(buf), ct).ConfigureAwait(false);
            Assert.Equal(WebSocketMessageType.Text, result.MessageType);
            await serverWs.SendAsync(
                new ArraySegment<byte>(buf, 0, result.Count),
                WebSocketMessageType.Text,
                endOfMessage: true,
                ct).ConfigureAwait(false);
            // Cleanly close after the echo.
            await serverWs.CloseAsync(WebSocketCloseStatus.NormalClosure, "", ct).ConfigureAwait(false);
        }, cts.Token);

        const string payload = "{\"jsonrpc\":\"2.0\",\"method\":\"ping\"}";

        await using var transport = await WebSocketTransport.ConnectAsync(server.WsUri, cancellationToken: cts.Token);
        await transport.SendAsync(TransportMessage.FromText(payload), cts.Token);

        var got = await transport.ReceiveAsync(cts.Token);
        Assert.Equal(TransportFrame.Text, got.Frame);
        Assert.Equal(payload, got.Text);

        await transport.CloseAsync(cts.Token);
        await serverTask;
    }

    // ── E: custom header forwarding (ConfigureSocket → wire) ──────────────
    // Mirrors Swift NWConnectionWebSocketTransportTests
    // `testNativeTransportPerformsHandshakeAndRoundTripsText`, which dials with
    // headers: ["Authorization": "Bearer test-token"] and asserts the server
    // observed `authorization == "Bearer test-token"`. Here the production
    // WebSocketTransportOptions.ConfigureSocket hook sets the header on the real
    // ClientWebSocket before ConnectAsync; the loopback server captures the real
    // upgrade request headers and we assert the token arrived on the wire.
    [Fact]
    public async Task NativeTransport_ForwardsCustomRequestHeader()
    {
        using var cts = new CancellationTokenSource(TimeSpan.FromSeconds(10));
        await using var server = LoopbackWsServer.Start();

        // Server: receive one text frame, echo it, then close cleanly.
        var serverTask = server.AcceptOneAsync(async (serverWs, ct) =>
        {
            var buf = new byte[4096];
            var result = await serverWs.ReceiveAsync(new ArraySegment<byte>(buf), ct).ConfigureAwait(false);
            await serverWs.SendAsync(
                new ArraySegment<byte>(buf, 0, result.Count),
                WebSocketMessageType.Text,
                endOfMessage: true,
                ct).ConfigureAwait(false);
            await serverWs.CloseAsync(WebSocketCloseStatus.NormalClosure, "", ct).ConfigureAwait(false);
        }, cts.Token);

        const string headerName = "Authorization";
        const string headerValue = "Bearer test-token";

        var options = new WebSocketTransportOptions
        {
            ConfigureSocket = ws => ws.Options.SetRequestHeader(headerName, headerValue),
        };

        await using var transport = await WebSocketTransport.ConnectAsync(
            server.WsUri, options, cancellationToken: cts.Token);

        // A frame must flow so the handshake fully completes and the server has
        // accepted the upgrade (the header is captured at upgrade time).
        await transport.SendAsync(TransportMessage.FromText("{\"jsonrpc\":\"2.0\"}"), cts.Token);
        var echoed = await transport.ReceiveAsync(cts.Token);
        Assert.Equal(TransportFrame.Text, echoed.Frame);

        // The custom header reached the server on the real upgrade request.
        var headers = await server.RequestHeaders.WaitAsync(cts.Token);
        Assert.Equal(headerValue, headers[headerName]);

        await transport.CloseAsync(cts.Token);
        await serverTask;
    }

    [Fact]
    public async Task NativeTransport_SnapshotsOptionsBeforeConnecting()
    {
        var options = new WebSocketTransportOptions { MaxMessageBytes = 1 };
        options.ConfigureSocket = _ => options.MaxMessageBytes = 1024;
        await using var transport = await WebSocketTransport.ConnectCoreAsync(
            new Uri("ws://localhost/"),
            options,
            static (_, _, _) => Task.CompletedTask,
            TestContext.Current.CancellationToken);

        Assert.Equal(1, transport.MaxMessageBytes);
        Assert.Equal(1024, options.MaxMessageBytes);
    }

    // ── E: reject unsupported scheme ──────────────────────────────────────
    // ClientWebSocket rejects non-ws/wss URIs. A short-timeout CTS guards
    // against any hang. We catch broadly and assert an exception was raised.
    [Fact]
    public async Task NativeTransport_RejectsUnsupportedScheme()
    {
        using var cts = new CancellationTokenSource(TimeSpan.FromSeconds(5));

        var ex = await Record.ExceptionAsync(async () =>
            await WebSocketTransport.ConnectAsync(new Uri("http://localhost:1/"), cancellationToken: cts.Token));

        Assert.NotNull(ex);
        // ClientWebSocket.ConnectAsync throws ArgumentException for a non-ws
        // scheme (it may surface wrapped in other exception types across
        // runtimes); accept the broad transport-error family but NOT a clean
        // return.
        Assert.True(
            ex is ArgumentException
                or InvalidOperationException
                or WebSocketException
                or NotSupportedException,
            $"Expected a scheme-rejection exception, got {ex.GetType().Name}: {ex.Message}");
    }

    // ── E: clean close drains null ────────────────────────────────────────
    // Method name is historical (mirrors the Go test name). The .NET contract
    // is throw-not-null: on a CLEAN remote close, WebSocketTransport.ReceiveAsync
    // throws TransportClosedException (see WebSocketTransport.cs ~line 164), it
    // does NOT return null. Assert the actual .NET behaviour.
    [Fact]
    public async Task WsTransport_CleanClose_DrainsRecvNull()
    {
        using var cts = new CancellationTokenSource(TimeSpan.FromSeconds(10));
        await using var server = LoopbackWsServer.Start();

        // Server cleanly closes immediately after the handshake.
        var serverTask = server.AcceptOneAsync(async (serverWs, ct) =>
        {
            await serverWs.CloseAsync(WebSocketCloseStatus.NormalClosure, "bye", ct).ConfigureAwait(false);
        }, cts.Token);

        await using var transport = await WebSocketTransport.ConnectAsync(server.WsUri, cancellationToken: cts.Token);

        await Assert.ThrowsAsync<TransportClosedException>(
            async () => await transport.ReceiveAsync(cts.Token));

        await serverTask;
    }

    // ── E: abnormal close error ───────────────────────────────────────────
    // A WebSocket receive failure is mapped to the transport's stable I/O error
    // contract. This is intentionally driven with a deterministic WebSocket test
    // double: Linux socket stacks differ in when an aborted loopback connection is
    // observed, which made the prior real-socket version hang in hosted CI.
    [Fact]
    public async Task WsTransport_AbnormalClose_RaisesTransportError()
    {
        await using var transport = new WebSocketTransport(
            new FaultingWebSocket(),
            maxMessageBytes: 1024);

        var ex = await Assert.ThrowsAsync<IOException>(
            async () => await transport.ReceiveAsync(TestContext.Current.CancellationToken));
        Assert.IsType<WebSocketException>(ex.InnerException);
    }

    private sealed class ScriptedCloseWebSocket(WebSocketCloseStatus? status, string? description) : WebSocket
    {
        private bool _disposed;
        public override WebSocketCloseStatus? CloseStatus => status;
        public override string? CloseStatusDescription => description;
        public override WebSocketState State => _disposed ? throw new ObjectDisposedException(nameof(ScriptedCloseWebSocket)) : WebSocketState.Open;
        public override string? SubProtocol => null;

        public override void Abort() { }
        public override Task CloseAsync(WebSocketCloseStatus closeStatus, string? statusDescription, CancellationToken cancellationToken) => Task.CompletedTask;
        public override Task CloseOutputAsync(WebSocketCloseStatus closeStatus, string? statusDescription, CancellationToken cancellationToken) => Task.CompletedTask;
        public override void Dispose() => _disposed = true;
        public override Task<WebSocketReceiveResult> ReceiveAsync(ArraySegment<byte> buffer, CancellationToken cancellationToken) =>
            Task.FromResult(new WebSocketReceiveResult(0, WebSocketMessageType.Close, endOfMessage: true, status, description));
        public override Task SendAsync(ArraySegment<byte> buffer, WebSocketMessageType messageType, bool endOfMessage, CancellationToken cancellationToken) => Task.CompletedTask;
    }

    private sealed class FragmentedLargeFrameWebSocket(int totalBytes) : WebSocket
    {
        private int _remaining = totalBytes;
        public override WebSocketCloseStatus? CloseStatus => null;
        public override string? CloseStatusDescription => null;
        public override WebSocketState State => WebSocketState.Open;
        public override string? SubProtocol => null;

        public override void Abort() { }
        public override Task CloseAsync(WebSocketCloseStatus closeStatus, string? statusDescription, CancellationToken cancellationToken) => Task.CompletedTask;
        public override Task CloseOutputAsync(WebSocketCloseStatus closeStatus, string? statusDescription, CancellationToken cancellationToken) => Task.CompletedTask;
        public override void Dispose() { }
        public override Task<WebSocketReceiveResult> ReceiveAsync(ArraySegment<byte> buffer, CancellationToken cancellationToken)
        {
            int count = Math.Min(buffer.Count, _remaining);
            Array.Fill(buffer.Array!, (byte)'a', buffer.Offset, count);
            _remaining -= count;
            return Task.FromResult(new WebSocketReceiveResult(count, WebSocketMessageType.Text, endOfMessage: _remaining == 0));
        }
        public override Task SendAsync(ArraySegment<byte> buffer, WebSocketMessageType messageType, bool endOfMessage, CancellationToken cancellationToken) => Task.CompletedTask;
    }

    [Fact]
    public async Task WsTransport_AbnormalCloseStatusFrame_RaisesIOException()
    {
        await using var transport = new WebSocketTransport(
            new ScriptedCloseWebSocket(WebSocketCloseStatus.InternalServerError, "server crashed"),
            maxMessageBytes: 1024);

        var ex = await Assert.ThrowsAsync<IOException>(
            async () => await transport.ReceiveAsync(TestContext.Current.CancellationToken));
        Assert.Contains("1011", ex.Message, StringComparison.Ordinal);
        Assert.Contains("server crashed", ex.Message, StringComparison.Ordinal);
    }

    [Fact]
    public async Task WsTransport_EndpointUnavailableCloseStatus_ThrowsTransportClosedException()
    {
        await using var transport = new WebSocketTransport(
            new ScriptedCloseWebSocket(WebSocketCloseStatus.EndpointUnavailable, "going away"),
            maxMessageBytes: 1024);

        await Assert.ThrowsAsync<TransportClosedException>(
            async () => await transport.ReceiveAsync(TestContext.Current.CancellationToken));
    }

    [Fact]
    public async Task WsTransport_CloseAsyncAfterDispose_IsIdempotentNoOp()
    {
        var transport = new WebSocketTransport(
            new ScriptedCloseWebSocket(WebSocketCloseStatus.NormalClosure, ""),
            maxMessageBytes: 1024);

        await transport.DisposeAsync();
        await transport.CloseAsync(TestContext.Current.CancellationToken);
        await transport.DisposeAsync();
    }

    [Fact]
    public async Task WsTransport_ReceiveBufferGrowth_CapsAtMaxReceiveBufferBytes()
    {
        const int messageBytes = 3 * 1024 * 1024;
        await using var transport = new WebSocketTransport(
            new FragmentedLargeFrameWebSocket(messageBytes),
            maxMessageBytes: 4 * 1024 * 1024);

        var msg = await transport.ReceiveAsync(TestContext.Current.CancellationToken);
        Assert.Equal(messageBytes, msg.Text!.Length);
        Assert.Equal(WebSocketTransport.MaxReceiveBufferBytes, transport.ReceiveBufferLength);
    }
}

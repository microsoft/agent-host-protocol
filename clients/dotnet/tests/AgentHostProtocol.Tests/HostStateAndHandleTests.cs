#nullable enable

using System;
using System.Collections.Concurrent;
using System.Text.Json;
using System.Threading;
using System.Threading.Tasks;
using Microsoft.AgentHostProtocol;
using Microsoft.AgentHostProtocol.Hosts;
using Xunit;

namespace Microsoft.AgentHostProtocol.Tests;

public sealed class HostStateAndHandleTests
{
    [Theory]
    [InlineData(HostStateKind.Disconnected, "disconnected")]
    [InlineData(HostStateKind.Connecting, "connecting")]
    [InlineData(HostStateKind.Connected, "connected")]
    [InlineData(HostStateKind.Reconnecting, "reconnecting")]
    [InlineData(HostStateKind.Failed, "failed")]
    [InlineData((HostStateKind)999, "unknown")]
    public void HostState_ToString_ReturnsExpectedLabel(HostStateKind kind, string expected)
    {
        var err = new InvalidOperationException("boom");
        var state = new HostState
        {
            Kind = kind,
            Attempt = 3,
            Error = err,
        };

        Assert.Equal(expected, state.ToString());
        Assert.Equal(3u, state.Attempt);
        Assert.Same(err, state.Error);
    }

    [Fact]
    public void HostHandle_Defaults_AreSafeAndEmpty()
    {
        var id = new HostId("host-1");
        var handle = new HostHandle { Id = id };

        Assert.Equal(id, handle.Id);
        Assert.Equal(string.Empty, handle.Label);
        Assert.Equal(string.Empty, handle.ClientId);
        Assert.Equal(HostStateKind.Disconnected, handle.State.Kind);
        Assert.Equal(string.Empty, handle.ProtocolVersion);
        Assert.Empty(handle.Agents);
        Assert.Empty(handle.SessionSummaries);
        Assert.Null(handle.ActiveSessions);
        Assert.Empty(handle.Subscriptions);
        Assert.Equal(0L, handle.ServerSeq);
        Assert.Null(handle.LastConnectedAt);
        Assert.Equal(0UL, handle.Generation);
    }

    [Fact]
    public async Task HostClientHandle_DispatchAsync_ForwardsExplicitAndAutoClientSeq()
    {
        using var cts = new CancellationTokenSource(TimeSpan.FromSeconds(10));
        var receivedDispatches = new ConcurrentQueue<(string Channel, long ClientSeq)>();
        var firstDispatched = new TaskCompletionSource<bool>(TaskCreationOptions.RunContinuationsAsynchronously);
        var secondDispatched = new TaskCompletionSource<bool>(TaskCreationOptions.RunContinuationsAsynchronously);

        var (clientSide, serverSide) = MemTransport.CreatePair();
        var ser = SystemTextJsonAhpSerializer.Default;
        var serverTask = Task.Run(async () =>
        {
            while (!cts.Token.IsCancellationRequested)
            {
                TransportMessage frame;
                try { frame = await serverSide.ReceiveAsync(cts.Token).ConfigureAwait(false); }
                catch { return; }

                var msg = ser.DecodeMessage(frame);
                if (msg.Request is { Method: "initialize" } req)
                {
                    await FakeHost.RespondResultAsync(
                        serverSide,
                        req.Id,
                        new InitializeResult { ProtocolVersion = ProtocolVersion.Supported[0], Snapshots = new() },
                        cts.Token).ConfigureAwait(false);
                }
                else if (msg.Notification is { Method: "dispatchAction", Params: { } rawParams })
                {
                    var channel = rawParams.GetProperty("channel").GetString() ?? "";
                    var clientSeq = rawParams.GetProperty("clientSeq").GetInt64();
                    receivedDispatches.Enqueue((channel, clientSeq));
                    if (receivedDispatches.Count == 1) firstDispatched.TrySetResult(true);
                    if (receivedDispatches.Count >= 2) secondDispatched.TrySetResult(true);
                }
            }
        }, TestContext.Current.CancellationToken);

        var (multi, _) = await MultiHostClient.SingleAsync(new HostConfig
        {
            Id = new HostId("dispatch-host"),
            Label = "Dispatch Host",
            TransportFactory = (_, _) => Task.FromResult<ITransport>(clientSide),
        }, cts.Token);
        await using var disposeMulti = multi;

        var handle = multi.ClientFor(new HostId("dispatch-host"));
        Assert.NotNull(handle);
        Assert.Equal(new HostId("dispatch-host"), handle!.HostId);
        handle.CheckAliveOrThrow();

        var action = new StateAction(new SessionTitleChangedAction
        {
            Type = ActionType.SessionTitleChanged,
            Title = "updated",
        });

        var explicitHandle = await handle.DispatchAsync(action, "ahp-session://s1", clientSeq: 42, cancellationToken: cts.Token);
        Assert.Equal(42L, explicitHandle.ClientSeq);
        await firstDispatched.Task.WaitAsync(cts.Token);

        var autoHandle = await handle.DispatchAsync(action, "ahp-session://s1", cancellationToken: cts.Token);
        Assert.True(autoHandle.ClientSeq > 0);
        await secondDispatched.Task.WaitAsync(cts.Token);

        Assert.True(receivedDispatches.TryDequeue(out var first));
        Assert.Equal(("ahp-session://s1", 42L), first);

        Assert.True(receivedDispatches.TryDequeue(out var second));
        Assert.Equal(("ahp-session://s1", autoHandle.ClientSeq), second);

        _ = serverTask;
    }

    [Fact]
    public async Task HostClientHandle_ThrowsHostShutDownException_AfterHostRemoval()
    {
        using var cts = new CancellationTokenSource(TimeSpan.FromSeconds(10));
        var (clientSide, serverSide) = MemTransport.CreatePair();

        var serverTask = Task.Run(() =>
            FakeHost.New()
                .OnInitialize((req, side, ct) => FakeHost.RespondResultAsync(
                    side,
                    req.Id,
                    new InitializeResult { ProtocolVersion = ProtocolVersion.Supported[0], Snapshots = new() },
                    ct))
                .RunAsync(serverSide, cts.Token),
            TestContext.Current.CancellationToken);

        var multi = new MultiHostClient();
        await using var disposeMulti = multi;

        var hostId = new HostId("removable-host");
        await multi.AddHostAsync(new HostConfig
        {
            Id = hostId,
            Label = "Removable",
            TransportFactory = (_, _) => Task.FromResult<ITransport>(clientSide),
        }, cts.Token);

        var handle = multi.ClientFor(hostId);
        Assert.NotNull(handle);
        handle!.CheckAliveOrThrow();

        await multi.RemoveHostAsync(hostId, cts.Token);

        var checkEx = Assert.Throws<HostShutDownException>(() => handle.CheckAliveOrThrow());
        Assert.Equal(hostId, checkEx.HostId);

        var action = new StateAction(new SessionTitleChangedAction
        {
            Type = ActionType.SessionTitleChanged,
            Title = "after-remove",
        });
        var dispatchEx = await Assert.ThrowsAsync<HostShutDownException>(() =>
            handle.DispatchAsync(action, "ahp-session://s1", cancellationToken: cts.Token));
        Assert.Equal(hostId, dispatchEx.HostId);

        _ = serverTask;
    }
}

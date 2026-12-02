#nullable enable

using System;
using System.Threading;
using System.Threading.Tasks;
using Microsoft.Extensions.Time.Testing;
using Xunit;

namespace Microsoft.AgentHostProtocol.Tests;

public sealed class TimeProviderAndResourceHandlersTests
{
    private static readonly SystemTextJsonAhpSerializer Ser = SystemTextJsonAhpSerializer.Default;

    [Fact]
    public async Task DelayAsync_CompletesWhenFakeTimeProviderAdvances()
    {
        var ct = TestContext.Current.CancellationToken;
        var timeProvider = new FakeTimeProvider();
        var delayTask = TimeProviderCompatibility.DelayAsync(
            timeProvider,
            TimeSpan.FromSeconds(5),
            ct);

        Assert.False(delayTask.IsCompleted);

        timeProvider.Advance(TimeSpan.FromSeconds(4));
        Assert.False(delayTask.IsCompleted);

        timeProvider.Advance(TimeSpan.FromSeconds(1));
        await delayTask.WaitAsync(TimeSpan.FromSeconds(2), ct);
        Assert.True(delayTask.IsCompletedSuccessfully);
    }

    [Fact]
    public async Task DelayAsync_CancelsPromptlyWhenCancellationTokenCancels()
    {
        var ct = TestContext.Current.CancellationToken;
        var timeProvider = new FakeTimeProvider();
        using var cts = CancellationTokenSource.CreateLinkedTokenSource(ct);

        var delayTask = TimeProviderCompatibility.DelayAsync(
            timeProvider,
            TimeSpan.FromMinutes(10),
            cts.Token);

        Assert.False(delayTask.IsCompleted);
        cts.Cancel();

        await Assert.ThrowsAnyAsync<OperationCanceledException>(
            () => delayTask.WaitAsync(TimeSpan.FromSeconds(2), ct));
    }

    [Fact]
    public void CreateCancellationTokenSource_CancelsWhenFakeTimeProviderReachesDelay()
    {
        var timeProvider = new FakeTimeProvider();
        using var cts = TimeProviderCompatibility.CreateCancellationTokenSource(
            timeProvider,
            TimeSpan.FromSeconds(3));

        Assert.False(cts.IsCancellationRequested);

        timeProvider.Advance(TimeSpan.FromSeconds(2));
        Assert.False(cts.IsCancellationRequested);

        timeProvider.Advance(TimeSpan.FromSeconds(1));
        Assert.True(cts.IsCancellationRequested);
    }

    [Fact]
    public void ResourceRequestHandlers_DefaultsAllCallbacksToNull()
    {
        var handlers = new ResourceRequestHandlers();

        Assert.Null(handlers.OnResourceRead);
        Assert.Null(handlers.OnResourceWrite);
        Assert.Null(handlers.OnResourceList);
        Assert.Null(handlers.OnResourceCopy);
        Assert.Null(handlers.OnResourceDelete);
        Assert.Null(handlers.OnResourceMove);
        Assert.Null(handlers.OnResourceResolve);
        Assert.Null(handlers.OnResourceMkdir);
        Assert.Null(handlers.OnResourceRequest);
        Assert.Null(handlers.OnCreateResourceWatch);
    }

    [Fact]
    public async Task ResourceRequestHandlers_MissingParamsRepliesInvalidParams_AndUnknownMethodRepliesMethodNotFound()
    {
        var (clientSide, serverSide) = MemTransport.CreatePair();
        using var cts = new CancellationTokenSource(TimeSpan.FromSeconds(5));

        await using var client = AhpClient.Connect(clientSide);
        client.SetResourceRequestHandlers(new ResourceRequestHandlers
        {
            OnResourceRead = _ => Task.FromResult(new ResourceReadResult
            {
                Data = "ok",
                Encoding = ContentEncoding.Utf8,
                ContentType = "text/plain",
            }),
        });

        // 1. Missing params on a registered resourceRead handler -> InvalidParams (-32602).
        await serverSide.SendAsync(
            Ser.EncodeMessage(new JsonRpcMessage
            {
                Request = new JsonRpcRequest
                {
                    Id = 101,
                    Method = "resourceRead",
                    Params = null,
                },
            }),
            cts.Token);

        var reply1Frame = await serverSide.ReceiveAsync(cts.Token);
        var reply1 = Ser.DecodeMessage(reply1Frame);
        Assert.NotNull(reply1.ErrorResponse);
        Assert.Equal(101UL, reply1.ErrorResponse!.Id);
        Assert.Equal(JsonRpcErrorCodes.InvalidParams, reply1.ErrorResponse.Error.Code);

        // 2. Unrecognized non-resource server method -> MethodNotFound (-32601).
        await serverSide.SendAsync(
            Ser.EncodeMessage(new JsonRpcMessage
            {
                Request = new JsonRpcRequest
                {
                    Id = 102,
                    Method = "custom/unknown",
                    Params = null,
                },
            }),
            cts.Token);

        var reply2Frame = await serverSide.ReceiveAsync(cts.Token);
        var reply2 = Ser.DecodeMessage(reply2Frame);
        Assert.NotNull(reply2.ErrorResponse);
        Assert.Equal(102UL, reply2.ErrorResponse!.Id);
        Assert.Equal(JsonRpcErrorCodes.MethodNotFound, reply2.ErrorResponse.Error.Code);
    }
}

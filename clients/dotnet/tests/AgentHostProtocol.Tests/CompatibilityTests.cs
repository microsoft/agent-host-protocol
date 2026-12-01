#nullable enable

using System;
using System.Threading;
using System.Threading.Tasks;
using Xunit;

namespace Microsoft.AgentHostProtocol.Tests;

public sealed class CompatibilityTests
{
    [Fact]
    public async Task WaitAsync_PreservesCancellationToken_WhenCanceledInFlight()
    {
        var tcs = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        using var cts = new CancellationTokenSource();

        var waitTask = TaskCompatibilityExtensions.WaitAsync(tcs.Task, cts.Token);
        await cts.CancelAsync();

        var ex = await Assert.ThrowsAnyAsync<OperationCanceledException>(() => waitTask);
        Assert.Equal(cts.Token, ex.CancellationToken);
    }

    [Fact]
    public async Task WaitAsync_Generic_PreservesCancellationToken_WhenCanceledInFlight()
    {
        var tcs = new TaskCompletionSource<int>(TaskCreationOptions.RunContinuationsAsynchronously);
        using var cts = new CancellationTokenSource();

        var waitTask = TaskCompatibilityExtensions.WaitAsync(tcs.Task, cts.Token);
        await cts.CancelAsync();

        var ex = await Assert.ThrowsAnyAsync<OperationCanceledException>(() => waitTask);
        Assert.Equal(cts.Token, ex.CancellationToken);
    }

    [Fact]
    public async Task WaitAsync_PreservesCancellationToken_WhenPreCanceled()
    {
        var tcs = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        var genericTcs = new TaskCompletionSource<string>(TaskCreationOptions.RunContinuationsAsynchronously);
        using var cts = new CancellationTokenSource();
        await cts.CancelAsync();

        var ex1 = await Assert.ThrowsAnyAsync<OperationCanceledException>(
            () => TaskCompatibilityExtensions.WaitAsync(tcs.Task, cts.Token));
        Assert.Equal(cts.Token, ex1.CancellationToken);

        var ex2 = await Assert.ThrowsAnyAsync<OperationCanceledException>(
            () => TaskCompatibilityExtensions.WaitAsync(genericTcs.Task, cts.Token));
        Assert.Equal(cts.Token, ex2.CancellationToken);
    }

    [Fact]
    public async Task WaitAsync_ReturnsCompletedTaskEvenWhenTokenAlreadyCanceled()
    {
        using var cts = new CancellationTokenSource();
        await cts.CancelAsync();

        await TaskCompatibilityExtensions.WaitAsync(Task.CompletedTask, cts.Token);
        var value = await TaskCompatibilityExtensions.WaitAsync(Task.FromResult(42), cts.Token);
        Assert.Equal(42, value);
    }

    [Fact]
    public async Task WaitAsync_ReturnsOriginalTaskWhenTokenCannotBeCanceled()
    {
        var tcs = new TaskCompletionSource<int>(TaskCreationOptions.RunContinuationsAsynchronously);
        var waitTask = TaskCompatibilityExtensions.WaitAsync(tcs.Task, CancellationToken.None);
        Assert.Same(tcs.Task, waitTask);

        tcs.SetResult(7);
        Assert.Equal(7, await waitTask);
    }
}

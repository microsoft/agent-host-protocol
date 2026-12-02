#nullable enable

using System;
using System.Threading;
using System.Threading.Tasks;
using Xunit;

namespace Microsoft.AgentHostProtocol.Tests;

public sealed class CompatibilityTests
{
    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public async Task WaitAsync_PreservesCancellationToken(bool preCanceled)
    {
        var tcs = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        var genericTcs = new TaskCompletionSource<int>(TaskCreationOptions.RunContinuationsAsynchronously);
        using var cts = new CancellationTokenSource();

        if (preCanceled)
            await cts.CancelAsync();
        var waitTask = TaskCompatibilityExtensions.WaitAsync(tcs.Task, cts.Token);
        var genericWaitTask = TaskCompatibilityExtensions.WaitAsync(genericTcs.Task, cts.Token);
        if (!preCanceled)
            await cts.CancelAsync();

        var ex = await Assert.ThrowsAnyAsync<OperationCanceledException>(() => waitTask);
        Assert.Equal(cts.Token, ex.CancellationToken);
        var genericEx = await Assert.ThrowsAnyAsync<OperationCanceledException>(() => genericWaitTask);
        Assert.Equal(cts.Token, genericEx.CancellationToken);
    }
}

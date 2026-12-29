#nullable enable

using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Runtime.CompilerServices;
using System.Threading;
using System.Threading.Channels;
using System.Threading.Tasks;

namespace Microsoft.AgentHostProtocol;

internal static class Compatibility
{
    public static TimeSpan GetElapsedTime(long startingTimestamp)
    {
        long elapsed = Stopwatch.GetTimestamp() - startingTimestamp;
        return TimeSpan.FromSeconds((double)elapsed / Stopwatch.Frequency);
    }

    public static double Clamp(double value, double min, double max) =>
        value < min ? min : value > max ? max : value;
}

internal static class TaskCompatibilityExtensions
{
    public static Task WaitAsync(this Task task, CancellationToken cancellationToken)
    {
        Guard.ThrowIfNull(task, nameof(task));
        if (task.IsCompleted || !cancellationToken.CanBeCanceled)
        {
            return task;
        }

        if (cancellationToken.IsCancellationRequested)
        {
            return Task.FromCanceled(cancellationToken);
        }

        return WaitCoreAsync(task, cancellationToken);
    }

    private static async Task WaitCoreAsync(Task task, CancellationToken cancellationToken)
    {
        var cancellation = new TaskCompletionSource<bool>(
            TaskCreationOptions.RunContinuationsAsynchronously);
        using (cancellationToken.Register(
            static state =>
            {
                var (tcs, token) = ((TaskCompletionSource<bool>, CancellationToken))state!;
                tcs.TrySetCanceled(token);
            },
            (cancellation, cancellationToken)))
        {
            Task completed = await Task.WhenAny(task, cancellation.Task).ConfigureAwait(false);
            await completed.ConfigureAwait(false);
        }
    }

    public static Task<T> WaitAsync<T>(
        this Task<T> task,
        CancellationToken cancellationToken)
    {
        Guard.ThrowIfNull(task, nameof(task));
        if (task.IsCompleted || !cancellationToken.CanBeCanceled)
        {
            return task;
        }

        if (cancellationToken.IsCancellationRequested)
        {
            return Task.FromCanceled<T>(cancellationToken);
        }

        return WaitCoreAsync(task, cancellationToken);
    }

    private static async Task<T> WaitCoreAsync<T>(
        Task<T> task,
        CancellationToken cancellationToken)
    {
        var cancellation = new TaskCompletionSource<bool>(
            TaskCreationOptions.RunContinuationsAsynchronously);
        using (cancellationToken.Register(
            static state =>
            {
                var (tcs, token) = ((TaskCompletionSource<bool>, CancellationToken))state!;
                tcs.TrySetCanceled(token);
            },
            (cancellation, cancellationToken)))
        {
            Task completed = await Task.WhenAny(task, cancellation.Task).ConfigureAwait(false);
            if (completed != task)
            {
                await completed.ConfigureAwait(false);
            }

            return await task.ConfigureAwait(false);
        }
    }

    public static async IAsyncEnumerable<T> ReadAllAsync<T>(
        this ChannelReader<T> reader,
        [EnumeratorCancellation] CancellationToken cancellationToken = default)
    {
        while (await reader.WaitToReadAsync(cancellationToken).ConfigureAwait(false))
        {
            while (reader.TryRead(out T? item))
            {
                yield return item;
            }
        }
    }
}

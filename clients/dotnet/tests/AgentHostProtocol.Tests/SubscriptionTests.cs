#nullable enable

using System;
using System.Collections.Generic;
using Xunit;

namespace Microsoft.AgentHostProtocol.Tests;

public sealed class SubscriptionTests
{
    [Fact]
    public void SubscriptionEventsAndClientEvent_RejectNullArguments()
    {
        Assert.Throws<ArgumentNullException>(() => new SubscriptionEventAction(null!));
        Assert.Throws<ArgumentNullException>(() => new SubscriptionEventSnapshot(null!));
        Assert.Throws<ArgumentNullException>(() => new SubscriptionEventSessionAdded(null!));
        Assert.Throws<ArgumentNullException>(() => new SubscriptionEventSessionRemoved(null!));
        Assert.Throws<ArgumentNullException>(() => new SubscriptionEventSessionSummaryChanged(null!));
        Assert.Throws<ArgumentNullException>(() => new SubscriptionEventProgress(null!));
        Assert.Throws<ArgumentNullException>(() => new SubscriptionEventAuthRequired(null!));

        var validEvent = new SubscriptionEventProgress(new ProgressParams
        {
            Channel = "ahp-root://",
            ProgressToken = "tok",
        });
        Assert.Throws<ArgumentNullException>(() => new ClientEvent(null!, validEvent));
        Assert.Throws<ArgumentNullException>(() => new ClientEvent("ahp-root://", null!));
    }

    [Theory]
    [InlineData(0)]
    [InlineData(-5)]
    public void BoundedDropOldestChannel_ClampsNonPositiveCapacityToOne(int capacity)
    {
        var dropped = new List<int>();
        var channel = new BoundedDropOldestChannel<int>(capacity, dropped.Add);

        channel.TrySend(1);
        channel.TrySend(2);

        Assert.Equal(new[] { 1 }, dropped);
        Assert.True(channel.Reader.TryRead(out int item));
        Assert.Equal(2, item);
        Assert.False(channel.Reader.TryRead(out _));

        channel.Close();
        channel.Close(); // idempotent
        channel.TrySend(3); // ignored after close
        Assert.False(channel.Reader.TryRead(out _));
    }

    [Fact]
    public void SubscriptionAndEventStream_CloseIsIdempotentAndInvokesHookOnce()
    {
        int subCloseCount = 0;
        var sub = new Subscription("ahp-root://", 0);
        sub.OnClose(() => subCloseCount++);
        sub.Close();
        sub.Dispose();
        Assert.Equal(1, subCloseCount);

        int streamCloseCount = 0;
        var stream = new EventStream(-1);
        stream.OnClose(() => streamCloseCount++);
        stream.Close();
        stream.Dispose();
        Assert.Equal(1, streamCloseCount);
    }
}

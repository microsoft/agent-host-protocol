#nullable enable

using System;
using Microsoft.AgentHostProtocol.Hosts;
using Xunit;

namespace Microsoft.AgentHostProtocol.Tests;

public sealed class HostIdAndStateTests
{
    [Fact]
    public void HostId_RejectsNullWithArgumentNullException_AndEmptyWithArgumentException()
    {
        Assert.Throws<ArgumentNullException>(() => new HostId(null!));
        Assert.Throws<ArgumentException>(() => new HostId(""));
        Assert.Throws<ArgumentNullException>(() => { HostId _ = (string)null!; });
        Assert.Throws<ArgumentException>(() => { HostId _ = ""; });
    }

    [Fact]
    public void HostId_EqualityHashCodeOperatorsAndImplicitConversion()
    {
        HostId a = new("host-1");
        HostId same = "host-1";
        HostId differentCase = new("HOST-1");
        HostId other = new("host-2");
        HostId? nullLeft = null;
        HostId? nullRight = null;

        Assert.Equal("host-1", a.ToString());
        Assert.True(a.Equals(same));
        Assert.True(a.Equals((object)same));
        Assert.Equal(a.GetHashCode(), same.GetHashCode());
        Assert.True(a == same);
        Assert.False(a != same);

        // Ordinal comparison is case-sensitive.
        Assert.False(a.Equals(differentCase));
        Assert.True(a != differentCase);

        Assert.False(a.Equals(other));
        Assert.False(a.Equals((HostId?)null));
        Assert.False(a.Equals((object?)"host-1"));
        Assert.True(nullLeft == nullRight);
        Assert.False(nullLeft != nullRight);
        Assert.False(a == nullRight);
        Assert.True(a != nullRight);
        Assert.False(nullLeft == a);
        Assert.True(nullLeft != a);
    }

    [Fact]
    public void HostState_ToStringAndDefaults()
    {
        var defaultState = new HostState();
        Assert.Equal(HostStateKind.Disconnected, defaultState.Kind);
        Assert.Equal(0u, defaultState.Attempt);
        Assert.Null(defaultState.Error);

        Assert.Equal("disconnected", new HostState { Kind = HostStateKind.Disconnected }.ToString());
        Assert.Equal("connecting", new HostState { Kind = HostStateKind.Connecting }.ToString());
        Assert.Equal("connected", new HostState { Kind = HostStateKind.Connected }.ToString());
        Assert.Equal("reconnecting", new HostState { Kind = HostStateKind.Reconnecting, Attempt = 2 }.ToString());
        var err = new InvalidOperationException("boom");
        var failed = new HostState { Kind = HostStateKind.Failed, Error = err };
        Assert.Equal("failed", failed.ToString());
        Assert.Same(err, failed.Error);
        Assert.Equal("unknown", new HostState { Kind = (HostStateKind)999 }.ToString());
    }
}

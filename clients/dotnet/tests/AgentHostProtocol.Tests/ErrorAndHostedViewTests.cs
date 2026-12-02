#nullable enable

using System;
using Microsoft.AgentHostProtocol.Hosts;
using Xunit;

namespace Microsoft.AgentHostProtocol.Tests;

public sealed class ErrorAndHostedViewTests
{
    private static SessionSummary CreateSummary() => new()
    {
        Resource = "ahp-session:/s1",
        Provider = "copilot",
        Title = "Demo",
        CreatedAt = "2026-01-01T00:00:00Z",
        ModifiedAt = "2026-01-01T00:00:00Z",
    };

    private static AgentInfo CreateAgent() => new()
    {
        Provider = "copilot",
        DisplayName = "Copilot",
        Description = "Agent",
        Models = [],
    };

    [Fact]
    public void AhpTransportException_RejectsNullKind()
    {
        var ex = Assert.Throws<ArgumentNullException>(() => new AhpTransportException(null!));
        Assert.Equal("kind", ex.ParamName);

        var exWithMessage = Assert.Throws<ArgumentNullException>(() => new AhpTransportException(null!, "custom"));
        Assert.Equal("kind", exWithMessage.ParamName);

        var valid = new AhpTransportException("io");
        Assert.Equal("io", valid.Kind);
        Assert.Equal("ahp: transport io", valid.Message);
    }

    [Fact]
    public void AhpRpcException_RejectsNullMessage()
    {
        var ex = Assert.Throws<ArgumentNullException>(() => new AhpRpcException(-32601, null!));
        Assert.Equal("message", ex.ParamName);

        var valid = new AhpRpcException(-32601, "Method not found");
        Assert.Equal(-32601, valid.Code);
        Assert.Equal("ahp: rpc error -32601: Method not found", valid.Message);
    }

    [Fact]
    public void HostExceptions_RejectNullHostIdAndMessage()
    {
        Assert.Equal("hostId", Assert.Throws<ArgumentNullException>(() => new DuplicateHostException(null!)).ParamName);
        Assert.Equal("hostId", Assert.Throws<ArgumentNullException>(() => new UnknownHostException(null!)).ParamName);
        Assert.Equal("hostId", Assert.Throws<ArgumentNullException>(() => new HostNotConnectedException(null!)).ParamName);
        Assert.Equal("hostId", Assert.Throws<ArgumentNullException>(() => new HostShutDownException(null!)).ParamName);
        Assert.Equal("hostId", Assert.Throws<ArgumentNullException>(() => new HostReconnectFailedException(null!, "failed")).ParamName);
        Assert.Equal("message", Assert.Throws<ArgumentNullException>(() => new HostReconnectFailedException("host-a", null!)).ParamName);
    }

    [Fact]
    public void HostedSessionSummary_RejectsNullArguments()
    {
        var summary = CreateSummary();

        Assert.Equal("hostId", Assert.Throws<ArgumentNullException>(() => new HostedSessionSummary(null!, "Alpha", summary)).ParamName);
        Assert.Equal("hostLabel", Assert.Throws<ArgumentNullException>(() => new HostedSessionSummary("host-a", null!, summary)).ParamName);
        Assert.Equal("summary", Assert.Throws<ArgumentNullException>(() => new HostedSessionSummary("host-a", "Alpha", null!)).ParamName);

        var valid = new HostedSessionSummary("host-a", "Alpha", summary);
        Assert.Equal((HostId)"host-a", valid.HostId);
        Assert.Equal("Alpha", valid.HostLabel);
        Assert.Same(summary, valid.Summary);
    }

    [Fact]
    public void HostedAgent_RejectsNullArguments()
    {
        var agent = CreateAgent();

        Assert.Equal("hostId", Assert.Throws<ArgumentNullException>(() => new HostedAgent(null!, "Alpha", agent)).ParamName);
        Assert.Equal("hostLabel", Assert.Throws<ArgumentNullException>(() => new HostedAgent("host-a", null!, agent)).ParamName);
        Assert.Equal("agent", Assert.Throws<ArgumentNullException>(() => new HostedAgent("host-a", "Alpha", null!)).ParamName);

        var valid = new HostedAgent("host-a", "Alpha", agent);
        Assert.Equal((HostId)"host-a", valid.HostId);
        Assert.Equal("Alpha", valid.HostLabel);
        Assert.Same(agent, valid.Agent);
    }
}

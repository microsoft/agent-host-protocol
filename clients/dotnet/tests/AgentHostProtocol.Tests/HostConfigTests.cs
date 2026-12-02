#nullable enable

using System;
using System.Collections.Generic;
using System.Threading.Tasks;
using Microsoft.AgentHostProtocol;
using Microsoft.AgentHostProtocol.Hosts;
using Xunit;

namespace Microsoft.AgentHostProtocol.Tests;

public sealed class HostConfigTests
{
    private static readonly HostTransportFactory DummyFactory = (_, _) =>
        Task.FromException<ITransport>(new InvalidOperationException("unused"));

    [Fact]
    public void Snapshot_NormalizesNullLabelAndAppliesDefaults()
    {
        var cfg = new HostConfig
        {
            Id = new HostId("host-1"),
            Label = null!,
            TransportFactory = DummyFactory,
        };

        HostConfig snap = cfg.Snapshot("cid-1");

        Assert.Equal("", snap.Label);
        Assert.Equal("cid-1", snap.ClientId);
        Assert.Equal(new[] { ProtocolVersion.RootResourceUri }, snap.InitialSubscriptions);
        Assert.Equal(ProtocolVersion.Supported, snap.ProtocolVersions);
        Assert.NotNull(snap.ReconnectPolicy);
        Assert.NotNull(snap.ClientConfig);
    }

    [Fact]
    public void Snapshot_DefensivelyCopiesSubscriptionAndVersionLists()
    {
        var subs = new List<string> { "ahp-root://", "ahp-session:/s1" };
        var versions = new List<string> { "1.0.0" };
        var cfg = new HostConfig
        {
            Id = new HostId("host-1"),
            Label = "Primary",
            InitialSubscriptions = subs,
            ProtocolVersions = versions,
            TransportFactory = DummyFactory,
        };

        HostConfig snap = cfg.Snapshot("cid-1");
        subs.Add("ahp-session:/s2");
        versions.Add("0.9.0");

        Assert.Equal(new[] { "ahp-root://", "ahp-session:/s1" }, snap.InitialSubscriptions);
        Assert.Equal(new[] { "1.0.0" }, snap.ProtocolVersions);
    }

    [Fact]
    public void Snapshot_ThrowsArgumentNullException_WhenRequiredMembersAreNull()
    {
        var missingId = new HostConfig
        {
            Id = null!,
            TransportFactory = DummyFactory,
        };
        Assert.Throws<ArgumentNullException>(() => missingId.Snapshot("cid-1"));

        var missingFactory = new HostConfig
        {
            Id = new HostId("host-1"),
            TransportFactory = null!,
        };
        Assert.Throws<ArgumentNullException>(() => missingFactory.Snapshot("cid-1"));
    }

    [Fact]
    public void Snapshot_RejectsNullOrWhitespaceSubscriptionAndVersionEntries()
    {
        var badSub = new HostConfig
        {
            Id = new HostId("host-1"),
            InitialSubscriptions = new[] { "ahp-root://", "" },
            TransportFactory = DummyFactory,
        };
        Assert.Throws<ArgumentException>(() => badSub.Snapshot("cid-1"));

        var nullSub = new HostConfig
        {
            Id = new HostId("host-1"),
            InitialSubscriptions = new string[] { null! },
            TransportFactory = DummyFactory,
        };
        Assert.Throws<ArgumentException>(() => nullSub.Snapshot("cid-1"));

        var badVersion = new HostConfig
        {
            Id = new HostId("host-1"),
            ProtocolVersions = new[] { "1.0.0", "   " },
            TransportFactory = DummyFactory,
        };
        Assert.Throws<ArgumentException>(() => badVersion.Snapshot("cid-1"));
    }
}

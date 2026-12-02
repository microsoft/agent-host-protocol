// Proves the DI integration: AddAgentHostProtocol registers the services with the
// right lifetimes, applies ClientConfig via IOptions, lets a consumer override a
// service (TryAdd), and the factory produces a working IAhpClient over a real
// transport. The provider is disposed via `await using` because MultiHostClient is
// IAsyncDisposable-only.
#nullable enable

using System;
using System.Threading.Tasks;
using Microsoft.AgentHostProtocol.Hosts;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Options;
using Xunit;

namespace Microsoft.AgentHostProtocol.Tests;

public sealed class DependencyInjectionTests
{
    [Fact]
    public async Task AddAgentHostProtocol_RegistersServices_AndAppliesConfig()
    {
        var services = new ServiceCollection();
        services.AddAgentHostProtocol(cfg => cfg.DefaultRequestTimeout = TimeSpan.FromSeconds(7));
        await using var sp = services.BuildServiceProvider();

        Assert.NotNull(sp.GetRequiredService<IAhpClientFactory>());
        Assert.IsType<InMemoryClientIdStore>(sp.GetRequiredService<IClientIdStore>());
        Assert.NotNull(sp.GetRequiredService<MultiHostClient>());
        Assert.NotNull(sp.GetRequiredService<IAhpSerializer>());
        Assert.Equal(TimeSpan.FromSeconds(7), sp.GetRequiredService<IOptions<ClientConfig>>().Value.DefaultRequestTimeout);
    }

    [Fact]
    public async Task IAhpClientFactory_Produces_WorkingClient()
    {
        var services = new ServiceCollection();
        services.AddAgentHostProtocol();
        await using var sp = services.BuildServiceProvider();
        var factory = sp.GetRequiredService<IAhpClientFactory>();

        var (clientSide, _) = MemTransport.CreatePair();
        await using var client = factory.Connect(clientSide);
        Assert.Equal(ConnectionState.Connected, client.ConnectionState);
    }

    [Fact]
    public async Task AddAgentHostProtocol_PreservesPreRegisteredStore()
    {
        var custom = new InMemoryClientIdStore();
        var services = new ServiceCollection();
        services.AddSingleton<IClientIdStore>(custom);
        services.AddAgentHostProtocol();
        await using var sp = services.BuildServiceProvider();

        Assert.Same(custom, sp.GetRequiredService<IClientIdStore>());
    }

    [Fact]
    public void AddAgentHostProtocol_AndClientFactory_RejectNullArguments()
    {
        Assert.Throws<ArgumentNullException>(() =>
            AhpServiceCollectionExtensions.AddAgentHostProtocol(null!));

        var services = new ServiceCollection();
        services.AddAgentHostProtocol();
        using var sp = services.BuildServiceProvider();
        var factory = sp.GetRequiredService<IAhpClientFactory>();

        Assert.Throws<ArgumentNullException>(() => factory.Connect(null!));
    }

    [Fact]
    public async Task IMultiHostClient_ResolvesToSameSingletonAsMultiHostClient()
    {
        var services = new ServiceCollection();
        services.AddAgentHostProtocol();
        await using var sp = services.BuildServiceProvider();

        var concrete = sp.GetRequiredService<MultiHostClient>();
        var iface = sp.GetRequiredService<IMultiHostClient>();

        Assert.Same(concrete, iface);
    }

    [Fact]
    public async Task AddAgentHostProtocol_PreservesPreRegisteredSerializer_AndLayersMultipleConfigCalls()
    {
        var customSerializer = new SystemTextJsonAhpSerializer();
        var services = new ServiceCollection();
        services.AddSingleton<IAhpSerializer>(customSerializer);
        services.AddAgentHostProtocol(cfg => cfg.DefaultRequestTimeout = TimeSpan.FromSeconds(11));
        services.AddAgentHostProtocol(cfg => cfg.SubscriptionBufferCapacity = 32);
        await using var sp = services.BuildServiceProvider();

        Assert.Same(customSerializer, sp.GetRequiredService<IAhpSerializer>());
        var cfg = sp.GetRequiredService<IOptions<ClientConfig>>().Value;
        Assert.Equal(TimeSpan.FromSeconds(11), cfg.DefaultRequestTimeout);
        Assert.Equal(32, cfg.SubscriptionBufferCapacity);
        Assert.Equal(AhpTelemetry.Name, AhpServiceCollectionExtensions.TelemetrySourceName);
    }
}

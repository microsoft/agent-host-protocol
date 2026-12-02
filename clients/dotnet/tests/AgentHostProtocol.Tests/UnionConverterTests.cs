#nullable enable

using System;
using System.Collections.Generic;
using System.Text.Json;
using System.Text.Json.Serialization;
using System.Text.Json.Serialization.Metadata;
using Xunit;

namespace Microsoft.AgentHostProtocol.Tests;

public sealed class UnionConverterTests
{
    private sealed class TestPayload
    {
        [JsonPropertyName("kind")]
        public string Kind { get; set; } = "known";

        [JsonPropertyName("label")]
        public string Label { get; set; } = "";
    }

    private sealed class TestUnion : AhpUnion
    {
        public TestUnion()
        {
        }

        public TestUnion(object? value) : base(value)
        {
        }
    }

    private sealed class TestUnionConverter : UnionConverter<TestUnion>
    {
        private static readonly IReadOnlyDictionary<string, Type> VariantMap =
            new Dictionary<string, Type>(StringComparer.Ordinal)
            {
                ["known"] = typeof(TestPayload),
            };

        public TestUnionConverter(bool allowUnknown)
            : base("kind", VariantMap, allowUnknown)
        {
        }
    }

    private static JsonSerializerOptions CreateOptions(bool allowUnknown) => new()
    {
        TypeInfoResolver = new DefaultJsonTypeInfoResolver(),
        Converters = { new TestUnionConverter(allowUnknown) },
    };

    [Fact]
    public void Write_DefaultUndefinedJsonElement_ThrowsClearJsonException()
    {
        var serializer = SystemTextJsonAhpSerializer.Default;
        var destination = new ChatMoveDestination { Value = default(JsonElement) };

        JsonException ex = Assert.Throws<JsonException>(() => serializer.SerializeToElement(destination));
        Assert.Contains(nameof(ChatMoveDestination), ex.Message, StringComparison.Ordinal);

        JsonException testUnionEx = Assert.Throws<JsonException>(() =>
            JsonSerializer.Serialize(new TestUnion(default(JsonElement)), CreateOptions(allowUnknown: true)));
        Assert.Contains(nameof(TestUnion), testUnionEx.Message, StringComparison.Ordinal);
    }

    [Fact]
    public void Read_UnknownOrNonObjectPayload_RespectsAllowUnknown()
    {
        JsonSerializerOptions strict = CreateOptions(allowUnknown: false);
        Assert.Throws<JsonException>(() => JsonSerializer.Deserialize<TestUnion>("""{"kind":"future"}""", strict));
        Assert.Throws<JsonException>(() => JsonSerializer.Deserialize<TestUnion>("""{"other":1}""", strict));
        Assert.Throws<JsonException>(() => JsonSerializer.Deserialize<TestUnion>("""[1,2,3]""", strict));

        JsonSerializerOptions permissive = CreateOptions(allowUnknown: true);
        TestUnion? parsed = JsonSerializer.Deserialize<TestUnion>("""{"kind":"future","x":7}""", permissive);
        Assert.NotNull(parsed);
        JsonElement preserved = Assert.IsType<JsonElement>(parsed!.Value);
        Assert.Equal("future", preserved.GetProperty("kind").GetString());
        Assert.Equal(7, preserved.GetProperty("x").GetInt32());

        string reencoded = JsonSerializer.Serialize(parsed, permissive);
        using JsonDocument doc = JsonDocument.Parse(reencoded);
        Assert.Equal("future", doc.RootElement.GetProperty("kind").GetString());
        Assert.Equal(7, doc.RootElement.GetProperty("x").GetInt32());
    }
}

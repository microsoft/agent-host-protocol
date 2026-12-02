#nullable enable

using System.Collections.Generic;
using Xunit;

namespace Microsoft.AgentHostProtocol.Tests;

public sealed class StringOrMarkdownTests
{
    [Fact]
    public void ValueEquality_MatchesSameFormAndOrdinalText()
    {
        var plainA = StringOrMarkdown.FromPlain("hello");
        var plainB = StringOrMarkdown.FromPlain("hello");
        var plainOther = StringOrMarkdown.FromPlain("Hello");

        Assert.True(plainA.Equals(plainB));
        Assert.True(plainA.Equals((object)plainB));
        Assert.True(plainA == plainB);
        Assert.False(plainA != plainB);
        Assert.Equal(plainA.GetHashCode(), plainB.GetHashCode());

        Assert.False(plainA == plainOther);
        Assert.True(plainA != plainOther);

        var mdA = StringOrMarkdown.FromMarkdown("**bold**");
        var mdB = StringOrMarkdown.FromMarkdown("**bold**");
        Assert.True(mdA == mdB);
        Assert.Equal(mdA.GetHashCode(), mdB.GetHashCode());
    }

    [Fact]
    public void ValueEquality_MatchesEffectiveWireForm()
    {
        var plain = StringOrMarkdown.FromPlain("same");
        var markdown = StringOrMarkdown.FromMarkdown("same");
        var emptyPlain = StringOrMarkdown.FromPlain("");
        var emptyMarkdown = StringOrMarkdown.FromMarkdown("");
        var emptyA = new StringOrMarkdown();
        var emptyB = new StringOrMarkdown();

        Assert.NotEqual(plain, markdown);
        Assert.True(plain != markdown);
        Assert.Equal(emptyA, emptyPlain);
        Assert.True(emptyA == emptyPlain);
        Assert.Equal(emptyA.GetHashCode(), emptyPlain.GetHashCode());
        Assert.NotEqual(emptyA, emptyMarkdown);
        Assert.NotEqual(emptyPlain, emptyMarkdown);
        Assert.Equal(emptyA, emptyB);
        Assert.Equal(emptyA.GetHashCode(), emptyB.GetHashCode());

        string encoded = SystemTextJsonAhpSerializer.Default.Serialize(emptyA);
        StringOrMarkdown roundTripped = SystemTextJsonAhpSerializer.Default.Deserialize<StringOrMarkdown>(encoded);
        Assert.Equal(emptyA, roundTripped);
    }

    [Fact]
    public void ValueEquality_HandlesNullOperandsAndDictionaryKeys()
    {
        StringOrMarkdown? leftNull = null;
        StringOrMarkdown? rightNull = null;
        var value = StringOrMarkdown.FromPlain("key");

        Assert.True(leftNull == rightNull);
        Assert.False(leftNull != rightNull);
        Assert.False(value == leftNull);
        Assert.False(leftNull == value);
        Assert.False(value.Equals(null));

        var map = new Dictionary<StringOrMarkdown, int>
        {
            [StringOrMarkdown.FromPlain("item")] = 1,
            [StringOrMarkdown.FromMarkdown("item")] = 2,
        };
        Assert.Equal(1, map[StringOrMarkdown.FromPlain("item")]);
        Assert.Equal(2, map[StringOrMarkdown.FromMarkdown("item")]);
    }

    [Fact]
    public void ToString_ReturnsUnderlyingText()
    {
        Assert.Equal("plain", StringOrMarkdown.FromPlain("plain").ToString());
        Assert.Equal("**md**", StringOrMarkdown.FromMarkdown("**md**").ToString());
        Assert.Equal(string.Empty, new StringOrMarkdown().ToString());
    }
}

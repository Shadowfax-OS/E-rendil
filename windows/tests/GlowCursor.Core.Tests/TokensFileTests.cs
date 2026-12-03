using System.Text.Json;

namespace GlowCursor.Core.Tests;

public class TokensFileTests
{
    [Fact]
    public void LinkedTokensFile_IsPresentAndParsesAsJson()
    {
        var path = Path.Combine(AppContext.BaseDirectory, "glowcursor-tokens.json");

        Assert.True(File.Exists(path), $"tokens-bestand ontbreekt: {path}");

        using var doc = JsonDocument.Parse(File.ReadAllText(path));
        Assert.Equal(JsonValueKind.Object, doc.RootElement.ValueKind);
    }
}

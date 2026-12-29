using Microsoft.AspNetCore.Mvc.Testing;

public class HealthTests(WebApplicationFactory<Program> factory) : IClassFixture<WebApplicationFactory<Program>>
{
    [Fact]
    public async Task Health_returns_ok()
    {
        var response = await factory.CreateClient().GetAsync("/health");

        response.EnsureSuccessStatusCode();
    }
}

var builder = WebApplication.CreateBuilder(args);
builder.Services.AddHealthChecks();

var app = builder.Build();

app.MapGet("/", () => $"Hello from {app.Environment.ApplicationName}!");
app.MapHealthChecks("/health");

app.Run();

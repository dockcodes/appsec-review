var builder = WebApplication.CreateBuilder(args);
var app = builder.Build();

var admin = app.MapGroup("/admin").RequireAuthorization("AdminPolicy");
admin.MapGet("/stats", () => Results.Ok());
app.MapPost("/api/reports", (ReportDto dto) => Results.Ok())
   .RequireAuthorization();
app.MapGet("/ping", () => "pong");

app.Run();

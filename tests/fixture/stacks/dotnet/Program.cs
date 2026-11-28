var builder = WebApplication.CreateBuilder(args);
builder.Services.AddCors(o => o.AddPolicy("spa", p => p.SetIsOriginAllowed(_ => true).AllowCredentials().AllowAnyHeader()));
builder.Services.AddCors(o => o.AddPolicy("partner", p => p.WithOrigins("https://partner.acme.com").AllowCredentials()));
builder.Services.Configure<ForwardedHeadersOptions>(o =>
{
    o.ForwardedHeaders = ForwardedHeaders.XForwardedFor | ForwardedHeaders.XForwardedProto;
    o.KnownNetworks.Clear();
    o.KnownProxies.Add(IPAddress.Parse("10.0.0.10"));
});
builder.Services.ConfigureApplicationCookie(o =>
{
    o.Cookie.SecurePolicy = CookieSecurePolicy.SameAsRequest;
    o.Cookie.HttpOnly = true;
});
builder.Services.AddAuthentication().AddJwtBearer(o => o.TokenValidationParameters = new TokenValidationParameters
{
    ValidateAudience = false,
    ValidateIssuer = true,
    IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes("acme-jwt-signing-key-please-rotate")),
});
builder.Services.AddHttpClient("insecure").ConfigurePrimaryHttpMessageHandler(() => new HttpClientHandler
{
    ServerCertificateCustomValidationCallback = (msg, cert, chain, errors) => true
});
var app = builder.Build();
app.UseDeveloperExceptionPage();
if (app.Environment.IsDevelopment()) app.UseMigrationsEndPoint();
app.UseForwardedHeaders();
app.MapGet("/health", () => "ok").AllowAnonymous();
app.MapGet("/api/orders", (AppDb db) => db.Orders.ToList()).RequireAuthorization();
app.MapPost("/api/import", (Uri feed) => "queued");
app.Run();

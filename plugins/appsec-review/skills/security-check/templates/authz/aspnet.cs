public class InvoiceAuthzTests(WebApplicationFactory<Program> factory) : IClassFixture<WebApplicationFactory<Program>>
{
    [Fact] public async Task OtherTenantGets404AndGuestGets401() {
        var client = factory.WithWebHostBuilder(b => b.ConfigureTestServices(s => s.AddAuthentication("Test").AddScheme<AuthenticationSchemeOptions, TestAuthHandler>("Test", _ => { }))).CreateClient();
        Assert.Equal(HttpStatusCode.Unauthorized, (await client.GetAsync("/api/invoices/1")).StatusCode);
        client.DefaultRequestHeaders.Authorization = new("Test", "user-of-tenant-b");
        Assert.Equal(HttpStatusCode.NotFound, (await client.GetAsync("/api/invoices/1")).StatusCode); // invoice 1 belongs to tenant A
    }
}

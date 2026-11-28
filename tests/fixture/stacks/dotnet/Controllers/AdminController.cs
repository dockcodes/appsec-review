namespace Acme.Web.Controllers;

[Authorize(Roles = "Admin")]
public class AdminController : Controller
{
    [AllowAnonymous]
    public IActionResult Ping() => Ok();

    [HttpPost, ValidateAntiForgeryToken]
    public IActionResult Purge() => Ok();
}

[ApiController]
[Authorize]
[Route("api/webhooks")]
public class WebhooksController : ControllerBase
{
    [HttpPost, IgnoreAntiforgeryToken]
    public async Task<IActionResult> Receive([FromBody] WebhookPayload payload)
    {
        var body = await _http.GetStringAsync(payload.CallbackUrl);
        var fixedCall = await _http.GetStringAsync(PARTNER_URL);
        var rel = await _http.GetStringAsync("api/status");
        return Ok();
    }
}

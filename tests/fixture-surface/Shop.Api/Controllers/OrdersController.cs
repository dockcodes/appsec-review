using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace Shop.Controllers;

[ApiController]
[Route("api/[controller]")]
[Authorize]
public class OrdersController : ControllerBase
{
    [HttpGet("{id}")]
    public IActionResult Get(int id) => Ok();

    [HttpPost]
    [Authorize(Roles = "Admin")]
    public IActionResult Create(OrderDto dto) => Ok();

    [AllowAnonymous]
    [HttpGet("/status")]
    public IActionResult Status() => Ok();
}

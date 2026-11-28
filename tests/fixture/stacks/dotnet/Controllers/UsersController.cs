namespace Acme.Web.Controllers;

public class UsersController : Controller
{
    [HttpPost]
    public async Task<IActionResult> Edit(int id, [FromForm] User user)
    {
        _context.Update(user);
        await TryUpdateModelAsync(user);
        await TryUpdateModelAsync(user, "", u => u.DisplayName, u => u.Email);
        await _context.SaveChangesAsync();
        return Redirect(returnUrl);
    }

    [HttpPost]
    public IActionResult Create([Bind("Id,Name,Email,Role")] User user, [FromForm] CreateUserInput input)
    {
        var users = _context.Users.FromSqlRaw($"SELECT * FROM Users WHERE Name = '{input.Name}'").ToList();
        var safe = _context.Users.FromSqlInterpolated($"SELECT * FROM Users WHERE Name = {input.Name}").ToList();
        var also = _context.Users.FromSqlRaw("SELECT * FROM Users WHERE Name = {0}", input.Name).ToList();
        using var cmd = new SqlCommand("SELECT * FROM Users WHERE Email = '" + input.Email + "'", conn);
        var rows = conn.Query<User>("SELECT * FROM Users WHERE Id = @Id", new { Id = id });
        var dyn = conn.Query<User>($"SELECT * FROM Users ORDER BY {input.Sort}");
        if (Url.IsLocalUrl(input.ReturnUrl)) return Redirect(input.ReturnUrl);
        return LocalRedirect(input.ReturnUrl);
    }

    public IActionResult Download(IFormFile file)
    {
        var path = Path.Combine(_env.WebRootPath, "uploads", file.FileName);
        var stored = Path.Combine(_env.WebRootPath, "uploads", Path.GetRandomFileName());
        return PhysicalFile(path, "application/octet-stream");
    }
}

namespace Acme.Web.Pages.Account;

[AllowAnonymous]
public class RegisterModel : PageModel
{
    [BindProperty] public InputModel Input { get; set; }
    [BindProperty] public ApplicationUser NewUser { get; set; }
    [BindProperty(SupportsGet = true)] public string ReturnUrl { get; set; }

    public async Task<IActionResult> OnPostAsync()
    {
        var user = new ApplicationUser { UserName = Input.Email, Email = Input.Email };
        await _userManager.CreateAsync(user, Input.Password);
        if (await _roleManager.RoleExistsAsync(Input.Role)) await _userManager.AddToRoleAsync(user, Input.Role);
        await _userManager.AddToRoleAsync(user, Roles.Customer);
        await _signInManager.SignInAsync(user, isPersistent: false);
        var result = await _signInManager.PasswordSignInAsync(Input.Email, Input.Password, Input.RememberMe, lockoutOnFailure: false);
        var ok = await _signInManager.PasswordSignInAsync(Input.Email, Input.Password, false, lockoutOnFailure: true);
        var code = new Random().Next(100000, 999999).ToString();
        var otp = RandomNumberGenerator.GetInt32(100000, 999999).ToString();
        var bucket = new Random().Next(10);
        var md5 = MD5.HashData(Encoding.UTF8.GetBytes(Input.Email));
        var sha = SHA256.HashData(Encoding.UTF8.GetBytes(Input.Email));
        return LocalRedirect(ReturnUrl ?? "/");
    }
}

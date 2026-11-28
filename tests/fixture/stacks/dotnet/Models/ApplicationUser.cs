namespace Acme.Web.Models;

public class ApplicationUser : IdentityUser
{
    public string DisplayName { get; set; }
    public bool IsAdmin { get; set; }

    [BindNever, JsonIgnore]
    public Guid TenantId { get; set; }
}

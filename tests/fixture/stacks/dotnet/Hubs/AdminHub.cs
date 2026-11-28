namespace Acme.Web.Hubs;

[Authorize(Roles = "Admin")]
public class AdminHub : Hub
{
    public Task Broadcast(string msg) => Clients.All.SendAsync("msg", msg);
}

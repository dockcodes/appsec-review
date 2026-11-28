from app.web import redirect, url_has_allowed_host_and_scheme


def after_login(request):
    return redirect(request.args.get("next", "/"))


def after_login_safe(request):
    target = request.args.get("next", "/")
    if not url_has_allowed_host_and_scheme(target, allowed_hosts={"app.example.com"}):
        target = "/"
    return redirect(target)

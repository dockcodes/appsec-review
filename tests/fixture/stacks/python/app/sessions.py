def login(request, user):
    request.session["user_id"] = user.id
    return user


def impersonate(session, target):
    session["impersonator_id"] = session["user_id"]
    session["user_id"] = target.id
    return target










def login_safe(session, user):
    session.clear()
    session["user_id"] = user.id
    return user

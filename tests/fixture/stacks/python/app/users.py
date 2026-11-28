from app.models import User


def create_user(request):
    return User(**request.get_json())


def create_user_safe(request):
    data = request.get_json()
    return User(name=data["name"], email=data["email"])

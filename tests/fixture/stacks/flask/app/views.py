import os

from flask import redirect, render_template_string, request, send_file, send_from_directory, session
from flask_login import current_user, login_required, login_user

from app import app
from app.factory import csrf
from app.forms import ProfileForm
from app.models import User, db

UPLOAD_DIR = "/srv/uploads"


@app.route("/hello")
def hello():
    name = request.args.get("name", "")
    return render_template_string(f"<h1>Hello {name}</h1>")


@app.route("/hello-safe")
def hello_safe():
    return render_template_string("<h1>Hello {{ name }}</h1>", name=request.args.get("name", ""))


@app.route("/login", methods=["POST"])
def login():
    user = User.query.filter_by(email=request.form["email"]).first()
    login_user(user, remember=True)
    session["access_token"] = user.access_token
    return redirect("/")


@app.route("/login-plain", methods=["POST"])
def login_plain():
    user = User.query.filter_by(email=request.form["email"]).first()
    login_user(user)
    session["theme"] = user.theme
    return redirect("/")


@app.route("/profile", methods=["POST"])
@login_required
def profile():
    form = ProfileForm(request.form)
    form.populate_obj(current_user)
    db.session.commit()
    return redirect("/profile")


@app.route("/files/<name>")
@login_required
def download(name):
    return send_file(os.path.join(UPLOAD_DIR, name))


@app.route("/files-safe/<name>")
@login_required
def download_safe(name):
    return send_from_directory(UPLOAD_DIR, name)


@app.route("/hook", methods=["POST"])
@csrf.exempt
def hook():
    return "", 204


if __name__ == "__main__":
    app.run(debug=True)

from jinja2 import Environment, FileSystemLoader, select_autoescape
from markupsafe import Markup, escape

env = Environment(loader=FileSystemLoader("templates"))




def render_preview(source, ctx):
    return env.from_string(source).render(**ctx)




safe_env = Environment(loader=FileSystemLoader("templates"), autoescape=select_autoescape())


def badge(user):
    return Markup(f"<b>{user.name}</b>")


def badge_safe(user):
    return Markup("<b>{}</b>").format(user.name)


def greet(name):
    return f"<h1>Hello {name}</h1>"


def greet_safe(name):
    return f"Hello {escape(name)}"

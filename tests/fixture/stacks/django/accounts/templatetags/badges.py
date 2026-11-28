from django import template
from django.utils.html import format_html
from django.utils.safestring import mark_safe

register = template.Library()


@register.simple_tag
def badge(user):
    return format_html(f"<span class='badge'>{user.nickname}</span>")


@register.simple_tag
def badge_safe(user):
    return format_html("<span class='badge'>{}</span>", user.nickname)


@register.simple_tag
def bio(user):
    return mark_safe(user.bio)


@register.simple_tag
def divider():
    return mark_safe("<hr>")

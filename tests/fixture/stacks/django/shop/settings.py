import os

DEBUG = True
ALLOWED_HOSTS = ["*"]
SECRET_KEY = "django-insecure-0x9f8e7d6c5b4a3"
USE_X_FORWARDED_HOST = True
SESSION_SERIALIZER = "django.contrib.sessions.serializers.PickleSerializer"
ACCOUNT_EMAIL_VERIFICATION = "optional"
SOCIALACCOUNT_EMAIL_AUTHENTICATION_AUTO_CONNECT = True
HIJACK_PERMISSION_CHECK = "hijack.permissions.superusers_and_staff"
CSRF_COOKIE_SECURE = True

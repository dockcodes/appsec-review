import os

SECRET_KEY = "s3cr3t-signing-value"
SIGNING_KEY = os.environ["SIGNING_KEY"]
SESSION_COOKIE_SECURE = False
CSRF_COOKIE_SECURE = True
CELERY_ACCEPT_CONTENT = ["json", "pickle"]
CELERY_TASK_SERIALIZER = "json"

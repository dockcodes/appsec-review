import os


class Config:
    SECRET_KEY = os.environ["SECRET_KEY"]
    WTF_CSRF_ENABLED = False
    REMEMBER_COOKIE_DURATION = 3600 * 24 * 365
    SQLALCHEMY_DATABASE_URI = os.environ["DATABASE_URL"]

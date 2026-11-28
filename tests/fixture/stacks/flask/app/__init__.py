from flask import Flask
from flask_cors import CORS
from werkzeug.middleware.proxy_fix import ProxyFix

app = Flask(__name__)
app.secret_key = "dev"
app.config["SESSION_COOKIE_SECURE"] = False
app.wsgi_app = ProxyFix(app.wsgi_app, x_for=2, x_proto=1, x_host=1)
CORS(app, supports_credentials=True)
api_cors = CORS(app, origins=["https://app.example.com"], supports_credentials=True)

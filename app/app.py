import os
import configparser
from datetime import datetime, timezone
from flask import Flask, jsonify

# Settings come from a config file and environment variables, not hard-coded
CONFIG_FILE = os.environ.get("APP_CONFIG", "/etc/webapp/app.conf")
config = configparser.ConfigParser()
config.read(CONFIG_FILE)

APP_NAME = config.get("app", "name", fallback="webapp")
APP_ENV = os.environ.get("APP_ENV", "production")

app = Flask(__name__)


@app.route("/")
def index():
    return jsonify(message=f"Hello from {APP_NAME}", environment=APP_ENV)


@app.route("/health")
def health():
    return jsonify(status="ok", time=datetime.now(timezone.utc).isoformat()), 200

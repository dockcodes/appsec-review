import os
import tarfile
import tempfile

BASE_DIR = "/srv/reports"


def unpack(path, dest):
    with tarfile.open(path) as tar:
        tar.extractall(dest)


def unpack_safe(path, dest):
    with tarfile.open(path) as tar:
        tar.extractall(dest, filter="data")


def scratch():
    return tempfile.mktemp(suffix=".csv")


def scratch_safe():
    return tempfile.mkstemp(suffix=".csv")


def download(request):
    return open(os.path.join(BASE_DIR, request.args["name"]), "rb")


def logo():
    return open(os.path.join(BASE_DIR, "static", "logo.png"), "rb")

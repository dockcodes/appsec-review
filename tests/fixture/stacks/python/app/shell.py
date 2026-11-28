import os
import subprocess


def convert(path, out):
    subprocess.run(f"convert {path} {out}", shell=True)
    os.system("rm -rf " + out)
    subprocess.run(["convert", "--", path, out], check=True)
    return subprocess.check_output(["git", "log", "--", path])

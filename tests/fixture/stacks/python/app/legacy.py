import random, secrets, hashlib
from flask import request, redirect, make_response, url_for
def report(cursor):
    name = request.args.get("name")
    sql = f"SELECT * FROM users WHERE name = '{name}'"
    cursor.execute("SELECT * FROM users WHERE name = %s", (name,))
    q = "SELECT * FROM t WHERE id = %s" % name
    flt = f"(uid={name})"
    nodes = tree.xpath(f"//user[@name='{name}']")
    token = random.randint(0, 10**6)
    good = secrets.token_hex(16)
    resp = make_response("ok"); resp.set_cookie("s", "v", secure=False, httponly=True)
    with open(f"/srv/data/{name}") as fh: pass
    with open("/srv/data/static.txt") as fh: pass
    target = request.args.get("next")
    if target: return redirect(target)
    return redirect(url_for("home"))

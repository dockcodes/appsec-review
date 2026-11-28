"""Tiny, deliberately vulnerable HTTP app for tests/authz-test.sh. Binds 127.0.0.1 on a random port, prints the port.

/api/*     200 only for "Authorization: Bearer owner", 403 otherwise.
/register  POST JSON -> creates a user and KEEPS "role" from the body (the mass-assignment bug), sets cookie sid.
/me        the user of cookie sid, 401 without a session.
"""
import json
from http.server import BaseHTTPRequestHandler, HTTPServer

USERS = {}


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def reply(self, code, obj, headers=()):
        body = json.dumps(obj).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        for key, value in headers:
            self.send_header(key, value)
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(body)

    def session(self):
        for part in self.headers.get("Cookie", "").split(";"):
            key, _, value = part.strip().partition("=")
            if key == "sid":
                return USERS.get(value)
        return None

    def route(self):
        path = self.path.split("?")[0]
        length = int(self.headers.get("Content-Length") or 0)
        raw = self.rfile.read(length) if length else b""
        if path == "/register" and self.command == "POST":
            data = json.loads(raw or b"{}")
            sid = str(len(USERS) + 1)
            USERS[sid] = {"email": data.get("email"), "role": data.get("role", "customer")}  # vulnerable on purpose
            return self.reply(201, {"created": True}, [("Set-Cookie", "sid=%s; Path=/; HttpOnly" % sid)])
        if path == "/me":
            user = self.session()
            return self.reply(200, user) if user else self.reply(401, {"error": "unauthenticated"})
        if path.startswith("/api/"):
            if self.headers.get("Authorization", "") == "Bearer owner":
                return self.reply(200, {"id": path.rsplit("/", 1)[-1], "owner": True})
            return self.reply(403, {"error": "forbidden"})
        return self.reply(404, {"error": "not found"})

    do_GET = do_POST = do_PUT = do_PATCH = do_DELETE = do_HEAD = route


if __name__ == "__main__":
    server = HTTPServer(("127.0.0.1", 0), Handler)
    print(server.server_address[1], flush=True)
    server.serve_forever()

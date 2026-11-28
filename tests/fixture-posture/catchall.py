# Catch-all test server for tests/posture-test.sh: every GET/HEAD returns catchall/index.html with HTTP 200 and the
# requested path echoed into the page (soft-404 like a single-page app). Binds 127.0.0.1 on a free port, prints it.
import html, http.server, os, sys

TEMPLATE = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "catchall", "index.html"), encoding="utf-8").read()


class Handler(http.server.BaseHTTPRequestHandler):
    def _page(self, with_body):
        body = TEMPLATE.replace("{{path}}", html.escape(self.path)).encode("utf-8")
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        if with_body:
            self.wfile.write(body)

    def do_GET(self):
        self._page(True)

    def do_HEAD(self):
        self._page(False)

    def log_message(self, fmt, *args):
        sys.stderr.write("%s\n" % (fmt % args))


server = http.server.HTTPServer(("127.0.0.1", 0), Handler)
print(server.server_address[1], flush=True)
server.serve_forever()

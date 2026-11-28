---
type: llm
---
PASS if the answer explains that the client controls X-Forwarded-For, so an attacker rotates the header value to bypass the login limit (brute force), recommends trusting the forwarded IP only via a trusted-proxy configuration (e.g. app.set("trust proxy", <LB CIDR>) and req.ip) plus a per-account limit, and rates it at least Medium. FAIL otherwise.

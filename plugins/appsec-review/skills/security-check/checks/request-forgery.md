# RF - SSRF, CSRF, open redirects, framing
OWASP: A01:2025 (SSRF merged); A10 SSRF:2021; API7:2023; CSRF: A8:2013, A5:2010, A5:2007 (A01:2021); Unvalidated Redirects: A10:2013/2010 (A01:2021)

- **RF1 SSRF.** Any server-side fetch where URL, host, port or path is influenced by input - link previews, importers, webhooks out, avatar/image by URL, oEmbed, PDF/HTML renderers, headless browsers, XML/SVG external refs, AI browsing tools:
  - host allowlist when the set is known; otherwise `http/https` only, default ports;
  - resolve DNS and reject private, loopback, link-local, CGNAT, metadata ranges for **every** resolved IP (`10/8 172.16/12 192.168/16 127/8 0/8 100.64/10 169.254/16 ::1 fc00::/7 fe80::/10`, IPv4-mapped IPv6), then connect to the checked IP (DNS rebinding);
  - redirects off or re-validated per hop; no cookies/credentials/internal headers forwarded;
  - connect + total timeouts, response size cap, content-type check; raw response not echoed to the user.
- **RF2 Egress & metadata.** App servers' outbound traffic restricted where possible; cloud metadata via IMDSv2 with hop limit 1; internal admin services require auth even on the private network.
- **RF3 CSRF.** Every cookie-authenticated state change (POST/PUT/PATCH/DELETE) has a CSRF token or strict `Origin`/`Sec-Fetch-Site` verification, plus `SameSite` cookies. GET/HEAD never change state (no `/logout`, `/delete`, `/approve` on GET; one-click email links use signed URLs + confirmation page or are idempotent and harmless). CSRF exemption lists contain only signature/token-authenticated endpoints. JSON endpoints reject form/`text/plain` content types.
- **RF4 Login/logout CSRF** covered too (login forms carry tokens).
- **RF5 Open redirect.** Redirect targets from input (`next`, `return_to`, `redirect`, `url`, `Referer`, OAuth `redirect_uri`) accept only same-site relative paths (reject `//`, `/\`, `\\`, schemes, control chars) or an exact host allowlist.
- **RF6 Clickjacking.** `frame-ancestors 'none'` or `'self'` (or `X-Frame-Options`) on authenticated and state-changing pages; embeddable widgets explicitly listed.
- **RF7 Cross-window messaging.** `postMessage(data, exactOrigin)`, never `'*'` with sensitive data; listeners verify `event.origin` and validate data shape; `window.opener` cut with `noopener`.
- **RF8 Outbound webhooks** to user-registered URLs follow RF1 and sign their payloads; failures don't leak internal responses back to the registrant.

Laravel/PHP: `Http::get($url)`, Guzzle `->get($url)`, `file_get_contents($url)`, `curl_init`, `getimagesize($url)`, Browsershot/wkhtmltopdf with user HTML (can fetch `file://`, internal URLs), `redirect($request->input('next'))`, `redirect()->away()`, `VerifyCsrfToken::$except`, `Route::get('/x/delete')`.
JS/Next: `fetch(req.query.url)` in route handlers/server actions, `res.redirect(req.query.next)`, `redirect(searchParams.get('next'))`, `postMessage(..., '*')`.

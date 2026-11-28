# CFG - Security misconfiguration & hardening
OWASP: A02:2025; A05:2021; A6:2017; A5:2013; A6:2010; A10 Insecure Configuration Management:2003/04; A9 Remote Administration Flaws:2003; API7:2019; API8,API9:2023

- **CFG1 Production mode.** Debug off (`APP_DEBUG=false`, `NODE_ENV=production`, `DEBUG=False`); no stack traces, framework error pages, `phpinfo`, profilers, debug bars, Telescope/Horizon/queue dashboards without auth; source maps not public unless intended; no `dd()`/`var_dump`/`console.log` of data left in code paths.
- **CFG2 Security headers** on HTML responses: CSP (-> XSS7), `Strict-Transport-Security`, `X-Content-Type-Options: nosniff`, `Referrer-Policy: strict-origin-when-cross-origin` or stricter, `frame-ancestors`/`X-Frame-Options` (clickjacking), minimal `Permissions-Policy`; drop `X-Powered-By`/`Server` versions.
- **CFG3 CORS.** Exact-origin allowlist; never reflect arbitrary `Origin` or allow `null` with credentials; no `*` on authenticated APIs; minimal methods/headers; CORS is not authorization.
- **CFG4 Attack surface.** Unused routes, HTTP methods (TRACE), sample apps, default accounts, admin consoles, management ports and features disabled. Web root serves only public assets: no `.git`, `.env`, backups, `*.sql`, `composer.*`, `node_modules`, logs; `autoindex off`, `server_tokens off`.
- **CFG5 Least privilege runtime.** DB user without DDL/superuser for the app (separate migration user where feasible); containers non-root, no `--privileged`, no Docker socket mount, minimal capabilities, read-only FS where possible; cloud IAM scoped; buckets private with no public listing; Redis/DB/search/queue not published on public interfaces and require auth.
- **CFG6 Environment separation.** Distinct secrets, keys, DBs and storage per environment; staging non-indexable (`noindex` + auth) and without raw prod PII; feature flags default off; dev tools absent from prod builds.
- **CFG7 Inventory (API9).** Every exposed host, API version and endpoint known and owned; deprecated versions/hosts removed; OpenAPI/GraphQL introspection/docs not exposing internal endpoints in prod unless intended.
- **CFG8 Framework/parser defaults.** Body size, upload size, JSON depth, multipart parts limited; trusted proxies explicit (not `*` unless only reachable via your LB) so `X-Forwarded-For/Host/Proto` can't be spoofed; trusted hosts set (Host header attacks); XML entity loading off.
- **CFG9 Cookies/TLS config** -> AUTH7, CRY2. **Error handling config** -> errors-resilience.md.
- **CFG10 Config as code.** Dockerfiles, compose, k8s, nginx, IaC, CI reviewed like code; no plaintext secrets in them; drift detectable; minimal base images.
- **CFG11 Third-party services** (mail, storage, CDN, search, monitoring): least-privilege API keys, IP/domain restrictions where offered, webhooks signed.
- **CFG12 Email domain.** SPF, DKIM, DMARC (`p=quarantine|reject`) for sending domains; no open relay.

Laravel: `APP_DEBUG`, `APP_ENV`, `TrustProxies` (`$proxies = '*'`), `TrustHosts`, `config/cors.php` (`allowed_origins`, `supports_credentials`), Telescope/Horizon `gate()`, `php artisan storage:link` exposing only `storage/app/public`.
Nginx: deny `location ~ /\.(?!well-known)`, `client_max_body_size`, `add_header ... always`.

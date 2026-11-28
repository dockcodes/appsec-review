# Mode: posture - deployed configuration check (live, non-intrusive)

Correct code can still be deployed wrong: `.env` or `.git` in the web root, debug pages and profilers left on, missing headers, CORS that reflects any origin, a session page cached by a CDN. This mode probes the running application from outside, the way an opportunistic scanner would, and maps what it sees to check IDs.

## When
- Before and after a release or an infra change (proxy, CDN, WAF, container image, server move); after fixing a header, CORS or cookie setting (BL17: the live system is not always the reviewed one).
- `audit` of a project with a known deployment; on request ("posture", "sprawdź wdrożenie", "check the deployed site").
- Not instead of `diff`/`audit`: it sees symptoms, not causes.

## Authorization (mandatory)
- Run it only against a target the user owns or has written permission to test. **Ask the user to confirm** the exact base URL and that it is theirs; never infer it from a README, a link or a customer's domain. Never run it against third-party sites, shared hosting neighbours, CDNs or APIs you only call.
- Staging first, production after the user agrees. Tell them it sends about 40-120 GET/HEAD/OPTIONS requests at 150 ms intervals, with `User-Agent: appsec-review-posture/2.0` (so WAF or IDS alerts can be explained).
- The script refuses to run without `--authorized`; passing that flag is the user's confirmation, never yours by default.

## Run
1. Stacks: `bash "${CLAUDE_SKILL_DIR}/scripts/detect.sh"` in the repo that is deployed (e.g. `php laravel node`).
2. `bash "${CLAUDE_SKILL_DIR}/scripts/posture.sh" --authorized https://staging.example.com --stack laravel,node`
   Options: `--delay ms` (default 150; raise it for fragile hosts), `--timeout s` (default 10), `--format tsv` (one `severity id url evidence` line per finding, for CI or diffing two runs).
   Without `--stack` it adds probes for stacks fingerprinted from headers and HTML (`laravel_session`, `wp-content`, `__NEXT_DATA__`, `csrftoken`, `X-Powered-By`...).
3. Pass the app root (with a path prefix if the app lives under one). Off-origin redirects are reported, never followed: if `example.com` redirects to `www.example.com`, run it again on the final origin.

## What it checks
- Exposed artifacts (AC9): `.env*`, `.git`, `.svn`, `.hg`, backups and dumps (HEAD only), IDE/CI/compose files, logs, config backups, directory listings, source maps, admin tools; user enumeration (AC11).
- Debug and profilers (CFG1): phpinfo, Ignition/Whoops, Telescope/Horizon/Debugbar, Symfony profiler, Django `DEBUG=True` and debug toolbar, Rails dev pages, Werkzeug console, Spring Actuator/H2, pprof, ELMAH/trace.axd, Vite/Next dev builds, stack traces on 404 pages.
- Headers (CFG2), CORS (CFG3), cookies (AUTH7), caching of personalised HTML (BL8), `X-Forwarded-Host` reflection (INJ6/INT9), TLS: certificate trust and expiry, TLS 1.0/1.1, HTTP->HTTPS (CRY2), GraphQL introspection and API docs, `security.txt` (CFG7).
- Soft-404 aware: two random paths set the baseline; a probe counts only if it answers 2xx, matches a content signature and differs from the baseline. Exposed secrets are never printed, only their shape (`6 KEY=value lines, 2 secret-like names`).

## Triage
- Every line is a lead with evidence. Confirm Critical and High findings yourself with one `curl -sI <url>` (or `curl -s <url> | head -c 200` for non-secret files). **Never** download a whole `.env`, dump, archive or heap dump, and never paste their contents.
- C/H (exposed secrets, VCS metadata, dumps, open debug consoles, credentialed CORS): tell the user immediately. The fix is two-sided: block it at the web server or proxy AND treat every secret that was reachable as leaked (rotate `APP_KEY`, DB and API keys; check access logs for earlier downloads).
- Fix at the source and record it in the repo (nginx/Apache/Caddy rules, framework config, headers middleware, CDN rules), then run posture again to show it is gone.
- Known noise: `I` lines are context; CSP and `Permissions-Policy` gaps on a pure API host; `*` CORS on public assets; a `/admin/` login that is meant to be public. Say why you drop one.
- `stopped early` (429, budget, timeouts) means the result is partial: rerun with a larger `--delay`, never in parallel.

## What it cannot see
Authorization (IDOR, BFLA, tenant isolation; use `authz` mode), business logic, injection and XSS (code review), anything behind login (no credentials by design), internal services, other hosts and API versions you did not name, and files at unguessable paths. Zero findings != secure.

## Report
```
SECURITY posture https://staging.example.com - 5 findings (1/1/2/1)
[C] AC9 https://staging.example.com/.env - .env file exposed: 14 KEY=value lines, 5 secret-like names. Fix: deny dotfiles in nginx (`location ~ /\.(?!well-known)`), rotate every key in it.
[H] CFG1 https://staging.example.com/telescope - Telescope dashboard reachable. Fix: Telescope gate / disable in production.
Checked: posture (52 requests, stacks laravel,node). Skipped: TLS (plain HTTP staging).
```
Counts are C/H/M/L; `I` lines are not counted in the summary. Keep finding lines in the skill's standard format, with the URL in place of `file:line`.

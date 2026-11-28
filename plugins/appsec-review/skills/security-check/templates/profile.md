# Security profile - <project>
<!-- Maintained by the security-check skill (profile mode) and by people. Facts only, with file:line evidence.
     Read by every review: keep it short (<= 150 lines). Never put secrets, customer data or credentials here. -->
Updated: <YYYY-MM-DD>; Stacks: <output of scripts/detect.sh>; Surface: <N routes, M unauthenticated> (scripts/surface.sh)

## Assets and data classes
| Data / capability | Class (secret, PII, financial, tenant business, public) | Where stored | Who may read / write |
|---|---|---|---|

## Actors and roles
| Actor / role | Scope (platform, tenant, own records) | Can | Cannot | Assignable by |
|---|---|---|---|---|
<!-- include guest, each role, staff/support, integrations (API keys, webhooks), schedulers/jobs, AI agents/MCP keys -->

Default role at registration: <role> (enforced in <file:line>). Roles a user may pick or be invited with: <allowlist> (<file:line>).

## Tenancy
- Tenant key: <column>; resolved from: <session/subdomain/token, never request params> (<file:line>)
- Scoping mechanism: <global scope / RLS / repository> (<file:line>); secondary stores (cache keys, search index, queues, files, websockets, exports): <how scoped>
- Escape hatches (authorized paths only): <helper/method> (<file:line>) -> also listed in `.appsec-review/patterns.txt`
- Empty/null tenant means: <deny / platform - must be deny>

## Identity and sessions
- Login paths: <password, remember-me, social (providers), SSO, magic link, API tokens, MCP/agent keys> - MFA enforced on: <...>
- Session regeneration and state reset on login/logout: <file:line>; impersonation: <who, how stop is verified, audit> (<file:line>)
- Tenant/account switch: <how permissions cache is reset>

## Entry points and trust boundaries
- Public/unauthenticated endpoints (intended): <list or surface.sh filter>
- Webhooks in (signature, replay): <...>; outbound fetches to user URLs (SSRF guard): <...>
- Proxy/CDN chain and trusted proxy CIDRs: <CDN -> LB -> app> (<config file>); origin locked to CDN: <yes/no>
- Public identifiers (embed tokens, publishable keys) and what they may do: <...>

## Sensitive flows
<!-- money, quotas/plans, exports, invitations, account deletion, role changes, integrations; for each: controls (idempotency, locks, re-validation, approvals) with file:line -->

## Controls inventory
CSRF: <...>; Rate limits: <keys, routes>; Security headers/CSP: <where set>; Upload handling: <...>; Secrets: <where loaded>; Logging/audit: <...>; Error reporting/scrubbing: <...>

## Accepted risks
See `.appsec-review/accepted.txt` (ID, path, until=date, reason, owner). Summary: <...>

## Open items
<!-- known gaps with severity and owner; remove when fixed -->

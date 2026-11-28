# Mode: profile - project security profile

Creates or refreshes `.appsec-review/profile.md` in the project from `templates/profile.md`. Every later review reads it first, so generic checks become project-specific: who the roles are, how tenants are scoped, which helpers bypass scoping, which risks were accepted.

## When
- First `audit` of a repository (audit starts here when the file is missing).
- A diff adds or changes a role/permission, tenant scoping, a login path, an integration/webhook, a public endpoint, a proxy/CDN rule, or a money/quota flow -> update the affected section in the same change.
- On request ("security profile", "profil bezpieczeństwa").

## Steps
1. `bash "${CLAUDE_SKILL_DIR}/scripts/detect.sh" -v` -> stacks. Read the stack checklists only as needed.
2. `bash "${CLAUDE_SKILL_DIR}/scripts/surface.sh"` -> route inventory (method, route, kind, file:line, auth hint). Count routes; list the unauthenticated ones and anything with an empty auth hint for review.
3. Fill the template from code, not from assumptions. Each fact gets `file:line`. Where the code doesn't settle it, write `unknown - <what would settle it>`; never guess.
   - Roles: role enum/table, seeders, policy/voter/guard classes, `Gate::before`/superuser shortcuts, who can assign what (BL1/BL2).
   - Tenancy: global scopes/RLS/middleware resolving the tenant; grep the escape hatches (`withoutGlobalScope`, custom "across tenants" helpers, raw table access) and add them to `<repo>/.appsec-review/patterns.txt` so the scanner flags new uses (`ID ~~ - ~~ @PHP ~~ - ~~ acrossTenants[(] ~~ - ~~ tenant scope bypass: authorized paths only (X1)`).
   - Identity: login controllers, remember-me, social/SSO callbacks, impersonation service, MFA middleware, session regeneration, logout (BL4-BL6).
   - Trust boundaries: trusted proxies config, CDN, webhooks, outbound HTTP clients, public tokens (BL7-BL9).
4. Write or update `.appsec-review/profile.md` (<= 150 lines). Keep human-written sections; mark what you changed in the `Updated:` line.
5. Create `.appsec-review/accepted.txt` only when the user accepts a risk: one line per risk, `ID path[:line] until=YYYY-MM-DD reason (owner)`; the scanner hides matching leads until the date and warns when it expires.
6. Report: `SECURITY profile - <n> roles, <m> tenant escape hatches, <k> unauthenticated routes, <u> unknowns` + the open items. Suggest `authz` mode next: the profile's roles x the surface = the authorization matrix.

Never write secrets, credentials, customer data or production hostnames that aren't already public into the profile.

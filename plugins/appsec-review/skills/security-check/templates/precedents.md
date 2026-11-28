# Security precedents - <project>
<!-- Read by the security-check skill before every review (copy to .appsec-review/precedents.md).
     Purpose: fewer false positives without hiding real bugs. State facts about THIS codebase, with file:line
     evidence where possible. Never write secrets here. Keep it under ~60 lines. -->

## Hard exclusions (never report)
<!-- Classes that cannot occur here, and why. Example lines: -->
- SQL injection through the ORM: all queries go through Prisma; only `$queryRawUnsafe`/`$executeRawUnsafe` can inject (none allowed by lint rule X).
- CSRF on `/api/*`: stateless bearer tokens only, no cookies on that host (`src/middleware.ts:12`).
- Findings in `scripts/dev/**` - local developer tooling, never deployed.

## Signal quality (report only when ...)
<!-- Thresholds that match this team's risk appetite. Example lines: -->
- Rate limiting: only on authentication, password reset, signup and metered/billing endpoints.
- XSS: only when the value can come from another user or an external system (not the user's own profile field shown only to them).
- Missing headers/hardening: audit mode only.

## Precedents (environment facts)
<!-- Things a reviewer cannot see from one diff. Example lines: -->
- Tenant scoping is enforced by the global scope `TenantScope` (`app/Models/Concerns/BelongsToTenant.php`); `withoutGlobalScope` is allowed only in `app/Platform/**`.
- `X-Forwarded-For` is trusted only from the load balancer CIDR set in `config/trustedproxy.php`.
- IDs in URLs are UUIDv7 - unguessable, still authorized by policies.
- Admin panel is reachable only through the VPN (infra ticket OPS-123) - still review authz, but severity -1.

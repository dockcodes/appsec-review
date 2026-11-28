# DES - Secure design & business logic
OWASP: A06:2025; A04:2021; A1 Unvalidated Input:2003/04; API6:2023; ASI09:2026
Use in `design` mode before implementing, and when a diff adds a module, flow, integration or anything with money.

## Threat model (answer in <=6 lines, put into the plan)
1. **Assets** - what data, money, capability or reputation does it touch?
2. **Actors** - guest, user, other tenant, each role, staff, integration, scheduler, AI agent, bot.
3. **Entry points** - routes, server actions, jobs, webhooks, imports, emails, MCP/LLM tools, CLI.
4. **Trust boundaries** - browser->server, tenant->tenant, app->3rd party, user content->LLM, worker->DB.
5. **Abuse cases** - enumerate, replay, race, skip a step, tamper client values, automate at scale, exhaust cost, poison data others will see.
6. **Controls** - which existing mechanism (policy, scope, signature, unique index, limiter, approval) stops each; missing -> design it now.

## Checks
- **DES1 Abusable flows (API6).** Signup, trial, referral, voucher, contact/lead forms, booking, invitations, scraping-prone listings: rate limits, CAPTCHA/step-up, per-entity uniqueness, anomaly alerts.
- **DES2 Business rules server-side** (quotas, max items, one-per-user, balance >= 0, allowed transitions) and backed by DB constraints.
- **DES3 Isolation by design.** Tenant boundary present in data model, cache, files, search, queues, websockets, exports; privileged operations need an explicit permission, not just login.
- **DES4 Secure defaults.** New settings/features default to off/private/least privilege; empty config = feature absent, not open; sharing is opt-in.
- **DES5 Defense in depth.** Critical assets guarded by >=2 independent controls (scope + policy; signature + replay store; validation + parameterization).
- **DES6 Irreversible actions** (payments, deletion, ledger entries, external sends, signatures): explicit authorization, confirmation, audit entry, idempotency key, soft-delete/undo where possible.
- **DES7 Automation parity.** Cron jobs, automations, agents and retries apply the same authorization as human paths and have loop/explosion guards.
- **DES8 Separation of duties** for high-value operations (maker-checker: who creates != who approves payouts/refunds/role grants).
- **DES9 Privacy by design.** Minimization, purpose limitation, retention, export/delete paths; consent decisions enforced server-side, not only in the banner.
- **DES10 Reuse vetted building blocks** (framework auth, policies, ORM, sanitizers, crypto libs); document every deliberate deviation and who accepted the risk.
- **DES11 Negative tests ship with the feature**: unauthorized, other tenant, invalid/oversized input, replay, concurrent requests, failure of each dependency.
- **DES12 Information design.** Screens/APIs show each actor only what they need; never reveal internal-only fields, other tenants' existence or staff-only flags to clients.
- **DES12 Suppressions are reviewed.** Inline `appsec-ignore` comments, accepted risks, baselines, project patterns and scanner settings added in a diff are part of the review: each names the check, a reason and (for accepted risks) an expiry; none hides a real reachable issue.

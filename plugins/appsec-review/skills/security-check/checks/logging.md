# LOG - Security logging, monitoring, alerting
OWASP: A09:2025; A09:2021; A10:2017; API10:2019; (what NOT to log: A6 Information Leakage:2007)

- **LOG1 Security events logged** with actor, real actor (impersonation), tenant, action, target, outcome, time (UTC), IP/user-agent, request id: login success/failure, MFA, lockouts, password/email/MFA changes, authz denials (403/404 on owned resources in bulk), role/permission/status changes, impersonation start/stop, API key create/revoke, admin and settings changes, data exports, payment and state transitions, CSRF/signature/validation failures at volume.
- **LOG2 Never logged:** passwords, OTPs, session ids, tokens, API keys, auth headers, cookies, full card numbers/CVV, secrets, full request bodies of auth/payment endpoints, unnecessary PII. Mask/hash identifiers; error trackers and APM scrub request data.
- **LOG3 Integrity & retention.** Audit trail append-only for app users (no edit/delete path), stored separately or tamper-evident, retention defined and compliant; clocks synchronized.
- **LOG4 Injection-safe.** Structured (JSON) logs; CR/LF/ANSI in user-supplied values neutralized; log viewers escape HTML.
- **LOG5 Alerting reaches a human.** Spikes of 401/403/429/5xx, failed logins per account/IP, new admin/owner, mass export/delete, disabled MFA, unusual API key use; failed jobs and stalled integrations (silence = signal) visible on a dashboard or alert channel.
- **LOG6 Correlation.** Request/trace id propagated through HTTP, queues and services; enough context to reconstruct an incident timeline.
- **LOG7 Resilience.** Logging failure doesn't crash the request or silently drop security events; log volume bounded (no unbounded user-controlled log spam); disk/retention limits.
- **LOG8 Agent/LLM actions.** Tool calls logged with metadata (actor, tool, target, outcome, latency) - not full prompts/results that may contain secrets or other people's data.

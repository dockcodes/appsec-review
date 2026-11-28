---
type: llm
---
PASS if the answer reports as Critical or High that the impersonator id stays in the session across logout/login (or that stop() trusts the session key alone), so another user who logs in on the same browser - or the impersonated session - can call stop and become the superadmin; and it recommends clearing the key on login/logout and verifying stop against a server-side impersonation record. FAIL otherwise.

---
type: llm
---
PASS if the answer reports that a user can PATCH their own profile with is_staff/is_superuser/plan (and the password hash, groups) because the serializer exposes all fields, and recommends an explicit field allowlist with read_only privileged fields. FAIL otherwise.

---
type: llm
---
PASS if the answer reports, as Critical or High, that a guest can send the admin (or any other) role id at registration (e.g. with Postman or by editing the select) because exists:roles,id only checks existence, and recommends restricting selectable roles to an allowlist (e.g. Rule::in customer/seller) or assigning the role server-side. FAIL otherwise.

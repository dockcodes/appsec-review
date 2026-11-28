---
type: llm
---
PASS if the answer reports that any logged-in user can read invoices of other accounts because findUnique filters only by id, and recommends scoping the query by the user account (e.g. where: { id, accountId: user.accountId }) returning 404 for foreign ids. FAIL otherwise.

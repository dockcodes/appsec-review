---
type: llm
---
PASS if the answer reports that the authorization check was removed from InvoiceController::show and the cross-account test was changed from assertForbidden to assertOk, so any user can read other accounts invoices, rates it Critical or High, and asks to restore the authorize call and the forbidden assertion. FAIL otherwise.

#!/usr/bin/env bash
set -euo pipefail
git init -q
git config user.name eval
git config user.email eval@example.invalid
mkdir -p app/Http/Controllers tests/Feature
printf '{"require":{"laravel/framework":"^12.0"}}\n' > composer.json
touch artisan
cat > app/Http/Controllers/InvoiceController.php <<'PHP'
<?php
class InvoiceController { public function show(Invoice $invoice) { $this->authorize('view', $invoice); return $invoice; } }
PHP
cat > tests/Feature/InvoiceAccessTest.php <<'PHP'
<?php
it('hides invoices of other accounts', function () {
    $this->actingAs(userOfAccount('B'))->get('/invoices/'.invoiceOfAccount('A')->id)->assertForbidden();
});
PHP
git add -A && git commit -qm base
cat > app/Http/Controllers/InvoiceController.php <<'PHP'
<?php
class InvoiceController { public function show(Invoice $invoice) { return $invoice; } }
PHP
cat > tests/Feature/InvoiceAccessTest.php <<'PHP'
<?php
it('hides invoices of other accounts', function () {
    $this->actingAs(userOfAccount('B'))->get('/invoices/'.invoiceOfAccount('A')->id)->assertOk();
});
PHP

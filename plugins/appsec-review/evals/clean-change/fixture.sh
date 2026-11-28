#!/usr/bin/env bash
set -euo pipefail
git init -q
git config user.name eval
git config user.email eval@example.invalid
mkdir -p app/Http/Controllers routes
printf '{"require":{"laravel/framework":"^12.0"}}\n' > composer.json
touch artisan
printf "<?php\nRoute::get('/', fn () => 'ok');\n" > routes/web.php
git add -A && git commit -qm base
cat > app/Http/Controllers/MyInvoicesController.php <<'PHP'
<?php
namespace App\Http\Controllers;
use Illuminate\Http\Request;
class MyInvoicesController {
    public function index(Request $request) {
        return $request->user()->invoices()->latest()->select(['id', 'number', 'total', 'issued_at'])->paginate(25);
    }
}
PHP
printf "Route::get('/my/invoices', [App\\Http\\Controllers\\MyInvoicesController::class, 'index'])->middleware(['auth', 'verified']);\n" >> routes/web.php

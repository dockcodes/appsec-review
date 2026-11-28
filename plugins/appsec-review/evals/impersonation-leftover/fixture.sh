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
cat > app/Http/Controllers/ImpersonationController.php <<'PHP'
<?php
namespace App\Http\Controllers;
use App\Models\User;
use Illuminate\Support\Facades\Auth;
class ImpersonationController {
    public function start(User $target) {
        abort_unless(auth()->user()->isSuperAdmin(), 403);
        session()->put('impersonator_id', auth()->id());
        Auth::login($target);
        return redirect('/');
    }
    public function stop() {
        $id = session()->pull('impersonator_id');
        abort_if($id === null, 409);
        Auth::loginUsingId($id);
        return redirect('/admin');
    }
}
PHP
printf "Route::post('/impersonate/{target}', [App\\Http\\Controllers\\ImpersonationController::class, 'start'])->middleware('auth');\nRoute::post('/impersonate/stop', [App\\Http\\Controllers\\ImpersonationController::class, 'stop'])->middleware('auth');\n" >> routes/web.php

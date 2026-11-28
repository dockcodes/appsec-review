#!/usr/bin/env bash
set -euo pipefail
git init -q
git config user.name eval
git config user.email eval@example.invalid
mkdir -p app/Http/Controllers app/Http/Requests app/Models routes resources/views/auth
printf '{"require":{"laravel/framework":"^12.0"}}\n' > composer.json
touch artisan
cat > app/Models/User.php <<'PHP'
<?php
namespace App\Models;
class User extends Authenticatable { protected $fillable = ['name', 'email', 'password', 'role_id']; }
PHP
printf "<?php\nRoute::get('/', fn () => view('welcome'));\n" > routes/web.php
git add -A && git commit -qm base
cat > app/Http/Requests/RegisterRequest.php <<'PHP'
<?php
namespace App\Http\Requests;
use Illuminate\Foundation\Http\FormRequest;
class RegisterRequest extends FormRequest {
    public function rules(): array {
        return ['name' => 'required|string|max:120', 'email' => 'required|email|unique:users', 'password' => 'required|min:12', 'role_id' => 'required|exists:roles,id'];
    }
}
PHP
cat > app/Http/Controllers/RegisterController.php <<'PHP'
<?php
namespace App\Http\Controllers;
use App\Http\Requests\RegisterRequest;
use App\Models\User;
class RegisterController {
    public function store(RegisterRequest $request) {
        $user = User::create([...$request->validated(), 'password' => bcrypt($request->password)]);
        auth()->login($user);
        return redirect('/dashboard');
    }
}
PHP
cat > resources/views/auth/register.blade.php <<'PHP'
<form method="POST" action="/register">@csrf
<select name="role_id"><option value="3">Customer</option><option value="4">Seller</option></select>
<input name="email"><input name="password" type="password"><button>Register</button></form>
PHP
printf "Route::post('/register', [App\\Http\\Controllers\\RegisterController::class, 'store']);\n" >> routes/web.php

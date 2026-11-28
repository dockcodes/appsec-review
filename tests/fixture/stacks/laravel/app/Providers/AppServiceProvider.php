<?php

namespace App\Providers;

use App\Models\User;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\ServiceProvider;
use Laravel\Passport\Passport;

class AppServiceProvider extends ServiceProvider
{
    public function boot(): void
    {
        Model::unguard();
        Gate::before(fn (User $user) => $user->is_superadmin ? true : null);
        Passport::enablePasswordGrant();
        Passport::hashClientSecrets();
    }
}

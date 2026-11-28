<?php

namespace App\Http\Controllers\Auth;

use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\URL;

class MagicLinkController
{
    public function login(Request $request, User $user)
    {
        Auth::login($user);

        return redirect('/dashboard');
    }

    public function send(User $user)
    {
        $link = URL::signedRoute('magic.login', ['user' => $user->id]);
        $ok = URL::temporarySignedRoute('magic.login', now()->addMinutes(15), ['user' => $user->id]);

        return $ok;
    }

    public function callback(Request $request, User $user)
    {
        Auth::guard('web')->login($user);
        $request->session()->regenerate();

        return redirect()->intended('/');
    }
}

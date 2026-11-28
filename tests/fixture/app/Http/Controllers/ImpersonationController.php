<?php
class ImpersonationController {
    public function start($admin, $target) { session()->put('impersonator_id', $admin->id); Auth::login($target); }
    public function remembered() { return Auth::viaRemember(); }
    public function ip(Request $request) { return explode(',', $request->header('X-Forwarded-For'))[0]; }
    public function rules() { return ['account_id' => ['nullable', 'exists:accounts,id'], 'name' => ['required']]; }
    const ADMIN_ID = 1;
    public function link($path) { return Storage::temporaryUrl($path, now()->addHour()); }
    public function config() { return response($js)->header('Cache-Control', 'public, max-age=86400, immutable'); }
    public function export($out, $row) { fputcsv($out, $row); }
}

<?php

use App\Http\Controllers\ReportController;
use Illuminate\Routing\Middleware\ThrottleRequests;
use Illuminate\Support\Facades\Route;

Route::impersonate();

Route::middleware(['auth', 'verified'])->group(function () {
    Route::get('/reports/{report}', [ReportController::class, 'show'])->withoutMiddleware('verified');
    Route::post('/reports/export', [ReportController::class, 'export'])->withoutMiddleware(ThrottleRequests::class);
});

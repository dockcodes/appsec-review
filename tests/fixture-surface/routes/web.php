<?php

use App\Http\Controllers\DashboardController;
use App\Http\Controllers\InvoiceController;
use App\Http\Controllers\StripeWebhookController;
use Illuminate\Support\Facades\Route;

Route::get('/', fn () => view('welcome'));
Route::post('/stripe/webhook', StripeWebhookController::class);

Route::middleware(['auth', 'verified'])->group(function () {
    Route::get('/dashboard', [DashboardController::class, 'index'])->name('dashboard');
    Route::resource('invoices', InvoiceController::class);

    Route::prefix('admin')->middleware('can:admin')->group(function () {
        Route::get('/users/{user}', [DashboardController::class, 'user']);
        Route::post('/impersonate/{user}', [DashboardController::class, 'impersonate']);
    });
});

Route::match(['get', 'post'], '/export/{report}', [InvoiceController::class, 'export'])
    ->middleware('signed');

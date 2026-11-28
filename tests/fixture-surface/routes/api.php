<?php

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

Route::get('/user', function (Request $request) {
    return $request->user();
})->middleware('auth:sanctum');

Route::post('/register', [RegisterController::class, 'store']);

Route::group(['prefix' => 'v1', 'middleware' => ['auth:sanctum', 'tenant']], function () {
    Route::apiResource('projects', ProjectController::class);
    Route::patch('/profile', [ProfileController::class, 'update']);
});

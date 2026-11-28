<?php
Route::get('/posts/{post}/delete', [PostController::class, 'destroy']);
Route::post('/posts', [PostController::class, 'store'])->middleware('auth');

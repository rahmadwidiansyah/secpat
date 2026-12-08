<?php

use App\Http\Controllers\Api\V1\Auth\AuthController;
use Illuminate\Support\Facades\Route;

Route::get('/', function () {
    return view('welcome');
});

// Dashboard SPA session login. Uses the web middleware stack so the browser
// receives a session cookie and CSRF protection. API reads stay under /api/v1.
Route::post('api/v1/auth/session-login', [AuthController::class, 'sessionLogin'])
    ->middleware('throttle:10,1');

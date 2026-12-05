<?php

use App\Http\Controllers\CachedPostController;
use App\Http\Controllers\NaivePostController;
use App\Http\Controllers\OptimizedPostController;
use Illuminate\Support\Facades\Route;

Route::prefix('naive')->name('naive.')->middleware('connection:naive')->group(function () {
    Route::apiResource('categories.posts', NaivePostController::class)
        ->only(['index', 'show'])
        ->shallow();
});

Route::prefix('optimized')->name('optimized.')->middleware('connection:optimized')->group(function () {
    Route::apiResource('categories.posts', OptimizedPostController::class)
        ->only(['index', 'show'])
        ->shallow();
});

Route::prefix('cached')->name('cached.')->middleware('connection:optimized')->group(function () {
    Route::apiResource('categories.posts', CachedPostController::class)
        ->only(['index', 'show'])
        ->shallow();
});

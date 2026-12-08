<?php

use App\Http\Controllers\Api\V1\Admin\AssignmentController;
use App\Http\Controllers\Api\V1\Admin\AuditLogController;
use App\Http\Controllers\Api\V1\Admin\BuildingController;
use App\Http\Controllers\Api\V1\Admin\CheckpointController;
use App\Http\Controllers\Api\V1\Admin\DeviceController as AdminDeviceController;
use App\Http\Controllers\Api\V1\Admin\DutySessionController as AdminDutySessionController;
use App\Http\Controllers\Api\V1\Admin\FaceVerificationController;
use App\Http\Controllers\Api\V1\Admin\GuardController;
use App\Http\Controllers\Api\V1\Admin\IncidentAdminController;
use App\Http\Controllers\Api\V1\Admin\IncidentDocumentController;
use App\Http\Controllers\Api\V1\Admin\IncidentPriorityController;
use App\Http\Controllers\Api\V1\Admin\PatrolSessionController as AdminPatrolSessionController;
use App\Http\Controllers\Api\V1\Admin\QrCodeController;
use App\Http\Controllers\Api\V1\Admin\RouteController;
use App\Http\Controllers\Api\V1\Admin\ScheduleController;
use App\Http\Controllers\Api\V1\Admin\ShiftController;
use App\Http\Controllers\Api\V1\Admin\ZoneController;
use App\Http\Controllers\Api\V1\Auth\AuthController;
use App\Http\Controllers\Api\V1\Auth\SetupController;
use App\Http\Controllers\Api\V1\Device\DeviceController;
use App\Http\Controllers\Api\V1\Mobile\BootstrapController;
use App\Http\Controllers\Api\V1\Mobile\DutySessionController;
use App\Http\Controllers\Api\V1\Mobile\FaceVerificationController as MobileFaceVerificationController;
use App\Http\Controllers\Api\V1\Mobile\IncidentController;
use App\Http\Controllers\Api\V1\Mobile\MasterDataController;
use App\Http\Controllers\Api\V1\Mobile\MediaController;
use App\Http\Controllers\Api\V1\Mobile\PatrolSessionController;
use App\Http\Controllers\Api\V1\Mobile\ScheduleController as MobileScheduleController;
use App\Http\Controllers\Api\V1\Mobile\SyncController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->middleware('throttle:api')->group(function () {
    Route::get('setup/status', [SetupController::class, 'status']);
    Route::post('setup', [SetupController::class, 'store']);

    Route::post('auth/login', [AuthController::class, 'login'])->middleware('throttle:auth');

    Route::middleware(['auth:sanctum', 'active'])->group(function () {
        Route::post('auth/logout', [AuthController::class, 'logout']);
        Route::get('auth/me', [AuthController::class, 'me']);
        Route::patch('auth/password', [AuthController::class, 'changePassword']);

        Route::post('devices/register', [DeviceController::class, 'register']);
        Route::post('devices/fcm-token', [DeviceController::class, 'fcmToken']);

        Route::get('bootstrap', [BootstrapController::class, 'index']);
        Route::get('my/schedules', [MobileScheduleController::class, 'index']);

        Route::get('checkpoints/qr-keys', [QrCodeController::class, 'publicKeys']);
        Route::get('checkpoints', [MasterDataController::class, 'checkpoints']);
        Route::get('routes/{route}', [MasterDataController::class, 'route']);

        Route::middleware('role:guard')->group(function () {
            Route::post('duty-sessions/start', [DutySessionController::class, 'start']);
            Route::post('duty-sessions/{dutySession}/end', [DutySessionController::class, 'end']);

            Route::post('face-verifications', [MobileFaceVerificationController::class, 'store']);

            Route::post('patrol-sessions', [PatrolSessionController::class, 'store']);
            Route::post('patrol-sessions/{patrolSession}/events', [PatrolSessionController::class, 'events']);
            Route::post('patrol-sessions/{patrolSession}/complete', [PatrolSessionController::class, 'complete']);
        });

        Route::get('face-verifications', [MobileFaceVerificationController::class, 'index'])
            ->middleware('role:guard,supervisor');
        Route::get('face-verifications/{faceVerification}', [MobileFaceVerificationController::class, 'show'])
            ->middleware('role:guard,supervisor');

        Route::get('patrol-sessions/{patrolSession}', [PatrolSessionController::class, 'show'])
            ->middleware('role:guard,supervisor');

        Route::middleware('role:guard,supervisor')->group(function () {
            Route::post('sync/push', [SyncController::class, 'push']);
            Route::get('sync/pull', [SyncController::class, 'pull']);
            Route::get('sync/status', [SyncController::class, 'status']);

            Route::post('media/upload-sessions', [MediaController::class, 'createUploadSession']);
            Route::put('media/{media}/content', [MediaController::class, 'storeContent']);
            Route::post('media/{media}/complete', [MediaController::class, 'complete']);
            Route::get('media/{media}/download', [MediaController::class, 'download']);
            Route::get('evidences/{media}/download', [MediaController::class, 'download']);

            Route::post('incidents', [IncidentController::class, 'store']);
            Route::get('incidents', [IncidentController::class, 'index']);
            Route::get('incidents/urgent', [IncidentController::class, 'urgent']);
            Route::get('incidents/{incident}', [IncidentController::class, 'show']);
            Route::post('incidents/{incident}/acknowledge', [IncidentController::class, 'acknowledge']);
        });

        Route::prefix('admin')->middleware('role:supervisor')->group(function () {
            Route::get('face-verifications/review-queue', [FaceVerificationController::class, 'index']);
            Route::patch('face-verifications/{faceVerification}/review', [FaceVerificationController::class, 'review']);

            Route::get('guards', [GuardController::class, 'index']);
            Route::post('guards', [GuardController::class, 'store']);
            Route::get('guards/{guard}', [GuardController::class, 'show']);
            Route::patch('guards/{guard}', [GuardController::class, 'update']);
            Route::post('guards/{guard}/reset-password', [GuardController::class, 'resetPassword']);
            Route::delete('guards/{guard}', [GuardController::class, 'destroy']);

            Route::get('devices', [AdminDeviceController::class, 'index']);
            Route::delete('devices/{device}', [AdminDeviceController::class, 'revoke']);

            Route::apiResource('buildings', BuildingController::class)->except(['create', 'edit']);
            Route::apiResource('zones', ZoneController::class)->except(['create', 'edit']);
            Route::apiResource('checkpoints', CheckpointController::class)->except(['create', 'edit']);
            Route::apiResource('routes', RouteController::class)->except(['create', 'edit']);
            Route::apiResource('shifts', ShiftController::class)->except(['create', 'edit']);
            Route::apiResource('schedules', ScheduleController::class)->except(['create', 'edit']);
            Route::apiResource('assignments', AssignmentController::class)->except(['create', 'edit', 'show']);

            Route::post('schedules/{schedule}/publish', [ScheduleController::class, 'publish']);

            Route::get('duty-sessions', [AdminDutySessionController::class, 'index']);
            Route::get('patrol-sessions', [AdminPatrolSessionController::class, 'index']);
            Route::get('incident-priorities', [IncidentPriorityController::class, 'index']);

            Route::get('incidents', [IncidentAdminController::class, 'index']);

            Route::patch('incidents/{incident}/priority', [IncidentAdminController::class, 'changePriority']);
            Route::patch('incidents/{incident}/status', [IncidentAdminController::class, 'changeStatus']);
            Route::post('incidents/{incident}/assignments', [IncidentAdminController::class, 'assign']);
            Route::post('incidents/{incident}/actions', [IncidentAdminController::class, 'addAction']);
            Route::get('incidents/{incident}/documents', [IncidentDocumentController::class, 'index']);
            Route::post('incidents/{incident}/documents', [IncidentDocumentController::class, 'generate']);
            Route::get('documents/{document}/download', [IncidentDocumentController::class, 'download']);

            Route::get('checkpoints/{checkpoint}/qr-codes', [QrCodeController::class, 'index']);
            Route::post('checkpoints/{checkpoint}/qr-codes', [QrCodeController::class, 'issue']);
            Route::post('qr-codes/{qrCode}/revoke', [QrCodeController::class, 'revoke']);

            Route::get('audit-logs', [AuditLogController::class, 'index']);
        });
    });
});

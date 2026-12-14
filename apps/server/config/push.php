<?php

return [
    // "log" keeps local/test environments free of provider credentials.
    'driver' => env('PUSH_DRIVER', 'log'),

    'fcm' => [
        'project_id' => env('FCM_PROJECT_ID'),
        // Service-account JSON (git-ignored). Preferred in production.
        'service_account_path' => env('FCM_SERVICE_ACCOUNT_PATH'),
        // Short-lived OAuth token for quick manual tests only.
        'access_token' => env('FCM_ACCESS_TOKEN'),
    ],
];

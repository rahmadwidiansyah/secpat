<?php

return [
    // "log" keeps local/test environments free of provider credentials.
    'driver' => env('PUSH_DRIVER', 'log'),

    'fcm' => [
        'project_id' => env('FCM_PROJECT_ID'),
        // Short-lived OAuth token from the Firebase service account.
        'access_token' => env('FCM_ACCESS_TOKEN'),
    ],
];

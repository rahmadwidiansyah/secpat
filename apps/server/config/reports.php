<?php

return [
    'operations' => [
        // Comma-separated in env; empty means the scheduled command skips.
        'recipients' => array_values(array_filter(array_map(
            'trim',
            explode(',', (string) env('REPORTS_OPERATIONS_RECIPIENTS', '')),
        ))),
        'group_by' => env('REPORTS_OPERATIONS_GROUP_BY', 'day'),
    ],
];

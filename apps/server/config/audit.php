<?php

return [
    // Audit logs are kept for one year by default; override when the local
    // retention policy (e.g. UU PDP internal rule) differs.
    'retention_days' => (int) env('AUDIT_RETENTION_DAYS', 365),
];

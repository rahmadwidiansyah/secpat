<?php

return [
    // Maximum offline lease issued to a device. Kept configurable because the
    // final policy is still an open decision in the sync specification.
    'offline_lease_hours' => (int) env('PATROL_OFFLINE_LEASE_HOURS', 24),
];

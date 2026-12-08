<?php

namespace App\Enums;

enum AssignmentStatus: string
{
    case Assigned = 'assigned';
    case Accepted = 'accepted';
    case Cancelled = 'cancelled';
    case Completed = 'completed';
}

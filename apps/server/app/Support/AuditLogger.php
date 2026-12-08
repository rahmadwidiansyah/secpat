<?php

namespace App\Support;

use App\Models\AuditLog;
use App\Models\User;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;

class AuditLogger
{
    /**
     * Write an audit record. Audit failures must never break the request.
     *
     * @param  array<string, mixed>  $before
     * @param  array<string, mixed>  $after
     */
    public static function log(
        string $action,
        ?Model $subject = null,
        array $before = [],
        array $after = [],
        ?User $actor = null,
    ): ?AuditLog {
        try {
            $request = app()->runningInConsole() ? null : request();

            return AuditLog::create([
                'actor_user_id' => $actor?->id ?? request()?->user()?->id,
                'device_id' => $request?->attributes->get('device_id'),
                'action' => $action,
                'subject_type' => $subject ? class_basename($subject) : null,
                'subject_id' => $subject?->getKey(),
                'before_values' => $before === [] ? null : $before,
                'after_values' => $after === [] ? null : $after,
                'request_id' => $request?->header('X-Request-Id') ?? (string) Str::uuid(),
                'ip_address' => $request?->ip(),
                'user_agent' => $request?->userAgent(),
                'created_at' => now(),
            ]);
        } catch (\Throwable $e) {
            Log::warning('audit_log_write_failed', [
                'action' => $action,
                'error' => $e->getMessage(),
            ]);

            return null;
        }
    }
}

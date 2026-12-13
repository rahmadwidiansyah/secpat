<?php

namespace App\Exceptions;

use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use RuntimeException;

class ApiException extends RuntimeException
{
    public function __construct(
        public readonly string $errorCode,
        public readonly int $status = 422,
        ?string $message = null,
        public readonly ?array $details = null,
    ) {
        parent::__construct($message ?? $errorCode);
    }

    public function render(Request $request): JsonResponse
    {
        $body = [
            'message' => $this->getMessage(),
            'code' => $this->errorCode,
        ];

        if ($this->details !== null) {
            $body['data'] = $this->details;
        }

        return response()->json($body, $this->status);
    }
}

<?php

namespace App\Exceptions;

use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PatrolIncompleteException extends ApiException
{
    /**
     * @param  array<int, string>  $missingCheckpointIds
     */
    public function __construct(public readonly array $missingCheckpointIds)
    {
        parent::__construct('PATROL_INCOMPLETE', 422);
    }

    public function render(Request $request): JsonResponse
    {
        return response()->json([
            'message' => 'PATROL_INCOMPLETE',
            'code' => 'PATROL_INCOMPLETE',
            'missing_checkpoint_ids' => $this->missingCheckpointIds,
        ], 422);
    }
}

<?php

namespace App\Exceptions;

use RuntimeException;
use Throwable;

class UpdateNotAvailableException extends RuntimeException
{
    public function __construct(string $message = 'Belum ada rilis pembaruan yang tersedia.', ?Throwable $previous = null)
    {
        parent::__construct($message, 0, $previous);
    }
}

<?php

namespace App\Exceptions;

use RuntimeException;
use Throwable;

class UpdateSourceUnavailableException extends RuntimeException
{
    public function __construct(string $message = 'Sumber pembaruan sedang tidak tersedia.', ?Throwable $previous = null)
    {
        parent::__construct($message, 0, $previous);
    }
}

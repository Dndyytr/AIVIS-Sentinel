<?php

namespace App\Exceptions;

use RuntimeException;

final class MobileAuthenticationRejected extends RuntimeException
{
    public function __construct(
        public readonly int $httpStatus,
        public readonly string $errorCode,
        string $message,
    ) {
        parent::__construct($message);
    }
}

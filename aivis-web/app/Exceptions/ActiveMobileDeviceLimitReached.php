<?php

namespace App\Exceptions;

use RuntimeException;

final class ActiveMobileDeviceLimitReached extends RuntimeException
{
    public function __construct()
    {
        parent::__construct('The account has reached the maximum of three active mobile devices.');
    }
}
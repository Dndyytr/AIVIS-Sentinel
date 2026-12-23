<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class MobileAuthChallenge extends Model
{
    /** @var array<int, string> */
    protected $fillable = [
        'user_id',
        'challenge_hash',
        'device_id',
        'device_name',
        'failed_attempts',
        'expires_at',
        'consumed_at',
    ];

    /** @var array<string, string> */
    protected function casts(): array
    {
        return [
            'failed_attempts' => 'integer',
            'expires_at' => 'datetime',
            'consumed_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}

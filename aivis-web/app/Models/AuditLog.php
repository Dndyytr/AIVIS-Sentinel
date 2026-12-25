<?php

namespace App\Models;

use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Model;
use LogicException;

/**
 * Unified append-only audit log model (BR-114 application-layer guard).
 *
 * Runtime database privilege governance (revoking UPDATE/DELETE grants)
 * remains separate from this application-layer protection.
 *
 * @property int $id
 * @property int|null $actor_user_id
 * @property string $actor_type
 * @property string $action
 * @property string $entity_type
 * @property string $entity_id
 * @property int|null $client_id
 * @property string|null $request_id
 * @property CarbonImmutable $created_at
 * @property string|null $correlation_id
 * @property int|null $causation_event_id
 * @property array<string, mixed> $context_json
 * @property string|null $ip_address
 * @property string|null $user_agent
 * @property int|null $target_user_id
 */
final class AuditLog extends Model
{
    public $timestamps = false;

    protected $table = 'audit_logs';

    protected $dateFormat = 'Y-m-d H:i:s.u';

    /** @var list<string> */
    protected $fillable = [
        'actor_user_id',
        'actor_type',
        'action',
        'entity_type',
        'entity_id',
        'client_id',
        'request_id',
        'created_at',
        'correlation_id',
        'causation_event_id',
        'context_json',
        'ip_address',
        'user_agent',
        'target_user_id',
    ];

    /** @return array<string, string> */
    protected function casts(): array
    {
        return [
            'actor_user_id' => 'integer',
            'client_id' => 'integer',
            'causation_event_id' => 'integer',
            'target_user_id' => 'integer',
            'context_json' => 'array',
            'created_at' => 'immutable_datetime',
        ];
    }

    protected static function booted(): void
    {
        self::updating(function (): void {
            throw new LogicException('Audit log records are append-only and cannot be updated.');
        });

        self::deleting(function (): void {
            throw new LogicException('Audit log records are append-only and cannot be deleted.');
        });
    }

    /** @param array<string, mixed> $options */
    public function save(array $options = []): bool
    {
        if ($this->exists) {
            throw new LogicException('Audit log records are append-only and cannot be updated.');
        }

        return parent::save($options);
    }

    /**
     * @param  array<string, mixed>  $attributes
     * @param  array<string, mixed>  $options
     */
    public function update(array $attributes = [], array $options = []): bool
    {
        throw new LogicException('Audit log records are append-only and cannot be updated.');
    }

    public function delete(): ?bool
    {
        throw new LogicException('Audit log records are append-only and cannot be deleted.');
    }

    public function forceDelete(): ?bool
    {
        throw new LogicException('Audit log records are append-only and cannot be force-deleted.');
    }
}

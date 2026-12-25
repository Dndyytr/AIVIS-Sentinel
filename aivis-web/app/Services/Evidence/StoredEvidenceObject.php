<?php

namespace App\Services\Evidence;

use App\Enums\EvidenceDomain;
use App\Exceptions\EvidenceStorageException;
use Illuminate\Support\Str;

/**
 * Validated immutable metadata descriptor for a promoted canonical Evidence binary.
 * Intentionally uses a private constructor and validated factory (F-SEC-02), and omits
 * absolute filesystem paths and public/signed URLs (ADR-010 ES-003).
 */
final readonly class StoredEvidenceObject
{
    private const UUID_PATTERN = '/\A[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\z/';

    private const SHA256_PATTERN = '/\A[0-9a-f]{64}\z/';

    private function __construct(
        public EvidenceDomain $domain,
        public string $objectUuid,
        public string $storageKey,
        public string $sha256,
        public int $byteSize,
        public string $mimeType,
        public string $extension,
    ) {}

    /** @throws EvidenceStorageException */
    public static function create(
        EvidenceDomain $domain,
        string $objectUuid,
        string $storageKey,
        string $sha256,
        int $byteSize,
        string $mimeType,
        string $extension,
    ): self {
        $normalizedUuid = Str::lower(trim($objectUuid));
        if (! preg_match(self::UUID_PATTERN, $normalizedUuid)) {
            throw new EvidenceStorageException('EVIDENCE_UUID_INVALID', 'Evidence object UUID must be a valid UUID v4.');
        }

        $normalizedExt = Str::lower(trim($extension));
        if (! in_array($normalizedExt, $domain->allowedExtensions(), true)) {
            throw new EvidenceStorageException(
                'EVIDENCE_FORMAT_NOT_ALLOWED',
                "Extension '{$normalizedExt}' is not permitted for domain {$domain->value}.",
            );
        }

        $normalizedMime = Str::lower(trim($mimeType));
        if (! in_array($normalizedMime, $domain->allowedMimeTypes(), true)) {
            throw new EvidenceStorageException(
                'EVIDENCE_MIME_NOT_ALLOWED',
                "MIME type '{$normalizedMime}' is not permitted for domain {$domain->value}.",
            );
        }

        if ($domain->expectedMimeForExtension($normalizedExt) !== $normalizedMime) {
            throw new EvidenceStorageException(
                'EVIDENCE_MIME_MISMATCH',
                "Extension '{$normalizedExt}' does not match MIME '{$normalizedMime}' for domain {$domain->value}.",
            );
        }

        $expectedKey = "{$domain->namespace()}/{$normalizedUuid}.{$normalizedExt}";
        if ($storageKey !== $expectedKey) {
            throw new EvidenceStorageException(
                'EVIDENCE_PATH_INVALID',
                'Storage key does not match canonical domain/UUID/extension contract.',
            );
        }

        $normalizedSha = Str::lower(trim($sha256));
        if (! preg_match(self::SHA256_PATTERN, $normalizedSha)) {
            throw new EvidenceStorageException('EVIDENCE_CHECKSUM_INVALID', 'SHA-256 checksum must be 64 hex characters.');
        }

        if ($byteSize <= 0 || $byteSize > $domain->maxBytes()) {
            throw new EvidenceStorageException(
                'EVIDENCE_SIZE_INVALID',
                "Evidence byte size must be between 1 and {$domain->maxBytes()} bytes.",
            );
        }

        return new self(
            domain: $domain,
            objectUuid: $normalizedUuid,
            storageKey: $expectedKey,
            sha256: $normalizedSha,
            byteSize: $byteSize,
            mimeType: $normalizedMime,
            extension: $normalizedExt,
        );
    }
}

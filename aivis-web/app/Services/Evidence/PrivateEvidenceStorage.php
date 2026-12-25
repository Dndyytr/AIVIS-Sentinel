<?php

namespace App\Services\Evidence;

use App\Contracts\PdfSecurityGate;
use App\Enums\EvidenceDomain;
use App\Exceptions\EvidenceStorageException;
use finfo;
use Illuminate\Contracts\Filesystem\Filesystem;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Throwable;

/**
 * Low-level private immutable Evidence storage adapter (ADR-010 ES-002, ES-003, ES-009..ES-014).
 *
 * Security invariants:
 * - Atomic first-write-wins canonical promotion using a per-canonical-key advisory flock()
 *   (never unlinked, avoiding inode races) plus hard-link creation (fails on EEXIST without
 *   replacing an existing file; never falls back to overwriting rename()).
 *   Scope limit: single-host/same-filesystem writers using this adapter (not distributed).
 * - openStream() eliminates verify-then-read TOCTOU by reading the canonical object through
 *   a single locked handle into an isolated php://temp verified snapshot stream while computing
 *   exact SHA-256, byte size, MIME, and magic bytes.
 * - Enforces domain-specific allowlists and descriptor consistency on every read/write/header call.
 * - Provides no public/signed URLs, no canonical delete/cleanup (ES-020), and no AI calls (ADR-001).
 */
final class PrivateEvidenceStorage
{
    private const DISK = 'evidence_private';

    private const UUID_PATTERN = '/\A[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\z/';

    public function __construct(
        private readonly PdfSecurityGate $pdfSecurityGate,
    ) {}

    /** @throws EvidenceStorageException */
    public function storeImmutable(
        EvidenceDomain $domain,
        string $objectUuid,
        string $extension,
        string $bytes,
        string $expectedSha256,
    ): StoredEvidenceObject {
        $normalizedUuid = $this->normalizeUuid($objectUuid);
        $normalizedExt = Str::lower(trim($extension));
        $normalizedExpectedSha = Str::lower(trim($expectedSha256));

        if (! preg_match('/\A[0-9a-f]{64}\z/', $normalizedExpectedSha)) {
            throw new EvidenceStorageException('EVIDENCE_CHECKSUM_INVALID', 'Expected SHA-256 checksum must be 64 hex characters.');
        }

        if (! in_array($normalizedExt, $domain->allowedExtensions(), true)) {
            throw new EvidenceStorageException('EVIDENCE_FORMAT_NOT_ALLOWED', "Extension '{$normalizedExt}' is not permitted for domain {$domain->value}.");
        }

        $byteSize = strlen($bytes);
        if ($byteSize === 0) {
            throw new EvidenceStorageException('EVIDENCE_EMPTY_FILE', 'Evidence binary cannot be empty.');
        }

        if ($byteSize > $domain->maxBytes()) {
            throw new EvidenceStorageException('EVIDENCE_SIZE_EXCEEDED', "Evidence binary exceeds max allowed size ({$domain->maxBytes()} bytes).");
        }

        $mimeType = $this->detectMimeType($bytes);
        if (! in_array($mimeType, $domain->allowedMimeTypes(), true)) {
            throw new EvidenceStorageException('EVIDENCE_MIME_NOT_ALLOWED', "Detected MIME type '{$mimeType}' is not permitted for domain {$domain->value}.");
        }

        $this->assertExtensionMatchesMime($domain, $normalizedExt, $mimeType);
        $this->assertMagicBytes($normalizedExt, $bytes);

        if ($mimeType === 'application/pdf') {
            $this->pdfSecurityGate->assertSafe($domain, $bytes);
        }

        $actualSha = hash('sha256', $bytes);
        if (! hash_equals($normalizedExpectedSha, $actualSha)) {
            throw new EvidenceStorageException('EVIDENCE_CHECKSUM_MISMATCH', 'Computed SHA-256 does not match expected checksum.');
        }

        $canonicalKey = "{$domain->namespace()}/{$normalizedUuid}.{$normalizedExt}";
        $this->assertSafeStorageKey($domain, $canonicalKey);

        $disk = $this->disk();
        $canonicalPath = $disk->path($canonicalKey);
        $stagingKey = "{$domain->namespace()}/_staging/{$normalizedUuid}-".bin2hex(random_bytes(8)).'.tmp';
        $stagingPath = $disk->path($stagingKey);

        $lockHandle = $this->acquireCanonicalLock($disk, $canonicalKey);

        try {
            $this->ensureParentDirectory($canonicalPath);
            $this->ensureParentDirectory($stagingPath);

            if (file_exists($canonicalPath)) {
                throw new EvidenceStorageException('EVIDENCE_DUPLICATE_OBJECT', 'Canonical Evidence object already exists and cannot be overwritten.');
            }

            $this->writeStagingFile($stagingPath, $bytes, $actualSha);

            if (file_exists($canonicalPath)) {
                throw new EvidenceStorageException('EVIDENCE_DUPLICATE_OBJECT', 'Canonical Evidence object already exists and cannot be overwritten.');
            }

            $this->promoteNoReplace($stagingPath, $canonicalPath);
        } catch (Throwable $exception) {
            $this->cleanupStagingQuietly($stagingPath);

            throw $exception;
        } finally {
            flock($lockHandle, LOCK_UN);
            fclose($lockHandle);
        }

        return StoredEvidenceObject::create(
            domain: $domain,
            objectUuid: $normalizedUuid,
            storageKey: $canonicalKey,
            sha256: $actualSha,
            byteSize: $byteSize,
            mimeType: $mimeType,
            extension: $normalizedExt,
        );
    }

    public function exists(StoredEvidenceObject $object): bool
    {
        $this->assertValidDescriptor($object);

        return $this->disk()->exists($object->storageKey);
    }

    public function verifyIntegrity(StoredEvidenceObject $object): bool
    {
        $this->assertValidDescriptor($object);

        try {
            $snapshot = $this->openVerifiedSnapshot($object);
            fclose($snapshot);

            return true;
        } catch (EvidenceStorageException) {
            return false;
        }
    }

    /**
     * Opens a verified isolated snapshot stream for Authenticated Backend Streaming.
     * Bytes handed to the consumer are guaranteed identical to the verified bytes (zero TOCTOU).
     *
     * @return resource
     *
     * @throws EvidenceStorageException
     */
    public function openStream(StoredEvidenceObject $object)
    {
        $this->assertValidDescriptor($object);

        $snapshot = $this->openVerifiedSnapshot($object);

        if ($object->mimeType === 'application/pdf') {
            $pdfBytes = stream_get_contents($snapshot);
            if (! is_string($pdfBytes)) {
                fclose($snapshot);
                throw new EvidenceStorageException('EVIDENCE_STREAM_FAILED', 'Unable to read verified PDF snapshot.');
            }

            try {
                $this->pdfSecurityGate->assertSafe($object->domain, $pdfBytes);
            } catch (Throwable $exception) {
                fclose($snapshot);
                throw $exception;
            }

            rewind($snapshot);
        }

        return $snapshot;
    }

    /**
     * Protective streaming headers mandated by ADR-010 ES-003.
     *
     * @return array<string, string>
     */
    public function protectiveHeaders(StoredEvidenceObject $object): array
    {
        $this->assertValidDescriptor($object);

        return [
            'Cache-Control' => 'private, no-store',
            'X-Content-Type-Options' => 'nosniff',
            'Content-Disposition' => 'attachment; filename="'.$object->objectUuid.'.'.$object->extension.'"',
            'Content-Type' => $object->mimeType,
        ];
    }

    /** @throws EvidenceStorageException */
    public function assertValidDescriptor(StoredEvidenceObject $object): void
    {
        $this->assertSafeStorageKey($object->domain, $object->storageKey);

        // Re-validate every invariant at consumption time; never trust descriptor origin alone.
        StoredEvidenceObject::create(
            domain: $object->domain,
            objectUuid: $object->objectUuid,
            storageKey: $object->storageKey,
            sha256: $object->sha256,
            byteSize: $object->byteSize,
            mimeType: $object->mimeType,
            extension: $object->extension,
        );
    }

    /** @throws EvidenceStorageException */
    public function assertSafeStorageKey(EvidenceDomain $domain, string $storageKey): void
    {
        if (
            $storageKey === ''
            || str_contains($storageKey, "\0")
            || str_contains($storageKey, '..')
            || str_contains($storageKey, '\\')
            || str_starts_with($storageKey, '/')
        ) {
            throw new EvidenceStorageException('EVIDENCE_PATH_INVALID', 'Invalid Evidence storage key.');
        }

        $extGroup = implode('|', array_map(
            static fn (string $ext): string => preg_quote($ext, '/'),
            $domain->allowedExtensions(),
        ));
        $prefix = preg_quote($domain->namespace().'/', '/');
        $pattern = '/\A'.$prefix.'[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\.('.$extGroup.')\z/';

        if (! preg_match($pattern, $storageKey)) {
            throw new EvidenceStorageException('EVIDENCE_PATH_INVALID', 'Storage key does not match domain namespace and allowed format contract.');
        }
    }

    /** @return resource */
    private function openVerifiedSnapshot(StoredEvidenceObject $object)
    {
        $canonicalPath = $this->disk()->path($object->storageKey);

        if (! is_file($canonicalPath)) {
            throw new EvidenceStorageException('EVIDENCE_NOT_FOUND', 'Canonical Evidence object was not found.');
        }

        $handle = @fopen($canonicalPath, 'rb');
        if ($handle === false) {
            throw new EvidenceStorageException('EVIDENCE_NOT_FOUND', 'Unable to open canonical Evidence object.');
        }

        $snapshot = fopen('php://temp', 'w+b');
        if ($snapshot === false) {
            fclose($handle);
            throw new EvidenceStorageException('EVIDENCE_STREAM_FAILED', 'Unable to allocate verified snapshot stream.');
        }

        $locked = false;

        try {
            $locked = flock($handle, LOCK_SH);
            if (! $locked) {
                throw new EvidenceStorageException('EVIDENCE_LOCK_FAILED', 'Unable to acquire shared read lock on Evidence object.');
            }

            $hashCtx = hash_init('sha256');
            $totalBytes = 0;
            $headBytes = '';

            while (! feof($handle)) {
                $chunk = fread($handle, 65536);
                if ($chunk === false) {
                    throw new EvidenceStorageException('EVIDENCE_STREAM_FAILED', 'Failed reading canonical Evidence bytes.');
                }

                if ($chunk === '') {
                    continue;
                }

                $totalBytes += strlen($chunk);
                if ($totalBytes > $object->domain->maxBytes()) {
                    throw new EvidenceStorageException('EVIDENCE_INTEGRITY_MISMATCH', 'Canonical Evidence exceeds domain byte limit.');
                }

                if (strlen($headBytes) < 16) {
                    $headBytes .= substr($chunk, 0, 16 - strlen($headBytes));
                }

                hash_update($hashCtx, $chunk);
                $written = fwrite($snapshot, $chunk);
                if ($written !== strlen($chunk)) {
                    throw new EvidenceStorageException('EVIDENCE_STREAM_FAILED', 'Failed writing verified snapshot stream.');
                }
            }

            if ($totalBytes !== $object->byteSize) {
                throw new EvidenceStorageException('EVIDENCE_INTEGRITY_MISMATCH', 'Canonical Evidence byte size does not match metadata.');
            }

            $computedSha = hash_final($hashCtx);
            if (! hash_equals(Str::lower($object->sha256), $computedSha)) {
                throw new EvidenceStorageException('EVIDENCE_INTEGRITY_MISMATCH', 'Canonical Evidence SHA-256 does not match metadata.');
            }

            $this->assertMagicBytes($object->extension, $headBytes);

            rewind($snapshot);
            $detectedMime = $this->detectMimeFromStream($snapshot);
            if ($detectedMime !== $object->mimeType) {
                throw new EvidenceStorageException('EVIDENCE_INTEGRITY_MISMATCH', 'Canonical Evidence MIME type does not match metadata.');
            }

            rewind($snapshot);
        } catch (Throwable $exception) {
            fclose($snapshot);
            if ($locked) {
                flock($handle, LOCK_UN);
            }
            fclose($handle);

            throw $exception;
        }

        flock($handle, LOCK_UN);
        fclose($handle);

        return $snapshot;
    }

    /** @return resource */
    private function acquireCanonicalLock(Filesystem $disk, string $canonicalKey)
    {
        $lockPath = $disk->path('_locks/'.hash('sha256', $canonicalKey).'.lock');
        $this->ensureParentDirectory($lockPath);

        $handle = @fopen($lockPath, 'c+b');
        if ($handle === false) {
            throw new EvidenceStorageException('EVIDENCE_LOCK_FAILED', 'Unable to open canonical Evidence lock file.');
        }

        if (! flock($handle, LOCK_EX)) {
            fclose($handle);
            throw new EvidenceStorageException('EVIDENCE_LOCK_FAILED', 'Unable to acquire exclusive lock for canonical Evidence key.');
        }

        return $handle;
    }

    private function writeStagingFile(string $stagingPath, string $bytes, string $expectedSha): void
    {
        $handle = @fopen($stagingPath, 'xb');
        if ($handle === false) {
            throw new EvidenceStorageException('EVIDENCE_STAGING_FAILED', 'Unable to create staging file.');
        }

        try {
            $written = fwrite($handle, $bytes);
            if ($written !== strlen($bytes) || ! fflush($handle)) {
                throw new EvidenceStorageException('EVIDENCE_STAGING_FAILED', 'Failed writing complete bytes to staging file.');
            }
        } finally {
            fclose($handle);
        }

        $actualStagingSha = @hash_file('sha256', $stagingPath);
        if (! is_string($actualStagingSha) || ! hash_equals($expectedSha, $actualStagingSha)) {
            throw new EvidenceStorageException('EVIDENCE_STAGING_CORRUPT', 'Staged Evidence bytes failed post-write integrity verification.');
        }
    }

    private function promoteNoReplace(string $stagingPath, string $canonicalPath): void
    {
        // Hard-link creation is atomic create-if-absent (fails with EEXIST, never replaces destination).
        $linked = @link($stagingPath, $canonicalPath);

        if (! $linked) {
            if (file_exists($canonicalPath)) {
                throw new EvidenceStorageException('EVIDENCE_DUPLICATE_OBJECT', 'Canonical Evidence object already exists and cannot be overwritten.');
            }

            throw new EvidenceStorageException('EVIDENCE_PROMOTION_FAILED', 'Atomic no-replace promotion failed.');
        }

        // Unlink staging link after canonical link is established; canonical inode stays intact.
        @unlink($stagingPath);
    }

    private function ensureParentDirectory(string $absolutePath): void
    {
        $dir = dirname($absolutePath);
        if (! is_dir($dir) && ! @mkdir($dir, 0700, true) && ! is_dir($dir)) {
            throw new EvidenceStorageException('EVIDENCE_DIRECTORY_FAILED', 'Unable to create private Evidence directory.');
        }
    }

    private function cleanupStagingQuietly(string $stagingPath): void
    {
        try {
            if (is_file($stagingPath)) {
                @unlink($stagingPath);
            }
        } catch (Throwable) {
            // Preserve the original failure exception instead of masking it with cleanup errors.
        }
    }

    private function normalizeUuid(string $uuid): string
    {
        $normalized = Str::lower(trim($uuid));
        if (! preg_match(self::UUID_PATTERN, $normalized)) {
            throw new EvidenceStorageException('EVIDENCE_UUID_INVALID', 'Evidence object UUID must be a valid UUID v4.');
        }

        return $normalized;
    }

    private function detectMimeType(string $bytes): string
    {
        $finfo = new finfo(FILEINFO_MIME_TYPE);
        $detected = $finfo->buffer($bytes);

        return is_string($detected) ? Str::lower($detected) : '';
    }

    /** @param resource $stream */
    private function detectMimeFromStream($stream): string
    {
        $sample = stream_get_contents($stream, 65536);
        if (! is_string($sample)) {
            return '';
        }

        return $this->detectMimeType($sample);
    }

    private function assertExtensionMatchesMime(EvidenceDomain $domain, string $extension, string $mimeType): void
    {
        if ($domain->expectedMimeForExtension($extension) !== $mimeType) {
            throw new EvidenceStorageException('EVIDENCE_MIME_MISMATCH', "File extension '{$extension}' does not match detected MIME '{$mimeType}' for domain {$domain->value}.");
        }
    }

    private function assertMagicBytes(string $extension, string $bytes): void
    {
        $valid = match ($extension) {
            'jpg', 'jpeg' => str_starts_with($bytes, "\xFF\xD8\xFF"),
            'png' => str_starts_with($bytes, "\x89PNG\r\n\x1a\n"),
            'pdf' => str_starts_with($bytes, '%PDF-'),
            default => false,
        };

        if (! $valid) {
            throw new EvidenceStorageException('EVIDENCE_SIGNATURE_INVALID', "File signature does not match extension '{$extension}'.");
        }
    }

    private function disk(): Filesystem
    {
        return Storage::disk(self::DISK);
    }
}

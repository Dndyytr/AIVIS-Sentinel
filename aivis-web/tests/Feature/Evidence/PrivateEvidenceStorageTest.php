<?php

namespace Tests\Feature\Evidence;

use App\Enums\EvidenceDomain;
use App\Exceptions\EvidenceStorageException;
use App\Services\Evidence\PrivateEvidenceStorage;
use App\Services\Evidence\StoredEvidenceObject;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use ReflectionClass;
use Tests\TestCase;

class PrivateEvidenceStorageTest extends TestCase
{
    private const TINY_PNG_BASE64 = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';

    private const TINY_JPEG_BASE64 = '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAgGBgcGBQgHBwcJCQgKDBQNDAsLDBkSEw8UHRofHh0aHBwgJC4nICIsIxwcKDcpLDAxNDQ0Hyc5PTgyPC4zNDL/wAALCAABAAEBAREA/8QAFAABAAAAAAAAAAAAAAAAAAAACf/EABQQAQAAAAAAAAAAAAAAAAAAAAD/2gAIAQEAAD8AVN//2Q==';

    private string $tempRoot;

    protected function setUp(): void
    {
        parent::setUp();

        $this->tempRoot = sys_get_temp_dir().DIRECTORY_SEPARATOR.'aivis-evidence-qa-'.bin2hex(random_bytes(8));
        mkdir($this->tempRoot, 0700, true);

        config(['filesystems.disks.evidence_private.root' => $this->tempRoot]);
        Storage::forgetDisk('evidence_private');
    }

    protected function tearDown(): void
    {
        $this->removeDirectory($this->tempRoot);
        Storage::forgetDisk('evidence_private');

        parent::tearDown();
    }

    private function removeDirectory(string $dir): void
    {
        if (! is_dir($dir)) {
            return;
        }

        $items = scandir($dir);
        if ($items === false) {
            return;
        }

        foreach ($items as $item) {
            if ($item === '.' || $item === '..') {
                continue;
            }

            $path = $dir.DIRECTORY_SEPARATOR.$item;
            if (is_dir($path)) {
                $this->removeDirectory($path);
            } else {
                @unlink($path);
            }
        }

        @rmdir($dir);
    }

    private function forgeDescriptor(
        EvidenceDomain $domain,
        string $objectUuid,
        string $storageKey,
        string $sha256,
        int $byteSize,
        string $mimeType,
        string $extension,
    ): StoredEvidenceObject {
        $ref = new ReflectionClass(StoredEvidenceObject::class);
        /** @var StoredEvidenceObject $instance */
        $instance = $ref->newInstanceWithoutConstructor();
        $values = [
            'domain' => $domain,
            'objectUuid' => $objectUuid,
            'storageKey' => $storageKey,
            'sha256' => $sha256,
            'byteSize' => $byteSize,
            'mimeType' => $mimeType,
            'extension' => $extension,
        ];

        foreach ($values as $prop => $val) {
            $property = $ref->getProperty($prop);
            $property->setValue($instance, $val);
        }

        return $instance;
    }

    public function test_evidence_private_disk_is_isolated_non_serving_and_throws_on_error(): void
    {
        $disk = config('filesystems.disks.evidence_private');

        $this->assertIsArray($disk);
        $this->assertSame('local', $disk['driver']);
        $this->assertFalse($disk['serve']);
        $this->assertTrue($disk['throw']);
        $this->assertSame('private', $disk['visibility']);
        $this->assertStringNotContainsString(public_path(), (string) $disk['root']);
        $this->assertStringNotContainsString(storage_path('app/public'), (string) $disk['root']);
    }

    public function test_valid_png_and_jpeg_are_stored_immutably_in_separate_domain_namespaces(): void
    {
        /** @var PrivateEvidenceStorage $storage */
        $storage = $this->app->make(PrivateEvidenceStorage::class);

        $png = (string) base64_decode(self::TINY_PNG_BASE64, true);
        $jpeg = (string) base64_decode(self::TINY_JPEG_BASE64, true);
        $uuidA = (string) Str::uuid();
        $uuidB = (string) Str::uuid();

        $storedPng = $storage->storeImmutable(EvidenceDomain::InspectionOriginal, $uuidA, 'png', $png, hash('sha256', $png));
        $storedJpeg = $storage->storeImmutable(EvidenceDomain::PaymentProof, $uuidB, 'jpg', $jpeg, hash('sha256', $jpeg));

        $this->assertSame("inspection-original/{$uuidA}.png", $storedPng->storageKey);
        $this->assertSame("payment-proof/{$uuidB}.jpg", $storedJpeg->storageKey);
        $this->assertTrue($storage->exists($storedPng));
        $this->assertTrue($storage->verifyIntegrity($storedPng));
        $this->assertTrue($storage->verifyIntegrity($storedJpeg));

        $stream = $storage->openStream($storedPng);
        $this->assertSame($png, stream_get_contents($stream));
        fclose($stream);

        $headers = $storage->protectiveHeaders($storedPng);
        $this->assertSame('private, no-store', $headers['Cache-Control']);
        $this->assertSame('nosniff', $headers['X-Content-Type-Options']);
        $this->assertSame("attachment; filename=\"{$uuidA}.png\"", $headers['Content-Disposition']);
        $this->assertSame('image/png', $headers['Content-Type']);
    }

    public function test_two_concurrent_writer_processes_produce_exact_one_winner_and_never_overwrite(): void
    {
        $pngA = (string) base64_decode(self::TINY_PNG_BASE64, true);
        $pngB = $pngA."\x00\x01\x02";
        $uuid = (string) Str::uuid();
        $barrier = $this->tempRoot.DIRECTORY_SEPARATOR.'go.flag';
        $readyA = $this->tempRoot.DIRECTORY_SEPARATOR.'ready_a.flag';
        $readyB = $this->tempRoot.DIRECTORY_SEPARATOR.'ready_b.flag';
        $workerScript = $this->tempRoot.DIRECTORY_SEPARATOR.'writer_worker.php';
        $appRoot = str_replace('\\', '/', base_path());
        $rootEsc = str_replace('\\', '/', $this->tempRoot);

        file_put_contents($workerScript, <<<PHP
<?php
require '{$appRoot}/vendor/autoload.php';
\$app = require '{$appRoot}/bootstrap/app.php';
\$app->make(Illuminate\\Contracts\\Console\\Kernel::class)->bootstrap();
config(['filesystems.disks.evidence_private.root' => '{$rootEsc}']);
Illuminate\\Support\\Facades\\Storage::forgetDisk('evidence_private');
\$bytes = base64_decode(\$argv[1], true);
\$uuid = \$argv[2];
\$ready = \$argv[3];
\$barrier = \$argv[4];
file_put_contents(\$ready, (string) getmypid());
\$deadline = microtime(true) + 10.0;
while (! file_exists(\$barrier) && microtime(true) < \$deadline) {
    usleep(1000);
}
try {
    \$app->make(App\\Services\\Evidence\\PrivateEvidenceStorage::class)->storeImmutable(
        App\\Enums\\EvidenceDomain::InspectionOriginal,
        \$uuid,
        'png',
        \$bytes,
        hash('sha256', \$bytes),
    );
    echo json_encode(['status' => 'WINNER', 'pid' => getmypid(), 'sha256' => hash('sha256', \$bytes)]);
} catch (App\\Exceptions\\EvidenceStorageException \$e) {
    echo json_encode(['status' => 'REJECTED', 'pid' => getmypid(), 'code' => \$e->errorCode]);
}
PHP);

        $descriptors = [0 => ['pipe', 'r'], 1 => ['pipe', 'w'], 2 => ['pipe', 'w']];
        $procA = proc_open([PHP_BINARY, $workerScript, base64_encode($pngA), $uuid, $readyA, $barrier], $descriptors, $pipesA);
        $procB = proc_open([PHP_BINARY, $workerScript, base64_encode($pngB), $uuid, $readyB, $barrier], $descriptors, $pipesB);

        $this->assertIsResource($procA);
        $this->assertIsResource($procB);

        $deadline = microtime(true) + 10.0;
        while ((! file_exists($readyA) || ! file_exists($readyB)) && microtime(true) < $deadline) {
            usleep(5000);
        }

        // Release both separate OS processes simultaneously.
        file_put_contents($barrier, 'GO');

        $outA = (string) stream_get_contents($pipesA[1]);
        $outB = (string) stream_get_contents($pipesB[1]);
        fclose($pipesA[0]);
        fclose($pipesA[1]);
        fclose($pipesA[2]);
        fclose($pipesB[0]);
        fclose($pipesB[1]);
        fclose($pipesB[2]);
        proc_close($procA);
        proc_close($procB);

        $resA = json_decode(trim($outA), true);
        $resB = json_decode(trim($outB), true);
        $this->assertIsArray($resA);
        $this->assertIsArray($resB);
        $this->assertNotSame($resA['pid'], $resB['pid']);

        $statuses = [$resA['status'], $resB['status']];
        sort($statuses);
        $this->assertSame(['REJECTED', 'WINNER'], $statuses);

        $winner = $resA['status'] === 'WINNER' ? $resA : $resB;
        $loser = $resA['status'] === 'REJECTED' ? $resA : $resB;
        $this->assertSame('EVIDENCE_DUPLICATE_OBJECT', $loser['code']);

        $canonicalFile = $this->tempRoot.DIRECTORY_SEPARATOR.'inspection-original'.DIRECTORY_SEPARATOR."{$uuid}.png";
        $this->assertFileExists($canonicalFile);
        $this->assertSame($winner['sha256'], hash_file('sha256', $canonicalFile));

        $stagingDir = $this->tempRoot.DIRECTORY_SEPARATOR.'inspection-original'.DIRECTORY_SEPARATOR.'_staging';
        $stagingLeft = is_dir($stagingDir) ? array_values(array_diff(scandir($stagingDir) ?: [], ['.', '..'])) : [];
        $this->assertSame([], $stagingLeft);
    }

    public function test_open_stream_returns_verified_snapshot_immune_to_post_verify_mutation(): void
    {
        /** @var PrivateEvidenceStorage $storage */
        $storage = $this->app->make(PrivateEvidenceStorage::class);
        $png = (string) base64_decode(self::TINY_PNG_BASE64, true);
        $stored = $storage->storeImmutable(EvidenceDomain::InspectionOriginal, (string) Str::uuid(), 'png', $png, hash('sha256', $png));

        $stream = $storage->openStream($stored);

        // Mutate the underlying file on disk AFTER openStream() returned.
        $absPath = Storage::disk('evidence_private')->path($stored->storageKey);
        file_put_contents($absPath, 'corrupted-after-open-stream');

        $consumerBytes = stream_get_contents($stream);
        fclose($stream);

        $this->assertSame($png, $consumerBytes);
        $this->assertFalse($storage->verifyIntegrity($stored));
    }

    public function test_same_size_tampered_canonical_object_fails_integrity_and_stream(): void
    {
        /** @var PrivateEvidenceStorage $storage */
        $storage = $this->app->make(PrivateEvidenceStorage::class);
        $png = (string) base64_decode(self::TINY_PNG_BASE64, true);
        $stored = $storage->storeImmutable(EvidenceDomain::CompletionEvidence, (string) Str::uuid(), 'png', $png, hash('sha256', $png));

        // Flip the final byte while preserving exact byte length.
        $tampered = substr($png, 0, -1).chr(ord($png[strlen($png) - 1]) ^ 0xFF);
        $this->assertSame(strlen($png), strlen($tampered));
        Storage::disk('evidence_private')->put($stored->storageKey, $tampered);

        $this->assertFalse($storage->verifyIntegrity($stored));

        try {
            $storage->openStream($stored);
            $this->fail('Tampered object must fail openStream().');
        } catch (EvidenceStorageException $e) {
            $this->assertSame('EVIDENCE_INTEGRITY_MISMATCH', $e->errorCode);
        }
    }

    public function test_duplicate_object_uuid_fails_without_overwriting_and_cleans_staging(): void
    {
        /** @var PrivateEvidenceStorage $storage */
        $storage = $this->app->make(PrivateEvidenceStorage::class);
        $png = (string) base64_decode(self::TINY_PNG_BASE64, true);
        $uuid = (string) Str::uuid();

        $first = $storage->storeImmutable(EvidenceDomain::InspectionOriginal, $uuid, 'png', $png, hash('sha256', $png));
        $modifiedPng = $png."\x00";

        try {
            $storage->storeImmutable(EvidenceDomain::InspectionOriginal, $uuid, 'png', $modifiedPng, hash('sha256', $modifiedPng));
            $this->fail('Expected duplicate object rejection.');
        } catch (EvidenceStorageException $e) {
            $this->assertSame('EVIDENCE_DUPLICATE_OBJECT', $e->errorCode);
        }

        $this->assertTrue($storage->verifyIntegrity($first));
        $this->assertSame($png, Storage::disk('evidence_private')->get($first->storageKey));
        $this->assertSame([], Storage::disk('evidence_private')->allFiles('inspection-original/_staging'));
    }

    public function test_forged_descriptors_and_domain_format_violations_are_rejected(): void
    {
        /** @var PrivateEvidenceStorage $storage */
        $storage = $this->app->make(PrivateEvidenceStorage::class);
        $uuid = (string) Str::uuid();
        $pdf = "%PDF-1.4\n1 0 obj\n<< /Type /Catalog >>\nendobj\ntrailer\n<< /Root 1 0 R >>\n%%EOF\n";

        // 1. Safe-key rejects PDF for InspectionOriginal (F-SEC-02).
        try {
            $storage->assertSafeStorageKey(EvidenceDomain::InspectionOriginal, "inspection-original/{$uuid}.pdf");
            $this->fail('InspectionOriginal must reject .pdf key.');
        } catch (EvidenceStorageException $e) {
            $this->assertSame('EVIDENCE_PATH_INVALID', $e->errorCode);
        }

        // 2. Factory rejects forged InspectionOriginal PDF descriptor.
        try {
            StoredEvidenceObject::create(
                EvidenceDomain::InspectionOriginal,
                $uuid,
                "inspection-original/{$uuid}.pdf",
                hash('sha256', $pdf),
                strlen($pdf),
                'application/pdf',
                'pdf',
            );
            $this->fail('Factory must reject InspectionOriginal PDF.');
        } catch (EvidenceStorageException $e) {
            $this->assertSame('EVIDENCE_FORMAT_NOT_ALLOWED', $e->errorCode);
        }

        // 3. Factory rejects domain/namespace mismatch and MIME/extension mismatch.
        try {
            StoredEvidenceObject::create(
                EvidenceDomain::InspectionOriginal,
                $uuid,
                "payment-proof/{$uuid}.png",
                str_repeat('a', 64),
                10,
                'image/png',
                'png',
            );
            $this->fail('Factory must reject namespace mismatch.');
        } catch (EvidenceStorageException $e) {
            $this->assertSame('EVIDENCE_PATH_INVALID', $e->errorCode);
        }

        try {
            StoredEvidenceObject::create(
                EvidenceDomain::PaymentProof,
                $uuid,
                "payment-proof/{$uuid}.png",
                str_repeat('a', 64),
                10,
                'image/jpeg',
                'png',
            );
            $this->fail('Factory must reject MIME/extension mismatch.');
        } catch (EvidenceStorageException $e) {
            $this->assertSame('EVIDENCE_MIME_MISMATCH', $e->errorCode);
        }

        // 4. Forged InspectionOriginal PDF descriptor (bypassing private constructor via reflection) is rejected at consumption.
        $forgedInspectionPdf = $this->forgeDescriptor(
            EvidenceDomain::InspectionOriginal,
            $uuid,
            "inspection-original/{$uuid}.pdf",
            hash('sha256', $pdf),
            strlen($pdf),
            'application/pdf',
            'pdf',
        );
        $absPath = Storage::disk('evidence_private')->path($forgedInspectionPdf->storageKey);
        @mkdir(dirname($absPath), 0700, true);
        file_put_contents($absPath, $pdf);

        foreach (['openStream', 'verifyIntegrity', 'exists', 'protectiveHeaders'] as $method) {
            try {
                $storage->{$method}($forgedInspectionPdf);
                $this->fail("Expected {$method}() to reject forged InspectionOriginal PDF descriptor.");
            } catch (EvidenceStorageException $e) {
                $this->assertSame('EVIDENCE_PATH_INVALID', $e->errorCode);
            }
        }
    }

    public function test_pdf_security_gate_fails_closed_for_payment_proof_and_completion_evidence(): void
    {
        /** @var PrivateEvidenceStorage $storage */
        $storage = $this->app->make(PrivateEvidenceStorage::class);
        $pdf = "%PDF-1.4\n1 0 obj\n<< /Type /Catalog >>\nendobj\ntrailer\n<< /Root 1 0 R >>\n%%EOF\n";

        foreach ([EvidenceDomain::PaymentProof, EvidenceDomain::CompletionEvidence] as $domain) {
            try {
                $storage->storeImmutable($domain, (string) Str::uuid(), 'pdf', $pdf, hash('sha256', $pdf));
                $this->fail("PDF gate must fail closed for {$domain->value}.");
            } catch (EvidenceStorageException $e) {
                $this->assertSame('PDF_SECURITY_GATE_UNAVAILABLE', $e->errorCode);
            }

            // Even if a PDF file already exists on disk, openStream() fails closed through PdfSecurityGate.
            $uuid = (string) Str::uuid();
            $descriptor = StoredEvidenceObject::create(
                $domain,
                $uuid,
                "{$domain->namespace()}/{$uuid}.pdf",
                hash('sha256', $pdf),
                strlen($pdf),
                'application/pdf',
                'pdf',
            );
            $absPath = Storage::disk('evidence_private')->path($descriptor->storageKey);
            @mkdir(dirname($absPath), 0700, true);
            file_put_contents($absPath, $pdf);

            try {
                $storage->openStream($descriptor);
                $this->fail("openStream() PDF gate must fail closed for {$domain->value}.");
            } catch (EvidenceStorageException $e) {
                $this->assertSame('PDF_SECURITY_GATE_UNAVAILABLE', $e->errorCode);
            }
        }
    }

    public function test_checksum_mismatch_leaves_no_canonical_or_staging_file(): void
    {
        /** @var PrivateEvidenceStorage $storage */
        $storage = $this->app->make(PrivateEvidenceStorage::class);
        $png = (string) base64_decode(self::TINY_PNG_BASE64, true);

        try {
            $storage->storeImmutable(EvidenceDomain::InspectionOriginal, (string) Str::uuid(), 'png', $png, str_repeat('a', 64));
            $this->fail('Expected checksum mismatch.');
        } catch (EvidenceStorageException $e) {
            $this->assertSame('EVIDENCE_CHECKSUM_MISMATCH', $e->errorCode);
        }

        $this->assertSame([], Storage::disk('evidence_private')->allFiles());
    }

    public function test_inspection_rejects_webp_spoofed_magic_bytes_path_traversal_and_oversize(): void
    {
        /** @var PrivateEvidenceStorage $storage */
        $storage = $this->app->make(PrivateEvidenceStorage::class);
        $uuid = (string) Str::uuid();

        try {
            $storage->storeImmutable(EvidenceDomain::InspectionOriginal, $uuid, 'webp', 'RIFFxxxxWEBP', hash('sha256', 'RIFFxxxxWEBP'));
            $this->fail('Inspection must reject WebP.');
        } catch (EvidenceStorageException $e) {
            $this->assertSame('EVIDENCE_FORMAT_NOT_ALLOWED', $e->errorCode);
        }

        $spoofed = 'not-really-a-png-file';
        try {
            $storage->storeImmutable(EvidenceDomain::InspectionOriginal, $uuid, 'png', $spoofed, hash('sha256', $spoofed));
            $this->fail('Spoofed PNG must be rejected.');
        } catch (EvidenceStorageException $e) {
            $this->assertContains($e->errorCode, ['EVIDENCE_MIME_NOT_ALLOWED', 'EVIDENCE_MIME_MISMATCH', 'EVIDENCE_SIGNATURE_INVALID']);
        }

        foreach ([
            "inspection-original/../payment-proof/{$uuid}.png",
            "payment-proof/{$uuid}.png",
            "/inspection-original/{$uuid}.png",
            "inspection-original\\{$uuid}.png",
            "inspection-original/{$uuid}.png\0.jpg",
        ] as $badKey) {
            try {
                $storage->assertSafeStorageKey(EvidenceDomain::InspectionOriginal, $badKey);
                $this->fail("Expected invalid key rejection for {$badKey}");
            } catch (EvidenceStorageException $e) {
                $this->assertSame('EVIDENCE_PATH_INVALID', $e->errorCode);
            }
        }

        $oversize = str_repeat('0', EvidenceDomain::PaymentProof->maxBytes() + 1);
        try {
            $storage->storeImmutable(EvidenceDomain::PaymentProof, $uuid, 'jpg', $oversize, hash('sha256', $oversize));
            $this->fail('Oversize Payment Proof must be rejected.');
        } catch (EvidenceStorageException $e) {
            $this->assertSame('EVIDENCE_SIZE_EXCEEDED', $e->errorCode);
        }
    }
}

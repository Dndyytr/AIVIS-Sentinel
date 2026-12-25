<?php

namespace App\Services\Evidence;

use App\Contracts\PdfSecurityGate;
use App\Enums\EvidenceDomain;
use App\Exceptions\EvidenceStorageException;

/**
 * Default fail-closed PDF gate while ES-OPEN-03 (PDF parser) and ES-OPEN-04
 * (local antivirus scanner) remain open and uninstalled (ADR-010 ES-013).
 */
final class FailClosedPdfSecurityGate implements PdfSecurityGate
{
    public function assertSafe(EvidenceDomain $domain, string $bytes): void
    {
        if (! $domain->allowsPdf()) {
            throw new EvidenceStorageException(
                'EVIDENCE_FORMAT_NOT_ALLOWED',
                'PDF is not allowed for Inspection Original Evidence.',
            );
        }

        throw new EvidenceStorageException(
            'PDF_SECURITY_GATE_UNAVAILABLE',
            'PDF parser and local antivirus gate are not yet configured (ES-OPEN-03 / ES-OPEN-04).',
        );
    }
}

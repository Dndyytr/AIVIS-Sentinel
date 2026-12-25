<?php

namespace App\Contracts;

use App\Enums\EvidenceDomain;
use App\Exceptions\EvidenceStorageException;

/**
 * PDF security gate contract (ADR-010 ES-013) for Payment Proof and Completion Evidence only.
 * Must parse cleanly, reject encrypted/JS/launch-action/embedded-file PDFs, and scan locally
 * via antivirus — failing closed whenever the gate is unavailable or rejects a file.
 */
interface PdfSecurityGate
{
    /** @throws EvidenceStorageException */
    public function assertSafe(EvidenceDomain $domain, string $bytes): void;
}

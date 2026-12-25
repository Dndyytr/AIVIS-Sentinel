<?php

namespace App\Enums;

/**
 * Three strictly independent Evidence domains (ADR-010 ES-004, ES-009, ES-010, ES-011).
 *
 * Byte limits currently use conservative decimal MB values (1 MB = 1,000,000 bytes)
 * while ES-OPEN-02 (decimal MB vs binary MiB) remains open.
 */
enum EvidenceDomain: string
{
    case InspectionOriginal = 'inspection_original';
    case PaymentProof = 'payment_proof';
    case CompletionEvidence = 'completion_evidence';

    public function namespace(): string
    {
        return match ($this) {
            self::InspectionOriginal => 'inspection-original',
            self::PaymentProof => 'payment-proof',
            self::CompletionEvidence => 'completion-evidence',
        };
    }

    /** @return list<string> */
    public function allowedExtensions(): array
    {
        return match ($this) {
            self::InspectionOriginal => ['jpg', 'jpeg', 'png'],
            self::PaymentProof, self::CompletionEvidence => ['jpg', 'jpeg', 'png', 'pdf'],
        };
    }

    /** @return list<string> */
    public function allowedMimeTypes(): array
    {
        return match ($this) {
            self::InspectionOriginal => ['image/jpeg', 'image/png'],
            self::PaymentProof, self::CompletionEvidence => ['image/jpeg', 'image/png', 'application/pdf'],
        };
    }

    public function expectedMimeForExtension(string $extension): ?string
    {
        return match (strtolower(trim($extension))) {
            'jpg', 'jpeg' => 'image/jpeg',
            'png' => 'image/png',
            'pdf' => $this->allowsPdf() ? 'application/pdf' : null,
            default => null,
        };
    }

    public function maxBytes(): int
    {
        return match ($this) {
            self::InspectionOriginal, self::CompletionEvidence => 25_000_000,
            self::PaymentProof => 10_000_000,
        };
    }

    public function allowsPdf(): bool
    {
        return $this !== self::InspectionOriginal;
    }
}

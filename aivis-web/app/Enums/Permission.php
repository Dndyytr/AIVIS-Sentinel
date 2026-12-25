<?php

namespace App\Enums;

/**
 * Explicitly ratified workflow permissions only (Stage A3 Group B, ADR-006, ADR-010 ES-039).
 * Non-workflow CRUD permissions remain open under OQ-07 / ES-OPEN-10 and must NOT be added here
 * without explicit governance ratification.
 */
enum Permission: string
{
    case CommercialReadinessVerify = 'commercial_readiness.verify';
    case ReportPrepare = 'report.prepare';
    case ReportReview = 'report.review';
    case ReportApprove = 'report.approve';
    case ReportIssue = 'report.issue';
    case ConflictReviewTechnical = 'conflict.review_technical';
    case ConflictRetainQuarantine = 'conflict.retain_quarantine';
    case ConflictAuthorizeRevision = 'conflict.authorize_revision';
    case ConflictRejectSubmission = 'conflict.reject_submission';
    case DeviceAuditRecoveryCreate = 'device_audit_recovery.create';
    case DeviceAuditRecoveryApprove = 'device_audit_recovery.approve';
}

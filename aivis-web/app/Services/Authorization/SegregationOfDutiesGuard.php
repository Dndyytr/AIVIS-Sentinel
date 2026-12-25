<?php

namespace App\Services\Authorization;

/**
 * Identity-based Segregation of Duties guard (Stage A3 Group F, DP-07b, ADR-010 ES-039).
 * Evaluates user IDs directly — multi-role internal users remain fully bound by SoD.
 */
final class SegregationOfDutiesGuard
{
    /**
     * SoD #1: Sales / Quotation Preparer cannot be Authorized Approver for the same Quotation.
     */
    public function canApproveQuotation(int $actorUserId, int $quotationPreparerUserId): bool
    {
        return $actorUserId !== $quotationPreparerUserId;
    }

    /**
     * SoD #2 (extended by DP-07b): Neither the initial Quotation creator nor any user who
     * edited/revised the same Quotation may act as its Commercial Readiness Verifier.
     *
     * @param  array<int, int>  $quotationEditorUserIds
     */
    public function canVerifyCommercialReadiness(
        int $actorUserId,
        int $quotationCreatorUserId,
        array $quotationEditorUserIds = [],
    ): bool {
        if ($actorUserId === $quotationCreatorUserId) {
            return false;
        }

        return ! in_array($actorUserId, $quotationEditorUserIds, true);
    }

    /**
     * SoD #3: Project Coordinator cannot be Technical Reviewer on the same job/work item.
     */
    public function canActAsTechnicalReviewer(int $actorUserId, int $projectCoordinatorUserId): bool
    {
        return $actorUserId !== $projectCoordinatorUserId;
    }

    /**
     * SoD #4: Report Preparer cannot be Report Reviewer for the same Report.
     */
    public function canReviewReport(int $actorUserId, int $reportPreparerUserId): bool
    {
        return $actorUserId !== $reportPreparerUserId;
    }

    /**
     * SoD #5: Report Reviewer cannot be Authorized Approver for the same Report.
     */
    public function canApproveReport(int $actorUserId, int $reportReviewerUserId): bool
    {
        return $actorUserId !== $reportReviewerUserId;
    }

    /**
     * ES-039 four-eyes rule: Administrative Recovery creator cannot approve their own record.
     */
    public function canApproveDeviceAuditRecovery(int $actorUserId, int $creatorUserId): bool
    {
        return $actorUserId !== $creatorUserId;
    }
}

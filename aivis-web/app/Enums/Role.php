<?php

namespace App\Enums;

enum Role: string
{
    case SystemAdministrator = 'system_administrator';
    case SalesAccountOfficer = 'sales_account_officer';
    case ProjectCoordinator = 'project_coordinator';
    case FieldInspector = 'field_inspector';
    case TechnicalReviewer = 'technical_reviewer';
    case QualityApprover = 'quality_approver';
    case FinanceOfficer = 'finance_officer';
    case ClientRepresentative = 'client_representative';

    public function isInternal(): bool
    {
        return $this !== self::ClientRepresentative;
    }

    public function accountType(): string
    {
        return $this->isInternal() ? 'staff' : 'client';
    }
}

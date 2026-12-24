# Requirement Traceability Matrix (RTM) — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Matriks keterlacakan end-to-end `Business Process -> Use Case -> FR / BR / Invariant -> DB / API / Modul -> Acceptance Criteria & Test`.
> **Transparansi Sumber:** Kolom `UC-*` dan `FR-*` yang sumber tertulisnya belum dipasok berlabel `[Pending Source Input]` (`BD-02`) — nol referensi yatim dan nol ID karangan.

---

## 1. Matriks Keterlacakan Lintas Domain

| BP | Area Pemodelan Prioritas | ID `UC-*` | ID `FR-*` / `SR-*` / `NFR-*` | `BR-*` / Invariant | Entitas DB & Endpoint Utama | Acceptance Criteria & Uji | Fase Target |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Lintas BP** | #1 Authentication & Authorization | `[Pending Source Input]` | `[Pending Source Input]` | `TD-03` (`Approved / Verified` Fortify), `TD-04` (`Recommended / Pending Decision`), `TD-02`/`TD-05`/`TD-06` (`Approved` `ADR-008`), `BD-04` | `users`, `clients`, Fortify web routes, `POST /api/v1/auth/login`, `POST /api/v1/auth/logout`, `GET /api/v1/auth/me` (`ADR-008` `Approved` — `Planned / Not Implemented`) | `AC-VS1-02`, PHPUnit Auth & Policy tests | Phase 3 |
| **BP-01** | #1–#2 Client Acquisition & Inspection Request | `[Pending Source Input]` | `[Pending Source Input]` | `INV-01` | `clients`, `inspection_requests` | `AC-VS1-01` (fixture), Phase 6 Commercial tests | Phase 3 (fixture) / Phase 6 (UI penuh) |
| **BP-02** | #2 Quotation & Project Approval | `[Pending Source Input]` | `[Pending Source Input]` | `INV-02` | `quotations`, `commercial_readiness_verifications` (`ADR-003` pilihan tabel `Approved`; detail `OQ-09` `[Pending Decision]`), `projects` | `AC-VS1-01` (positif & negatif tanpa bypass) | Phase 3 (gate + fixture) / Phase 6 (UI penuh) |
| **BP-03** | #2 Project, Asset, Inspection Plan, Work Order | `[Pending Source Input]` | `[Pending Source Input]` | `INV-02` | `projects`, `assets`, `project_assets`, `inspection_plans`, `inspection_points`, `work_orders`, `GET /api/v1/work-orders` | `AC-VS1-01`, `AC-VS1-02`, PHPUnit Feature tests | Phase 3 (VS1) |
| **BP-04** | #3 Mobile Inspection & Evidence | `[Pending Source Input]` | `[Pending Source Input]` | `BR-111`, `UDQ-04A`/`04B`, Pagar Evidence immutable, `ADR-007` | `inspection_sessions`, `inspection_point_results`, `evidence`, Drift/SQLite Local State Authority *(mobile `evidence_annotations` **deferred pasca-VS1**, `ADR-007`)* | `AC-VS1-03`, `AC-VS1-04`, `AC-VS1-07`, Flutter widget/unit tests | Phase 3 (VS1) |
| **BP-04** | #4 Offline Synchronization | `[Pending Source Input]` | `[Pending Source Input]` | `BR-111`, `BR-112`, `INV-03`, `INV-04`, `ADR-005`, `ADR-006`, `ADR-008`, `ADR-010` *(supersedes conflicting `ADR-007` transfer)* | `evidence_upload_states`, `evidence_upload_attempts`, `sync_receipts` (`1:1`), `idempotency_keys` (`client_id+endpoint`), `POST /api/v1/sync/sessions`, direct multipart private staging upload & Authenticated Backend Streaming (`ES-OPEN-05`), `/finalize`, `GET .../status` | `AC-VS1-04`, `AC-VS1-05`, `AC-VS1-06`, Sync, Streaming & Idempotency test suite | Phase 3 (VS1) |
| **BP-05** | #5 Finding & Technical Review | `[Pending Source Input]` | `[Pending Source Input]` | `BR-112`, `INV-06`, `UDQ-04C`, `ADR-007` | `findings`, `technical_reviews`, `result_revisions`, `evidence_annotations` *(Web Technical Reviewer, Internal Only, immutable)* | Phase 4 AC, Revision & Policy tests | Phase 4 |
| **BP-05** | #6 AI Preliminary Analysis | `[Pending Source Input]` | `[Pending Source Input]` | Pagar AI (advisory-only, confidence ≠ severity), `Privacy Gate` fail-closed (`ADR-001`) | **Isolated AI Evaluation Domain (`[Proposed]`):** `ai_preliminary_analyses` (`test_fixture_id`, `test_input_sha256` — tanpa `evidence_id` klien), job asinkron AI screening uji terisolasi (`laravel/ai` v1.6.0) | Phase 4 AC, AI fake/mock tests, negative privacy tests (blokir Original Evidence klien & data rahasia industri), & firewall tests | Phase 4 |
| **BP-06** | #7 Inspection Report & Report Revision | `[Pending Source Input]` | `[Pending Source Input]` | `INV-07`, `INV-08` | `inspection_reports`, `report_versions`, Client Portal routes | Phase 5 AC, Tenant isolation & versioning tests | Phase 5 |
| **BP-07** | #8 Invoice & Payment | `[Pending Source Input]` | `[Pending Source Input]` | `INV-09`, `BR-113` | `invoices`, `payments` | Phase 6 AC, Billing terms tests | Phase 6 |
| **BP-07** | #9 Follow-up & Reinspection | `[Pending Source Input]` | `[Pending Source Input]` | `INV-05`, `INV-06` | `reinspection_requests`, `work_orders` (baru), `inspection_sessions` (baru) | Phase 6 AC, Reinspection lineage tests | Phase 6 |
| **Lintas BP** | #10 Notification & Audit Trail | `[Pending Source Input]` | `[Pending Source Input]` | `BR-113`, `BR-114`, `INV-10`, `INV-11` | `notifications`, `audit_logs` | Phase 3 & Phase 7 AC, Audit immutability tests | Phase 3 (Audit core) / Phase 7 (Penuh) |

---

## 2. Prosedur Pembaruan RTM

Setiap kali katalog tertulis Use Case (`approximately 42 historical baseline Use Cases; exact inventory pending source input`), `FR-*`, `SR-*`, `NFR-*`, dan `BR-001..110` dipasok pada gate `BD-02`, kolom `[Pending Source Input]` pada matriks di atas diganti dengan ID resmi yang terverifikasi dan diselaraskan terhadap [BUSINESS-RULES.md](./BUSINESS-RULES.md), [USE-CASES.md](./USE-CASES.md), [FUNCTIONAL-REQUIREMENTS.md](./FUNCTIONAL-REQUIREMENTS.md), dan [SYSTEM-AND-NFR-REQUIREMENTS.md](./SYSTEM-AND-NFR-REQUIREMENTS.md).

# ADR-006 — Offline Synchronization, Finalization, Idempotency & Conflict Recovery

- **ID:** `ADR-006` (`TD-11`, `TD-12` — formalizes approved sync, receipt, idempotency, retry, concurrency & conflict recovery decisions)
- **Date:** `2026-12-21`
- **Forward Baseline Approval:** `Approved` (`TD-11`: `Approved for Forward Baseline`; `TD-12`: `Confirmed for Forward Baseline`)
- **Formal Technical Decision:** `Approved` *(user-approved via Consolidated `BD-03` Decision Register, `2026-12-21`; unified `audit_logs`, `GAP-01`–`GAP-07`, and MySQL `8.4` LTS alignment consolidated `v1.36`/`v1.36.1`; complements `ADR-009` and `ADR-005`)*
- **Implementation Authorization:** **`Implementation Not Authorized`**
- **Verification Status:** `Not Yet Verified` *(no source code, migration, route, or runtime storage changed)*

---

## 1. Context

Following `ADR-009` (MySQL `8.4` LTS canonical backend, superseding `ADR-002`) and `ADR-005` (transient backend `Syncing` state), `BD-03` resolved gaps around `sync_receipts` cardinality (`1:N` ERD vs `UNIQUE FK` `1:1`), `idempotency_keys` scoping and retention, session creation/finalization responses, retry backoff, InnoDB concurrency locking, missing exit transitions from `Conflict` / `ServerConflict`, and unified `audit_logs` reconciliation event design (`GAP-01`–`GAP-07`).

---

## 2. Decision

### 2.1 `sync_receipts` & Failed Finalization Attempts
- **Strict `1:1` Official Acknowledgement:** `INSPECTION_SESSIONS ||--o| SYNC_RECEIPTS`. Each Inspection Session has **at most one** official `sync_receipts` record (`UNIQUE sync_receipts.inspection_session_id`), created **only** after `/finalize` succeeds with `final_sync_status = Synced`.
- Failed finalization attempts never create an official receipt; idempotent replay never creates a second receipt.
- **VS1 Attempt Recording:** `sync_receipts` stores only the official acknowledgement; `idempotency_keys` records operation identity, payload fingerprint/hash, and replay outcome; `audit_logs` records relevant finalization events; structured logs capture technical failure diagnostics. **No `session_finalize_attempts` table is created for VS1** (re-evaluate only if structured reporting/audit needs justify it later).

### 2.2 `idempotency_keys` Scope, Fingerprint & Retention
- **Unique scope:** `(client_id, endpoint, idempotency_key)`. `user_id` and device identity are recorded for audit.
- **Fingerprint:** HTTP method + resource/path + request payload hash. Auth, authorization, and tenant isolation are verified **before** returning any replay result.
- **Mismatch:** Same key with different payload/fingerprint returns HTTP `409` (`IDEMPOTENCY_KEY_PAYLOAD_MISMATCH`, `meta.reconciliation_required: false`).
- **Retention:** **`90` days after the operation reaches a terminal status** *(separate from Audit Trail retention `DD-06`)*. Non-terminal operations do **not** expire solely for exceeding `90` days.
- **Non-terminal `/finalize` `422`:** `SESSION_FINALIZATION_NOT_READY` is non-terminal; retrying `/finalize` uses the **same `Idempotency-Key`**, and the backend must re-evaluate current state rather than blindly replaying the stale `422`.

### 2.3 Session Creation, Status & Finalization
- **`POST /api/v1/sync/sessions`:** `client_uuid` identifies the session; metadata and Point Results are submitted (Evidence binary uploaded separately); initial `server_sync_status = Pending`; no receipt until `/finalize`. New session returns **`201 Created` + `Location`**; identical replay returns **`200 OK`**; same UUID with different payload returns **`409 SESSION_CLIENT_UUID_PAYLOAD_MISMATCH`** (requires human-approved reconciliation). Stored sessions are never overwritten via normal sync; post-submission corrections follow `BR-112`.
- **`GET /api/v1/sync/sessions/{clientUuid}/status`:** Read-only; separates `business_status` from `server_sync_status`; returns only persistent backend states (`Pending`, `Synced`, `Failed`, `Conflict`) — never `Syncing` or `Local Only`. `server_ack_at` is populated only after official acknowledgement.
- **`POST /api/v1/sync/sessions/{clientUuid}/finalize`:** No request body; requires Bearer PAT and `Idempotency-Key` (UUID-v4). Validates `BR-111`, session, Point Results, full manifest, actual storage objects, MIME, magic bytes, size, and SHA-256. **Storage verification runs outside long DB transactions.** Uses **MySQL `8.4` LTS InnoDB row-level locking** (`REPEATABLE READ`, `SELECT ... FOR UPDATE` / Laravel `lockForUpdate()`, bounded retry max **`3`** attempts on eligible deadlock/lock timeout re-running the full rolled-back transaction without repeating external side effects — `GAP-06`, global isolation unchanged) on Inspection Session, rechecks status post-lock, enforces `UNIQUE sync_receipts.inspection_session_id`, and commits in a **short DB transaction** together with its `audit_logs` event. Success returns `200`, `server_sync_status = Synced`, `sync_receipt_id`, `verified_evidence_count`, and `server_ack_at`. Incomplete/invalid returns `422 SESSION_FINALIZATION_NOT_READY` (no receipt; may include tenant-safe `meta.missing_evidence_uuids`). Replay returns the same acknowledgement.

### 2.4 Retry Policy
- Exponential backoff with jitter: **initial delay `2` seconds**, **maximum delay `5` minutes**, **maximum `10` automatic attempts per cycle**.
- `429` honors `Retry-After`. `5xx`, timeout, and network failure may retry. `409` stops automatic retry. Ordinary `422` requires correction. `SESSION_FINALIZATION_NOT_READY` may retry with the same key once prerequisites are met.
- After `10` attempts, operations wait for recovery or user intervention. Local outbox and Original Evidence are retained and never deleted due to retry failure.

### 2.5 Conflict Recovery (Hybrid — Option D)
- **Server-authoritative resolution:** When server is already `Synced` and payload is identical, Mobile accepts server state (successful reconciliation, **not** `409`), creates no duplicate, marks the local operation **`Resolved / Server Acknowledged`** *(local operational metadata only)*, retains Original Evidence non-destructively, and stops resending.
- **Human-approved reconciliation (Unified `audit_logs` — Alternative A):** For changed payload, cancelled Work Order, or reassigned Work Order — stop automatic retry, require authorized human decision (`BR-112` where relevant), and record an append-only event inside the **single unified `audit_logs` table** (no separate reconciliation audit table) within the same InnoDB transaction (`11`-field core envelope where `request_id` is `CHAR(36) NULL` mandatory for HTTP/API events and `correlation_id` is `CHAR(36) NULL` mandatory for correlated event chains + versioned `context_json` validated by `action` and `schema_version` before `INSERT` + nullable `ip_address`/`user_agent` outside envelope and `context_json` [physical types `PROPOSED`] + nullable `target_user_id` FK `RESTRICT` for `OQ-11`). Read API: `GET /api/v1/audit-logs` (`GAP-07`). Detailed field-level specifications for the eleven-field `D5.5` payload (and `OQ-11` payload family), nullability rules, and versioning status are maintained in [DATA-DICTIONARY.md](../02-architecture/DATA-DICTIONARY.md) (`audit_logs` table — authoritative field-level reference; do not maintain a duplicate independent field list here).
- **Conflict Taxonomy & `meta.reconciliation_required`:**
  - `IDEMPOTENCY_KEY_PAYLOAD_MISMATCH` (`false`)
  - `WORK_ORDER_CANCELLED` (`true`)
  - `WORK_ORDER_REASSIGNED` (`true`)
  - `SESSION_ALREADY_SYNCED_PAYLOAD_MISMATCH` (`true`)
  - `SESSION_CLIENT_UUID_PAYLOAD_MISMATCH` (`true`)
- **Local Conflict Quarantine (Mobile metadata only — no new backend `evidence_upload_states`):** Original Evidence stays intact in private local storage, no automatic retry, bound to original WO/Session (never moved automatically), no expiry-based deletion while unresolved, cleanup only after legitimate documented disposition (`REJECT_LOCAL_SUBMISSION` does **not** authorize auto-delete).
- **Reconciliation Action Categories (not backend upload states), Permissions & Event Chain (`GAP-01`):**
  - `RETAIN_LOCAL_QUARANTINE`: `project_coordinator` (`conflict.retain_quarantine`).
  - `AUTHORIZE_REVISION`: `technical_reviewer` (`conflict.authorize_revision`) under `BR-112`.
  - `REJECT_LOCAL_SUBMISSION`: `project_coordinator` (`conflict.reject_submission`).
  - **Two-Event Technical Rejection (`1` actor per event):** Event 1 (`technical_reviewer`, action `CONFLICT_TECHNICAL_REVIEW_RECORDED`, permission `conflict.review_technical`, outcome `TECHNICAL_REVIEW_CONFIRMED` | `TECHNICAL_REVIEW_NOT_CONFIRMED`) → Event 2 (`project_coordinator`, `rejection_type = TECHNICAL`, same `correlation_id`, `causation_event_id` → Event 1, `technical_review_ref` → Event 1, distinct identity per SoD). If Technical Reviewer is unavailable, hold reconciliation (unresolved; keep Original Evidence in Local Conflict Quarantine). `ADMINISTRATIVE` rejection records `1` event (`technical_review_ref = null`).
  - No new `RoleSlug` is created; `system_administrator` does not auto-receive conflict permissions; Field Inspector cannot resolve server conflicts unilaterally; AI cannot reconcile; Technical Reviewer retains exclusive `formal_severity` authority.

---

## 3. Rationale & Consequences

- Prevents dual official receipts and stuck backend `Syncing` rows (`ADR-005`), guarantees tenant-scoped idempotency, separates transient/validation/conflict errors, and protects Original Evidence during conflicts without adding new backend enum values.
- Increases synchronization design clarity across `DATABASE-DESIGN.md`, `DATA-DICTIONARY.md`, `API-CONTRACT.md`, `MOBILE-OFFLINE-SYNC.md`, and `STATE-TRANSITIONS.md`.

---

## 4. Dependencies & Unresolved Details

- **Dependencies:** `ADR-009` (MySQL `8.4` LTS / InnoDB locking, superseding `ADR-002`), `ADR-005` (transient `Syncing`), `BR-111`, `BR-112`, `BR-114`, **`ADR-010`** (local-only private storage, `3` independent Evidence domains, Authenticated Backend Streaming, separate device-reported audit delivery stream — partially superseding `ADR-007` coursework scope), `ADR-008` (envelopes/PAT).
- **Domain Boundary Clarification (`ADR-010` — `ES-007`, `ES-031`, `ES-038`):** Inspection Session `/finalize` and strict `1:1` `sync_receipts` apply **exclusively** to Inspection Sessions. Payment Proof, Completion Evidence, Device-Reported Audit Event delivery, and Administrative Recovery Records use separate domain acknowledgment boundaries and must **never** reuse `/finalize` or write to `sync_receipts`.
- **Unresolved / Open Details (Not Decided by This ADR):**
  - Retry cycle-reset semantics (not yet approved).
  - Reconciliation UI/workflow and post-reconciliation disposition policy.
  - Physical storage design for mobile **Local Conflict Quarantine** *(backend reconciliation audit storage is resolved as unified `audit_logs`, while `clients.id` type, exact collation, `ip_address`/`user_agent` physical types [`PROPOSED`], and event-family-specific JSON Schema contracts [`D5.5`, `OQ-11`] remain `OPEN`)*.
  - Unproven conflict categories (`STALE_VERSION`, `EVIDENCE_REPLACEMENT`, `UUID_MISMATCH`).
  - Overall audit retention / archival / anonymization policy (`DD-06` / `GAP-08`).
  - Runtime verification of MySQL `8.4.3` InnoDB locking, bounded retry, `VIRTUAL` generated columns, multi-valued index, proposed `CHECK (JSON_SCHEMA_VALID(...))`, and replay behavior (`NOT VERIFIED` / not yet implemented). Readers must remain compatible with historical payloads per versioning policy.

---

## 5. References

- [ADR-INDEX.md](./ADR-INDEX.md), [ADR-009](./ADR-009-canonical-backend-database-mysql-8-4-lts.md), [ADR-002 (Superseded)](./ADR-002-canonical-backend-database-postgresql.md), [ADR-005](./ADR-005-backend-transient-syncing-state.md), [ADR-007 (Partially Superseded)](./ADR-007-evidence-storage-signed-upload-and-annotation-policy.md), [ADR-008](./ADR-008-auth-token-invitation-and-api-envelope-policy.md), [ADR-010](./ADR-010-local-evidence-storage-domain-separation-and-device-audit-recovery.md)
- [DATABASE-DESIGN.md](../02-architecture/DATABASE-DESIGN.md), [DATA-DICTIONARY.md](../02-architecture/DATA-DICTIONARY.md), [API-CONTRACT.md](../02-architecture/API-CONTRACT.md), [MOBILE-OFFLINE-SYNC.md](../02-architecture/MOBILE-OFFLINE-SYNC.md), [STATE-TRANSITIONS.md](../01-product/STATE-TRANSITIONS.md)

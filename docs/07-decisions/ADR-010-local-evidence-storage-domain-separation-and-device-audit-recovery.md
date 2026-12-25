# ADR-010 — Local Evidence Storage, Domain Separation, Mobile Lifecycle & Device Audit Recovery

- **ID:** `ADR-010` (`ES-DR-2026-12-23` — `ES-001` through `ES-039`)
- **Date:** `2026-12-23`
- **Supersedes (Partially — Coursework Scope Only):** [ADR-007](./ADR-007-evidence-storage-signed-upload-and-annotation-policy.md) *(only conflicting S3-compatible object storage, signed `GET`/`PUT` URL transfer, and no-body `/upload` transfer provisions for the coursework scope; all non-conflicting `ADR-007` decisions remain preserved)*
- **Four Independent Status Dimensions:**
  - **User Decision:** **`Approved / Ratified` (`2026-12-23`, `ES-001`–`ES-039`)**
  - **SSOT Application:** **`Applied — Documentation Slice 0`** *(previously `Proposed`; applied `2026-12-24` via Patch Revisi 02 `v1.40`)*
  - **Implementation Authorization:** **`NOT AUTHORIZED`**
  - **Runtime Verification:** **`NOT VERIFIED`**

---

## 1. Context

`ADR-007` (`2026-12-21`) originally specified private S3-compatible object storage for staging/production, short-lived signed `GET` (`5` min) and `PUT` (`15` min) URLs, and a no-body `POST /api/v1/evidence/{clientUuid}/upload` flow. During coursework governance review on `2026-12-23`, the project owner ratified the consolidated Evidence Storage Decision Register (`ES-DR-2026-12-23`, `ES-001`–`ES-039`) establishing local-only infrastructure, three independent Evidence domains, Authenticated Backend Streaming, explicit retention anchors with canonical auto-deletion suspended, verified Mobile local binary deletion/restore, a separate device-reported audit event domain, and a separate Administrative Recovery Record process.

This ADR formalizes those ratified decisions without rewriting the historical `ADR-007` record or authorizing implementation.

---

## 2. Scope & Supersession Relationship to `ADR-007`

| Provision in Historical `ADR-007` | Status Under `ADR-010` (Coursework Scope) |
| :--- | :--- |
| Staging/production S3-compatible object storage (`disk s3`) | **Superseded for coursework scope** by `ES-001` & `ES-002` (local-only private filesystem; any future cloud production deployment requires a separate decision). |
| Signed `GET` (`5` min) & signed `PUT` (`15` min) URL transfer | **Superseded for coursework scope** by `ES-003` & `ES-005` (Authenticated Backend Streaming & domain-specific upload workflows; no public/direct file URLs). |
| No-body `POST /api/v1/evidence/{clientUuid}/upload` returning signed `PUT` URL | **Superseded for coursework scope** by `ES-005` & `ES-OPEN-05` (direct multipart upload contract pending exact route/schema closure). |
| Orphan staging cleanup trigger tied to "signed URL expiry" | **Trigger superseded** (`ES-OPEN-13`); the `24`-hour operational duration and `7`-day failed-verification quarantine ceiling are preserved as separate non-canonical rules (`ES-020`). |
| Inspection Original Evidence `JPEG`/`PNG` max `25` MB, byte-level checks, SHA-256, immutability, unique staging, first-valid-write-wins | **Preserved** (`ES-009`, `ES-012`, `ES-014`; byte interpretation of `MB` remains open under `ES-OPEN-02`). |
| Final verification of Inspection Original Evidence inside `/finalize` & strict `1:1` `sync_receipts` | **Preserved** (`ES-007`, aligned with `ADR-006`). |
| `evidence_annotations` (Web Phase 4, Mobile deferred post-VS1, immutable, Internal Only, required unique `client_uuid`) | **Preserved** (`ES-014`, `ADR-007 §2.4`). |
| AI Privacy Firewall — zero Original Evidence/derivatives sent to any AI provider | **Preserved unchanged** (`ADR-001`, `SECURITY-AND-PRIVACY.md`). |

---

## 3. Decision (`ES-001`–`ES-039`, Ratified `2026-12-23`)

### 3.1 Storage Architecture & Domain Boundaries (`ES-001`–`ES-008`)
- **`ES-001` Local-Only Coursework Scope:** Use local infrastructure only. Do not require AWS S3, Cloudflare R2, MinIO, or other cloud object storage for the coursework scope.
- **`ES-002` Private Local Storage Layout:** Maintain one private local filesystem root with separate namespaces for **Inspection Original Evidence**, **Payment Proof**, and **Completion Evidence**. A shared low-level private storage adapter is allowed. **Dedicated Private Disk Concept (Security Boundary):** Current `aivis-web/config/filesystems.php` disk `local` uses `'serve' => true` and `'throw' => false` — do **not** reuse that disk directly for canonical Evidence merely because it points under `storage/app/private`. Future authorized implementation must define a **dedicated private Evidence disk concept** with public serving disabled (`serve => false`) and storage failures surfaced (`throw => true`) rather than silently treated as success *(not yet configured in code; `config/filesystems.php` remains untouched)*.
- **`ES-003` Authenticated Backend Streaming:** Reads and downloads across Web and Mobile stream exclusively through Laravel Backend after authenticating Web session or Mobile Bearer PAT and enforcing Laravel Policy, explicit permission, parent business-record relationship, and fail-closed tenant `client_id` isolation. Do not expose filesystem paths or public/direct URLs. Apply protective response headers: `Cache-Control: private, no-store`, `X-Content-Type-Options: nosniff`, and `Content-Disposition: attachment` (except where a separately approved inline-preview policy exists).
- **`ES-004` & `ES-005` Three Independent Evidence Domains & Upload Workflows:** Keep **Inspection Original Evidence**, **Payment Proof**, and **Completion Evidence** strictly independent in business relationships, authorization policies, lifecycles, upload commands, and retention. No generic endpoint/service merges all three lifecycles.
- **`ES-006` Evidence-First, Business-State-After-Storage:** Validate authorization and business state → write private staging → validate and promote to canonical storage → only then commit related business state, Evidence relationship, and audit record inside a short MySQL `8.4` LTS InnoDB transaction (`ADR-009`). Notify only after commit (`BR-113`). *(Cross-resource filesystem/DB recovery mechanics remain open under `ES-OPEN-07` — no journal table name, columns, retry limit, or algorithm is invented here.)*
- **`ES-007` Separate Finalization Boundaries:** Inspection Original Evidence continues to use Inspection Session `/finalize` as the sole official aggregate acknowledgment (`sync_receipts` strict `1:1` with Inspection Session, `ADR-006`). Payment Proof and Completion Evidence use separate domain transactions and acknowledgments — never `/finalize` or `sync_receipts`.
- **`ES-008` Per-Domain Idempotency:** Idempotency scope belongs to each domain endpoint. Retrying the same operation must not duplicate business records, Evidence objects, or relationships; a genuine resubmission is a new operation with new identity. *(Exact fingerprint inputs remain open under `ES-OPEN-15`.)*

### 3.2 File Policy & Content Security (`ES-009`–`ES-013`)
- **`ES-009` Inspection Original Evidence:** `JPEG`/`JPG` and `PNG` only, max `25 MB` per file *(no PDF capability added)*.
- **`ES-010` Payment Proof:** `JPEG`/`JPG`, `PNG`, and `PDF`, max `10 MB` per file. Reject ZIP/RAR, executables, SVG, and HTML.
- **`ES-011` Completion Evidence:** `JPEG`/`JPG`, `PNG`, and `PDF`, max `25 MB` per file. Reject ZIP/RAR, executables, SVG, and HTML. *(Provenance note: Follow-up lifecycle in `UC-37` remains an unverified candidate; Completion Evidence is an approved design extension, not a fully recovered historical requirement.)*
- **`ES-012` Common Byte-Level Validation:** Validate extension, actual MIME, magic bytes/file signature, actual size, and SHA-256 computed from exact received bytes before canonical promotion. Accepted canonical binaries are immutable. *(Decimal `MB` vs binary `MiB` remains open under `ES-OPEN-02`.)*
- **`ES-013` PDF Security Gate (Payment Proof & Completion Evidence Only):** PDFs must parse cleanly with a maintained parser; reject encrypted/password-protected, malformed, JavaScript, Launch Actions, and embedded-file PDFs. Require local antivirus scanning before promotion, **failing closed** if scanner is unavailable or fails. Preserve original PDF bytes/checksum; any sanitized/preview output is a separate derivative. *(Parser and scanner selection, including ClamAV candidacy, remain open under `ES-OPEN-03` & `ES-OPEN-04` — nothing installed or authorized. Commercial Readiness `DP-02` remains metadata/reference-only.)*

### 3.3 Lifecycle, Access Control & Binary Retention (`ES-014`–`ES-020`)
- **`ES-014` Append-Only Evidence & Resubmission:** Never overwrite canonical Evidence binaries. Corrections/resubmissions create new Evidence objects with new UUIDs and checksums; prior evidence remains historical subject to retention and legal hold.
- **`ES-015` Evidence Access-Control Matrix:** Domain-specific Laravel Policy requiring explicit permission, parent business-record relationship, and fail-closed tenant `client_id` isolation. Role/title or UUID knowledge alone is insufficient. *(Final `RoleSlug`-to-permission mapping remains open under `ES-OPEN-10` / `OQ-07`.)*
- **`ES-016` Binary-Access Audit:** Record actor, Evidence ID, domain, parent record ID, action (`View`/`Download`), UTC timestamp, result, and request ID. Never log binary bytes, PAT, credentials, or sensitive URLs.
- **`ES-017` Business-Record Retention:** Binary retention follows the applicable parent record's retention anchor (not upload time); account deactivation, transaction completion, or parent deletion does not authorize deletion. Legal holds and legal obligations block destruction.
- **`ES-018` Retention Clock:** Multi-parent references wait for the latest applicable retention end. Archival does not reset retention. Legal hold suspends destruction and remaining time resumes after lift.
- **`ES-019` Retention Anchor Metadata:** Unknown end is **fail-closed / on hold**. Logical metadata vocabulary: `retention_start_at`, `retention_until`, `legal_hold_status`, `retention_policy_id`, `destruction_status` (UTC; logical only, not approved physical schema).
- **`ES-020` Suspend Canonical Auto-Deletion:** Automatic deletion of canonical Evidence binaries is **disabled** across all three domains until numeric per-domain schedules are approved (`ES-OPEN-01`). Destruction requires controlled verification of parents, dependencies, legal hold, legal obligations, and audit logging. Operational cleanup rules for orphan staging (`24h`) and failed-verification quarantine (max `7d`) remain separate non-canonical rules *(trigger pending `ES-OPEN-13`; no cleanup scheduler authorized)*.

### 3.4 Mobile Local Binary Lifecycle (`ES-021`–`ES-025`)
- **`ES-021` Retain After Sync:** Retain local Original Evidence by default after Backend acknowledges `Synced`. No automatic local Evidence deletion scheduler.
- **`ES-022` Verified-Sync-Gated Local Deletion:** Manual local deletion requires valid official `sync_receipt`, confirmed `Synced`, no unresolved conflict, no active upload/finalization, and explicit user confirmation. Deletes only the local binary; preserves local metadata, UUID, checksum, receipt, attempt history, and Backend canonical binary. Failure to delete file must not mark it deleted.
- **`ES-023` Separate Server Sync State vs. Local Availability:** Backend `evidence_upload_states` remains `Pending` | `Synced` | `Failed` | `Conflict` (never adds `Deleted`). Mobile tracks local availability separately as `Present` | `Deleted Locally`.
- **`ES-024`–`ES-025` Verified Backend-to-Mobile Restore & Interrupted Handling:** User-initiated only for `Synced` Evidence via Authenticated Backend Streaming into private temporary restore storage; verify canonical SHA-256, size, and identity before atomic promotion to Local Evidence Vault (`Present`). Interrupted/mismatched restores remain unusable; abandoned temp restore files are cleaned after `24` hours *(cleanup implementation not authorized)*.

### 3.5 Local Operation Audit & Device-Reported Audit Events (`ES-026`–`ES-032`)
- **`ES-026`–`ES-027` Local Audit Separation:** Append-only conceptual `local_evidence_audit_events` captures `LOCAL_DELETE` and `LOCAL_RESTORE` (including failures/interruptions) without binary/PAT/credentials. Backend-originated `audit_logs` remains strictly separate from the Backend device-reported event domain/store; device-reported events must never impersonate Backend-originated actions.
- **`ES-028` Integrity & Provenance:** Unique `device_event_id`, installation `device_id`, per-device `device_sequence`, device-reported `occurred_at` (UTC), and origin actor. Backend derives authenticated actor from PAT, validates device binding, records `server_received_at`, and marks accepted events `device_reported`. Same ID + same payload is idempotent; same ID + different payload is conflict. Device time is untrusted.
- **`ES-029` Event-Specific Retention:** Backend `LOCAL_DELETE` and `LOCAL_RESTORE` records carry `DD-06` Group C classification with **`10`-year retention from Backend `created_at` UTC** (not device `occurred_at`). *Does not close `DD-06` globally and does not set `10`-year retention for Evidence binaries.*
- **`ES-030` Local Copy Retention:** Retain local audit copies append-only for app-data lifecycle (no auto-cleanup, no in-app manual delete). OS clear/uninstall/reset/loss is outside guarantee *(backup/export open under `ES-OPEN-14`)*.
- **`ES-031` Separate Delivery & Acknowledgment:** Dedicated Backend endpoint and separate Mobile delivery outbox (`device_event_id` idempotency; `ADR-006` retry baseline in separate delivery scope). Delivery status is separate from original event, `evidence_upload_states`, and `sync_receipts`. Failed delivery never rolls back a completed local operation.
- **`ES-032` Ordering & Gaps:** Monotonic `device_sequence` per device; out-of-order arrival accepted; gaps recorded as not-yet-received indicators without automatically blocking later events; same sequence + different event is conflict.

### 3.6 Device Identity, Revocation & Administrative Recovery (`ES-033`–`ES-039`)
- **`ES-033` Installation-Scoped Identity:** `device_id` is a UUID per AIVIS Field installation (not hardware fingerprint). Stable while local audit ledger is intact; new installation with lost ledger starts at new `device_id` & sequence `1`. Backend uniqueness is `(device_id, device_sequence)`; authenticated PAT binding overrides payload `device_id`.
- **`ES-034` Backup Fork Prevention:** Verified complete backup preserves identity/ledger only within same installation lineage; restore to another device/new installation requires new `device_id` and sequence `1`. Suspected concurrent lineages pause new event delivery pending reconciliation *(lineage proof open under `ES-OPEN-09`)*.
- **`ES-035` Revocation vs. Retirement:** Credential revocation invalidates PAT while preserving historical identity/events. Device retirement permanently disables that installation `device_id` (never reused).
- **`ES-036` Immutable Origin Actor:** Events keep captured origin actor; Backend requires PAT actor to match origin actor (mismatch rejected/held, never reassigned). Expired/revoked/logged-out delivery waits for original actor reauthentication; deactivation suspends delivery.
- **`ES-037` Post-Retirement Pending Events:** Unsynchronized events stay immutable locally while delivery is permanently blocked with `DEVICE_RETIRED`.
- **`ES-038` Administrative Recovery Record:** Separate append-only record created by explicitly authorized administrator containing its own identity, retired origin device/actor/event marked unverified, reason, and distinct device-event time vs Backend creation time. Corrections create new linked records. Never creates `sync_receipt`, never modifies or claims original device event as verified.
- **`ES-039` Permissions, Four-Eyes Review, Lifecycle & Retention:** Separate permissions `device_audit_recovery.create` and `device_audit_recovery.approve`. **Ratified `2026-12-24` Role Mapping:** only individually designated users holding `RoleSlug` `system_administrator` may be considered for these permissions (`system_administrator` alone does **not** auto-grant them; create and approve remain separate; no technical grant/revoke mechanism, physical assignment table, enum, endpoint, policy, middleware, individual identity, delegation, or extra workflow is defined here). Creator and approver must be distinct users; if no distinct approver is available, the record remains **`PENDING_REVIEW`**. Statuses: `PENDING_REVIEW`, `ACCEPTED_AS_ADMINISTRATIVE_RECORD`, `REJECTED`. Acceptance confirms only completeness/acceptance of the administrative report, not truth of original event. Emits separate append-only Backend audit events `DEVICE_AUDIT_RECOVERY_CREATED` and `DEVICE_AUDIT_RECOVERY_REVIEWED` linked by correlation ID. Retained **`10` years from Backend `created_at` UTC** under `DD-06` Group C *(event-specific; does not close `DD-06` globally; physical schema and supporting evidence/review details remain `OPEN` under `ES-OPEN-11`)*.

### 3.7 Manual Annotation Web Phase 4 (`2026-12-24` Ratified Governance Addendum)
- **Scope:** Applies strictly to **Manual Annotation Web Phase 4** (`evidence_annotations`); does not define future annotation types and does not alter Original Evidence, binaries, SHA-256, or the AI Privacy Firewall (`ADR-001`, `ADR-007 §2.4`–`§2.5`).
- **Access & Role Mapping:** Only users holding `RoleSlug` `technical_reviewer` may create, save, and directly read `evidence_annotations`, further scoped to work/inspection contexts within their authority. `system_administrator` does **not** automatically gain create or read access by role alone. `field_inspector` records inspection results in the separate Inspection/Inspection Session domain and does not automatically gain access to `evidence_annotations`. `client_representative` has **no** direct access to internal Annotation objects.
- **Conceptual `author_type`:** For Manual Annotation Web Phase 4, the conceptual provenance value of `author_type` is **`technical_reviewer`**. This is a conceptual/provenance decision only — **not** a physical database enum, column type, migration, constraint, or schema decision.
- **Immutability & Platform Scope:** Saved annotations are immutable (corrections create new annotations); unsaved drafts may be edited or cancelled. Mobile Annotation Controls remain **deferred Post-VS1**. *(Implementation Authorization: `NOT AUTHORIZED`; Runtime Verification: `NOT VERIFIED`.)*

---

## 4. Rationale & Consequences

- Aligns coursework infrastructure cleanly with local MySQL `8.4` LTS (`ADR-009`) and removes cloud object-storage / signed-URL complexity for the agreed scope.
- Enforces strict separation between Inspection Original Evidence, Payment Proof, Completion Evidence, Commercial Readiness metadata-only (`DP-02`), device-reported events, and Administrative Recovery Records.
- Requires coordinated documentation reconciliation across SSOT before any backend or mobile Evidence implementation is authorized.

---

## 5. Unresolved Dependencies (`ES-OPEN-01`–`ES-OPEN-15`)

All `15` items from `ES-DR-2026-12-23 §5` remain **`OPEN`**:
- `ES-OPEN-01`: Numeric retention period per Evidence binary domain.
- `ES-OPEN-02`: Exact byte interpretation of `MB` (decimal `MB` vs binary `MiB`).
- `ES-OPEN-03`: PDF parser selection and maintenance policy (Payment Proof & Completion Evidence only).
- `ES-OPEN-04`: Local antivirus selection/version/update policy (ClamAV is candidate only; not authorized/installed).
- `ES-OPEN-05`: Exact upload/download API routes, multipart schemas, streaming headers/range behavior, and error codes.
- `ES-OPEN-06`: Physical data model, FKs, cardinalities, and history linkages for Payment Proof and Completion Evidence.
- `ES-OPEN-07`: Cross-resource filesystem promotion and DB recovery-journal mechanics.
- `ES-OPEN-08`: Physical Backend schema, endpoint, and envelope for device-reported audit events.
- `ES-OPEN-09`: Same-installation lineage proof and fork detection mechanics.
- `ES-OPEN-10`: **`OPEN / PARTIAL`** — `RoleSlug`-to-permission mapping for remaining Evidence and non-workflow operations (`OQ-07` / `BD-02`). *(Manual Annotation Web Phase 4 `technical_reviewer` access/conceptual `author_type`, Administrative Recovery designated-`system_administrator` mapping, and default-deny granular RBAC were ratified `2026-12-24`; remaining Evidence/domain/endpoint mappings remain `OPEN`.)*
- `ES-OPEN-11`: Physical schema, proof requirements, and review payload for Administrative Recovery Records.
- `ES-OPEN-12`: Global `DD-06` status and `DD-07` local-only coursework disposition.
- `ES-OPEN-13`: Replacement cleanup start trigger for `24`-hour orphan staging (signed URL expiry no longer applies).
- `ES-OPEN-14`: Mobile local audit ledger backup/export expectations.
- `ES-OPEN-15`: Exact per-domain idempotency fingerprint inputs.

---

## 6. References

- `D:\Temp\AIVIS_EVIDENCE_STORAGE_DECISION_REGISTER_2026-12-23.md` (`ES-DR-2026-12-23`, authoritative source)
- [ADR-INDEX.md](./ADR-INDEX.md), [ADR-001](./ADR-001-kilo-gateway-free-router-policy.md), [ADR-003](./ADR-003-commercial-readiness-verifications-table.md), [ADR-004](./ADR-004-account-deactivation-and-restrictive-fk.md), [ADR-005](./ADR-005-backend-transient-syncing-state.md), [ADR-006](./ADR-006-offline-sync-finalization-and-conflict-recovery.md), [ADR-007 (Partially Superseded)](./ADR-007-evidence-storage-signed-upload-and-annotation-policy.md), [ADR-008](./ADR-008-auth-token-invitation-and-api-envelope-policy.md), [ADR-009](./ADR-009-canonical-backend-database-mysql-8-4-lts.md)
- [EVIDENCE-STORAGE.md](../02-architecture/EVIDENCE-STORAGE.md), [API-CONTRACT.md](../02-architecture/API-CONTRACT.md), [DATABASE-DESIGN.md](../02-architecture/DATABASE-DESIGN.md), [DATA-DICTIONARY.md](../02-architecture/DATA-DICTIONARY.md), [MOBILE-OFFLINE-SYNC.md](../02-architecture/MOBILE-OFFLINE-SYNC.md), [SECURITY-AND-PRIVACY.md](../04-quality/SECURITY-AND-PRIVACY.md), [OPEN-QUESTIONS.md](../99-project-control/OPEN-QUESTIONS.md)

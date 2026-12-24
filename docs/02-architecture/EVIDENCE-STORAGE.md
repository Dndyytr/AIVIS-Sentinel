# Evidence Storage Architecture — AIVIS Sentinel

> **Revision:** `v3.0 — ADR-010 RECONCILIATION (Applied — Documentation Slice 0)` (`2026-12-24`)
>
> **Status — Four Independent Dimensions:**
> - **User Decision:** **`Ratified` (`ES-001`–`ES-039`, `2026-12-23`)**
> - **SSOT Application:** **`Applied — Documentation Slice 0`** *(previously `Proposed`; applied `2026-12-24` via Patch Revisi 02 `v1.40`)*
> - **Implementation Authorization:** **`NOT AUTHORIZED`**
> - **Runtime Verification:** **`NOT VERIFIED`**
> - **`BD-03`:** **`PARTIAL — not closed`**
>
> **Authoritative Decision:** [ADR-010](../07-decisions/ADR-010-local-evidence-storage-domain-separation-and-device-audit-recovery.md) *(partially supersedes conflicting S3/signed-URL provisions of historical [ADR-007](../07-decisions/ADR-007-evidence-storage-signed-upload-and-annotation-policy.md) for the coursework scope)*, aligned with `ADR-001` (AI Privacy Firewall), `ADR-003` (`DP-02` metadata-only Commercial Readiness), `ADR-004` (deactivation/FK), `ADR-005` (transient `Syncing`), `ADR-006` (Inspection `/finalize` & `sync_receipts`), `ADR-008` (PAT/envelopes), and `ADR-009` (MySQL `8.4` LTS / InnoDB).

---

## 1. Core Invariants (`ES-001`–`ES-020`)

1. **Local-only coursework scope (`ES-001`).** Local infrastructure only; S3, Cloudflare R2, MinIO, and other cloud object storage are not required for the agreed coursework scope. Future cloud production deployment requires a separate decision.
2. **Private storage only (`ES-002`, `ES-003`).** Canonical and temporary Evidence objects are never stored on public disks, exposed through public symlinks, or reachable via public/direct URLs or exposed filesystem paths.
3. **Three independent Evidence domains (`ES-004`, `ES-005`).** **Inspection Original Evidence**, **Payment Proof**, and **Completion Evidence** maintain separate business relationships, authorization policies, lifecycles, upload commands, acknowledgments, and retention anchors. A shared low-level private storage adapter is permitted, but no generic endpoint or service merges all three business lifecycles.
4. **Canonical bytes are immutable (`ES-012`, `ES-014`).** Accepted original binaries and checksums are never overwritten in place. Corrections or resubmissions create new Evidence objects with new UUIDs and checksums.
5. **SHA-256 integrity from exact bytes (`ES-012`).** Backend computes SHA-256 from exact received bytes and verifies it against the expected operation checksum before canonical promotion.
6. **Evidence-first, business-state-after-storage (`ES-006`).** Validate authorization and business state, write to private staging, validate and promote to canonical storage, and only then commit the business state update, Evidence relationship, and audit record inside a short MySQL `8.4` LTS InnoDB transaction (`ADR-009`). Notify only after commit (`BR-113`).
7. **Separate finalization boundaries (`ES-007`).** Inspection Session `/finalize` remains the sole official aggregate acknowledgment for Inspection Original Evidence (`sync_receipts` strict `1:1`). Payment Proof, Completion Evidence, device-reported audit delivery, and Administrative Recovery never reuse `/finalize` or write to `sync_receipts`.
8. **AI Privacy Firewall — zero exceptions (`ADR-001`).** Original Evidence (and all derivatives: `thumbnail`, `preview`, `compression`, `redaction`, `crop`, `transformed image`, or traceable copies) must never be sent to any AI provider (free or paid) for any purpose. Historical AI pathways in `UC-23`, `UC-24`, `UC-27` remain `Not Applicable` / prohibited.
9. **Commercial Readiness `DP-02` separation.** Allowing PDF for Payment Proof and Completion Evidence does **not** authorize commercial-document/PDF uploads in Commercial Readiness (`DP-02` remains metadata/reference-only).
10. **Provenance boundary.** Payment Proof and Completion Evidence policies are user-approved design extensions. Follow-up lifecycle in `UC-37` remains an unverified candidate; do not misrepresent Completion Evidence as a fully recovered historical requirement.

---

## 2. Private Local Storage Architecture

### 2.1 Backend Dedicated Private Disk Concept (`ES-002`)
- One private local filesystem root with **separate namespaces** for:
  1. Inspection Original Evidence
  2. Payment Proof
  3. Completion Evidence
- **Security Note on Current Laravel Configuration (`aivis-web/config/filesystems.php`):** The starter `local` disk points to `storage/app/private` but currently configures `'serve' => true` and `'throw' => false`. **Do not reuse that disk directly for canonical Evidence** merely because its root is private. Future authorized implementation must define a **dedicated private Evidence disk concept** with:
  - public/signed serving disabled (`'serve' => false`), and
  - storage failures surfaced loudly (`'throw' => true`) rather than silently converted to success.
- *Status:* No dedicated disk exists yet in `config/filesystems.php`, and no configuration edit is authorized here. Exact path layout, filesystem permissions, and backup strategy remain open to detailed implementation design.

### 2.2 Mobile Local Evidence Vault (`ES-021`–`ES-025`)
- Inspection Original Evidence binaries live in app-private device storage (never public/shared gallery or base64 inside SQLite/JSON).
- Mobile database stores metadata, UUID, checksum, local file reference, sync status, and separate local binary availability (`Present` | `Deleted Locally`).
- Packages (`drift`, `flutter_secure_storage`, `get_storage`, `path_provider`) are not yet installed in `aivis_mobile/pubspec.yaml`.

### 2.3 Isolated AI Evaluation Domain Boundary
- AI evaluation operates exclusively on synthetic, public-per-terms, or explicitly approved isolated datasets with zero relation to client `evidence_id`. Physical isolation mechanism remains `[Pending Decision]`.

---

## 3. Authenticated Backend Streaming & Access Control (`ES-003`, `ES-015`, `ES-016`)

- **Authentication:** Web session (Fortify) or Mobile Bearer PAT (Sanctum, ability `field:mobile` for Field mobile endpoints).
- **Authorization (Fail-Closed):** Domain-specific Laravel Policy checking explicit permission, parent business-record relationship, and tenant `client_id` isolation before streaming bytes. Role/title or UUID knowledge alone is insufficient. *(Final `RoleSlug`-to-permission mapping remains open under `ES-OPEN-10` / `OQ-07`.)*
- **No direct/public URLs or path leaks:** Signed `GET`/`PUT` URLs from historical `ADR-007` are superseded for coursework scope. Never return private filesystem paths or public URLs.
- **Protective response headers:**
  - `Cache-Control: private, no-store`
  - `X-Content-Type-Options: nosniff`
  - `Content-Disposition: attachment` *(except where a separately approved inline-preview policy exists)*
- **Binary-access audit (`ES-016`):** Log actor, Evidence ID, domain, parent record ID, action (`View`/`Download`), UTC timestamp, result, and request ID. Never log binary bytes, PAT, credentials, or sensitive URLs.
- **Open API details (`ES-OPEN-05`):** Exact route names, streaming mechanics, range-request handling, headers extensions, and error vocabulary remain open.

---

## 4. Upload, Validation & Promotion Workflows (`ES-005`–`ES-014`)

### 4.1 Domain-Specific File Policies

| Evidence Domain | Allowed Formats | Max Size per File | Special Security Gates | Notes |
| :--- | :--- | :---: | :--- | :--- |
| **Inspection Original Evidence** (`ES-009`) | JPEG/JPG, PNG only *(no PDF, no WebP)* | `25 MB` | Common byte-level checks (§4.2) | Preserves VS1 baseline; independent from Payment/Completion. |
| **Payment Proof** (`ES-010`) | JPEG/JPG, PNG, PDF | `10 MB` | Common checks + PDF security gate (§4.3) | Rejects ZIP/RAR, executables, SVG, HTML. Total files/bytes per Payment Record open. |
| **Completion Evidence** (`ES-011`) | JPEG/JPG, PNG, PDF | `25 MB` | Common checks + PDF security gate (§4.3) | Rejects ZIP/RAR, executables, SVG, HTML. Total files/bytes per submission open. |

*Byte interpretation:* Whether `MB` means decimal MB or binary MiB remains **`OPEN` (`ES-OPEN-02`)**.

### 4.2 Common Byte-Level Validation (`ES-012`)
Required for every domain before canonical promotion:
1. Extension allowlist check.
2. Actual MIME type check (not client header trust alone).
3. Magic-byte / file-signature check.
4. Actual byte-size check.
5. SHA-256 computed from exact received bytes and matched against expected operation checksum.
6. Immutable canonical write (no overwrite of accepted Evidence; first-valid-write-wins for identical Inspection Evidence UUID).

### 4.3 PDF Security Gate — Payment Proof & Completion Evidence Only (`ES-013`)
- Must parse cleanly using a maintained PDF parser; reject encrypted/password-protected, malformed, JavaScript, Launch Actions, and embedded-file PDFs.
- Require local antivirus scanning before promotion; **fail closed** if scanner is unavailable or scanning fails.
- Preserve original PDF bytes and checksum; any sanitized/preview copy is a separate derivative.
- *Open / Not Installed:* PDF parser (`ES-OPEN-03`) and local antivirus selection/version/update policy (`ES-OPEN-04`; ClamAV is a candidate only, not installed or authorized). Do **not** add PDF capability to Inspection Original Evidence.

### 4.4 Upload Sequence, Idempotency & Finalization (`ES-005`–`ES-008`)
- **Inspection Original Evidence:** Metadata/manifest submitted via `POST /api/v1/sync/sessions` (`ADR-006`). Binary upload uses a direct multipart domain workflow *(exact route & payload schema open under `ES-OPEN-05`; historical no-body signed `PUT` flow is superseded)*. Final verification of all manifest Evidence happens during `POST /api/v1/sync/sessions/{clientUuid}/finalize` (strict `1:1` `sync_receipts`, MySQL `8.4` InnoDB row-level lock).
- **Payment Proof & Completion Evidence:** Independent domain upload workflows and transaction acknowledgments; neither calls `/finalize` nor creates `sync_receipts`.
- **Per-domain idempotency (`ES-008`):** Scoped per domain endpoint. Retrying the same operation must not duplicate records, objects, or relationships; genuine resubmission uses new identity *(exact fingerprint inputs open under `ES-OPEN-15`)*.

### 4.5 Cross-Resource Promotion & Recovery Journal Boundary (`ES-OPEN-07`)
- Filesystem promotion and MySQL `8.4` InnoDB transactions are separate resources (no distributed ACID claim).
- A recovery mechanism is conceptually required to detect and reconcile partial promotion, race conditions, or DB commit failure after staging/canonical writes.
- **Intentionally left open (`ES-OPEN-07`):** No journal table name, physical columns, state vocabulary, retry limit, or compensation algorithm is defined here.

---

## 5. Manual Annotation Policy (`ADR-007 §2.4` — Preserved)

- `evidence_annotations` remains separate from Original Evidence binary/checksum.
- Web Technical Reviewer annotations: **Phase 4**. Mobile Inspector annotations: **deferred post-VS1** (separate sync contract outside `/finalize`).
- Saved annotations are **immutable** (corrections create new records) and **Internal Only** (Clients have no direct access).
- Required unique `client_uuid`; `author_type` mapping remains open (`OQ-07` / `BD-02`).

---

## 6. Retention, Legal Hold & Operational Cleanup (`ES-017`–`ES-020`)

1. **Canonical auto-deletion disabled (`ES-020`).** Do not automatically delete canonical Evidence binaries in any domain until numeric per-domain schedules are approved (`ES-OPEN-01`).
2. **Parent-record retention clock (`ES-017`, `ES-018`).** Starts from applicable parent record's retention anchor (not upload time). Multi-parent references wait for the latest applicable end. Archival does not reset retention. Legal hold suspends destruction; remaining time resumes upon release. Unknown retention end is **fail-closed / on hold**.
3. **Logical Retention Anchor Metadata (`ES-019`):** `retention_start_at`, `retention_until`, `legal_hold_status`, `retention_policy_id`, `destruction_status` (UTC; logical vocabulary only, not approved physical schema).
4. **Operational temporary cleanup (non-canonical):**
   - Orphan staging cleanup: `24`-hour duration retained, **but start trigger is `OPEN` (`ES-OPEN-13`)** because signed URL expiry no longer applies.
   - Failed-verification quarantine: max `7` days (never becomes canonical).
   - Mobile abandoned temporary restore files: `24` hours (`ES-025`).
   - *No cleanup or destruction scheduler is authorized yet.*
5. **Audit retention separation (`ES-029`, `ES-039`).** Event-specific `10`-year retention applies **only** to Backend Device-Reported Audit Events (`LOCAL_DELETE`/`LOCAL_RESTORE`) and Administrative Recovery Records (`DD-06` Group C). It does **not** set `10`-year binary retention and does **not** close `DD-06` globally.

---

## 7. Mobile Local Lifecycle, Device-Reported Audit & Administrative Recovery (`ES-021`–`ES-039`)

- **Mobile binary retention & deletion (`ES-021`–`ES-023`):** Keep local Original Evidence after `Synced`. Manual deletion requires valid `sync_receipt`, confirmed `Synced`, no unresolved conflict, no upload/finalization in progress, and explicit user confirmation. Deletes local binary only; preserves metadata/UUID/checksum/receipt/attempt history and Backend canonical binary. Server `evidence_upload_states` remains `Pending` | `Synced` | `Failed` | `Conflict`; Mobile tracks `Present` | `Deleted Locally` separately.
- **Verified restore (`ES-024`, `ES-025`):** User-initiated for `Synced` Evidence only via Authenticated Backend Streaming into private temp restore storage; verify SHA-256, size, and identity before atomic promotion to Local Evidence Vault. Abandoned temp files cleaned after `24` hours.
- **Device-reported audit events (`ES-026`–`ES-032`):** Append-only local `local_evidence_audit_events` (`LOCAL_DELETE`, `LOCAL_RESTORE`, failures included) delivered via separate outbox to a dedicated Backend domain store (**never** merged into Backend-originated `audit_logs` or `sync_receipts`). Carries `device_event_id`, installation `device_id`, monotonic `device_sequence`, untrusted device `occurred_at` (UTC), origin actor; Backend derives actor from PAT, checks binding, records `server_received_at`, marks `device_reported`. Out-of-order accepted; sequence gaps flagged without blocking; `10`-year Backend retention from `created_at` UTC (`DD-06` Group C). Local copy has no auto-cleanup or manual delete (`ES-OPEN-14` for backup/export).
- **Device identity, revocation, retirement & Administrative Recovery (`ES-033`–`ES-039`):** Installation-scoped UUID `device_id` (not hardware fingerprint); same-lineage backup rule (`ES-OPEN-09`); credential revocation preserves identity/history; permanent retirement blocks pending delivery with `DEVICE_RETIRED`; immutable origin actor (no reassignment). Separate append-only Administrative Recovery Record uses `device_audit_recovery.create` and `device_audit_recovery.approve` (explicit admin designation; `system_administrator` alone does not auto-grant; creator ≠ approver), statuses `PENDING_REVIEW` | `ACCEPTED_AS_ADMINISTRATIVE_RECORD` | `REJECTED`, emits `DEVICE_AUDIT_RECOVERY_CREATED` & `DEVICE_AUDIT_RECOVERY_REVIEWED` linked by correlation ID, `10`-year retention from Backend `created_at` UTC (`DD-06` Group C), never creates `sync_receipt`, and never claims original device event as verified.

---

## 8. Open Decisions (`ES-OPEN-01`–`ES-OPEN-15`)

| ID | Open Item | Scope |
| :--- | :--- | :--- |
| `ES-OPEN-01` | Numeric retention period per Evidence binary domain | Before retention/destruction scheduler |
| `ES-OPEN-02` | Decimal `MB` vs binary `MiB` byte definition | Inspection / Payment / Completion validation |
| `ES-OPEN-03` | PDF parser selection & maintenance policy | Payment Proof & Completion Evidence only |
| `ES-OPEN-04` | Antivirus selection/version/update policy (ClamAV candidate) | Payment Proof & Completion Evidence only |
| `ES-OPEN-05` | Exact upload/download routes, multipart schemas, streaming & error codes | Slices 2–3 & Payment/Completion |
| `ES-OPEN-06` | Physical data model, FKs, cardinalities & history links for Payment/Completion | Payment Proof & Completion Evidence |
| `ES-OPEN-07` | Filesystem promotion & DB recovery-journal mechanics | Inspection / Payment / Completion |
| `ES-OPEN-08` | Device-reported audit Backend schema & endpoint | Mobile audit delivery |
| `ES-OPEN-09` | Device identity lineage proof & fork detection | Mobile identity/restore |
| `ES-OPEN-10` | `RoleSlug`-to-permission mapping (`OQ-07`/`BD-02`) | Policies & Administrative Recovery |
| `ES-OPEN-11` | Administrative Recovery proof & review payload schema | Administrative Recovery |
| `ES-OPEN-12` | Global `DD-06` status & `DD-07` local-only coursework disposition | Governance / Phase 3–7 |
| `ES-OPEN-13` | Cleanup start trigger replacing signed URL expiry (`24h` orphan staging) | Operational staging cleanup |
| `ES-OPEN-14` | Mobile local audit ledger backup/export expectations | Mobile local audit |
| `ES-OPEN-15` | Exact per-domain idempotency fingerprint inputs | Upload endpoint idempotency |

---

## 9. Future Implementation Verification Checklist (`NOT RUN` — Post-Authorization Only)

- [ ] Dedicated private Evidence disk configured with `'serve' => false` and `'throw' => true`; zero public routes/symlinks/direct URLs.
- [ ] Three separate domain namespaces & upload workflows; Payment/Completion never invoke `/finalize` or write `sync_receipts`.
- [ ] Authenticated Backend Streaming enforces auth, Policy, permission, parent link, tenant `client_id` fail-closed, and headers (`Cache-Control: private, no-store`, `X-Content-Type-Options: nosniff`, `Content-Disposition: attachment`).
- [ ] Byte-level validation (extension, MIME, magic bytes, size per `ES-OPEN-02`, SHA-256) and immutable canonical write verified for all domains.
- [ ] PDF parser + fail-closed local antivirus tested only for Payment Proof & Completion Evidence (Inspection rejects PDF & WebP).
- [ ] Binary access audit logs required metadata without binary bytes, PAT, credentials, or sensitive URLs.
- [ ] Canonical Evidence auto-deletion confirmed disabled until `ES-OPEN-01` schedules are approved.
- [ ] Mobile Verified-Sync-Gated Local Deletion, `Present`/`Deleted Locally` separation, verified restore + `24h` temp cleanup, separate device-reported audit store, and Administrative Recovery four-eyes flow verified in their respective phases.
- [ ] AI Privacy Firewall negative tests confirm zero client Evidence/derivatives reach any AI provider.

---

## 10. References

- [ADR-010](../07-decisions/ADR-010-local-evidence-storage-domain-separation-and-device-audit-recovery.md), [ADR-007 (Partially Superseded)](../07-decisions/ADR-007-evidence-storage-signed-upload-and-annotation-policy.md), [ADR-006](../07-decisions/ADR-006-offline-sync-finalization-and-conflict-recovery.md), [ADR-009](../07-decisions/ADR-009-canonical-backend-database-mysql-8-4-lts.md), [ADR-001](../07-decisions/ADR-001-kilo-gateway-free-router-policy.md)
- [API-CONTRACT.md](./API-CONTRACT.md), [DATABASE-DESIGN.md](./DATABASE-DESIGN.md), [DATA-DICTIONARY.md](./DATA-DICTIONARY.md), [MOBILE-OFFLINE-SYNC.md](./MOBILE-OFFLINE-SYNC.md), [SECURITY-AND-PRIVACY.md](../04-quality/SECURITY-AND-PRIVACY.md), [OPEN-QUESTIONS.md](../99-project-control/OPEN-QUESTIONS.md)

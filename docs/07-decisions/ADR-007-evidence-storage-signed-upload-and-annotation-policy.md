# ADR-007 — Evidence Storage, Signed Upload Integrity & Annotation Policy

- **ID:** `ADR-007` (`TD-10` & `evidence_annotations` policy — formalizes approved upload, storage, cleanup, quarantine, and annotation decisions)
- **Date:** `2026-12-21`
- **Forward Baseline Approval:** `Approved` (`TD-10`: `Approved for Forward Baseline`)
- **Formal Technical Decision:** **`Partially Superseded by [ADR-010](./ADR-010-local-evidence-storage-domain-separation-and-device-audit-recovery.md)` (`2026-12-23`, Coursework Scope Only)** *(historical `2026-12-21` record preserved verbatim below; S3-compatible storage, signed `GET`/`PUT` URLs, no-body signed `PUT` `/upload`, and signed-URL-expiry cleanup trigger are superseded for coursework scope; JPEG/PNG `25` MB, byte validation, SHA-256, immutability, `/finalize` verification, `evidence_annotations`, and AI Privacy Firewall remain preserved)*
- **Implementation Authorization:** **`Implementation Not Authorized`**
- **Verification Status:** `Not Yet Verified` *(no storage config, upload route, staging promotion, cleanup job, or annotation code implemented)*
- **Active Governance Addendum (`2026-12-24` — Does Not Alter Historical Body Below):** Access and conceptual `author_type` for **Manual Annotation Web Phase 4** (`technical_reviewer` only; conceptual `author_type = technical_reviewer`, not a physical DB enum/schema decision) are formalized in [ADR-010 §3.7](./ADR-010-local-evidence-storage-domain-separation-and-device-audit-recovery.md). Historical `ADR-007` text (§1–§3) remains preserved verbatim.

---

## 1. Context

Earlier SSOT drafts proposed multipart uploads directly to Laravel with `image/webp` allowed and placed `evidence_annotations` inconsistently across VS1 (traceability) and Phase 6 (UI plan) without a mobile sync contract. `BD-03` established strict signed URL upload, atomic promotion, storage cleanup boundaries, and clear Web/Mobile separation for manual annotations.

---

## 2. Decision

### 2.1 Signed URLs & Original Evidence File Policy
- **Signed URL TTL:** `GET Original Evidence` = **`5` minutes**; `PUT Original Evidence` = **`15` minutes**. Scoped strictly to the authorized object and operation; **never** logged in full or sent to any AI provider.
- **File Size:** Maximum **`25` MB per file**.
- **VS1 MIME Allowlist:** **JPEG** (`.jpg`, `.jpeg`, `image/jpeg`) and **PNG** (`.png`, `image/png`) **only** *(other formats including `image/webp` are excluded from VS1 Original Evidence; PDF supporting documents require a separate policy)*.
- **Mandatory Validation:** File extension, actual MIME type, file signature / magic bytes, byte size, and SHA-256 of original bytes.
- **Immutability:** Private storage only; **never** re-encoded or overwritten; original SHA-256 preserved.

### 2.2 Upload Authorization, Unique Staging & Atomic Promotion
- **`POST /api/v1/evidence/{clientUuid}/upload`:** **No request body.** Backend loads metadata (`client_uuid`, MIME, size, SHA-256, Session/WO links) from the previously accepted manifest, verifies authorization, and returns a signed `PUT` URL (`15` min). Re-requests reuse the same Evidence UUID and manifest; **no** new upload URL is issued when Evidence is already `Synced`; no duplicate Evidence record is created.
- **Unique Staging Object:** Every upload attempt targets a **unique private staging object** linked to the same Evidence UUID and manifest; older uploads cannot overwrite another attempt's staging object.
- **Atomic Promotion (First-Valid-Write-Wins):** Backend validates size, MIME, magic bytes, and SHA-256, then atomically promotes one valid object to canonical Original Evidence using appropriate locking and transaction boundaries. Subsequent attempts with **identical SHA-256** are duplicates; attempts with **different SHA-256** are rejected and recorded as integrity failures. Canonical Original Evidence cannot be overwritten via normal upload.
- **Verification at `/finalize`:** Final verification of all manifest Evidence happens during `/finalize` (**no** extra upload-confirmation endpoint in VS1). Evidence becomes `Synced` only after integrity validation passes.

### 2.3 Storage Cleanup & Private Quarantine
- **Orphan staging objects:** Cleaned **`24` hours after signed URL expiry**.
- **Failed verification quarantine:** Binary fails size, MIME, magic bytes, or SHA-256 → backend status **`Failed`** (not `Conflict`), placed in **private quarantine** for **maximum `7` days** (never becomes canonical Original Evidence). Mobile retains local Original Evidence intact.
- **Canonical Original Evidence:** Governed by official retention policy — **never** touched by staging or quarantine cleanup. Failure metadata and audit records follow separate retention policy.

### 2.4 Evidence Annotations (`evidence_annotations` — Option C)
- **Scope Separation:** Web Technical Reviewer uses manual annotations in **Phase 4**. Mobile Inspector does **not** create or sync annotations in **VS1** (deferred post-VS1, requiring its own sync contract and technical decision).
- **Immutability:** Saved annotations are **immutable**. Corrections create new/replacement annotations while preserving prior history. Unsaved drafts may be edited or cancelled. Permanent deletion of saved annotations via normal operations is prohibited.
- **Visibility (Internal Only):** Inspector and Technical Reviewer annotations are strictly **internal**. Clients have **no** direct access to `evidence_annotations`; approved client-facing information is delivered via official inspection reports/results only.
- **Identity:** `client_uuid` is **required and unique** for every annotation (generated by Web before save, or by Mobile offline in a future phase); retries reuse the same UUID; backend retains an internal primary key.
- **Future Mobile Sync (Post-VS1):** Separate sync operation outside `/finalize`. Annotation sync failure does **not** invalidate a finalized Inspection Session and does **not** alter Original Evidence lifecycle.

### 2.5 Mandatory Privacy Boundary (Unchanged)
- Original Evidence and **all derivatives** (`thumbnail`, `preview`, `compression`, `redaction`, `crop`, `transformed image`, or any traceable copy) must **never** be sent to any AI provider (free or paid, any purpose, no exceptions). AI Advisory Annotations must **never** be written into client `evidence_annotations` or associated with client `evidence_id`. AI never sets or changes `formal_severity`.

---

## 3. Rationale & Consequences

- Offloads binary transfers from PHP workers via short-lived signed `PUT` URLs, eliminates partial-overwrite races via unique staging + atomic promotion, clearly separates orphan staging (`24h`) from integrity-failure quarantine (`7d`), keeps VS1 lean by deferring mobile annotations, and preserves immutable auditability.
- Supersedes earlier SSOT text mentioning multipart Laravel uploads and `image/webp` in VS1.

---

## 4. Dependencies & Unresolved Details

- **Dependencies:** `ADR-006` (`/finalize` verification), `ADR-008` (envelopes/errors), `SECURITY-AND-PRIVACY.md` (AI Privacy Firewall).
- **Unresolved / Open Details:**
  - Physical database representation of `author_type` and any future annotation types beyond **Manual Annotation Web Phase 4** *(conceptual `author_type = technical_reviewer` ratified `2026-12-24`; see [ADR-010 §3.7](./ADR-010-local-evidence-storage-domain-separation-and-device-audit-recovery.md))*.
  - Web Phase 4 annotation workflow details.
  - Post-VS1 Mobile annotation API contract, payload, and endpoint.
  - Separate policy for PDF supporting documents.
  - Official canonical evidence retention policy (`DD-06`) and production S3-compatible provider setup (`DD-07`).

---

## 5. References

- [ADR-INDEX.md](./ADR-INDEX.md), [ADR-010 (Supersedes Conflicting Coursework Provisions)](./ADR-010-local-evidence-storage-domain-separation-and-device-audit-recovery.md), [ADR-006](./ADR-006-offline-sync-finalization-and-conflict-recovery.md), [ADR-008](./ADR-008-auth-token-invitation-and-api-envelope-policy.md)
- [EVIDENCE-STORAGE.md](../02-architecture/EVIDENCE-STORAGE.md), [API-CONTRACT.md](../02-architecture/API-CONTRACT.md), [SECURITY-AND-PRIVACY.md](../04-quality/SECURITY-AND-PRIVACY.md), [VISUAL-INTELLIGENCE.md](../02-architecture/VISUAL-INTELLIGENCE.md)

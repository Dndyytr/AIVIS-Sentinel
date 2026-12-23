# ADR-003 — Commercial Readiness Persistence (`commercial_readiness_verifications`)

- **ID:** `ADR-003` (`OQ-09` — option selection only)
- **Date:** `2026-12-20`
- **Forward Baseline Approval:** `Approved — Architecture Direction`
- **Formal Technical Decision:** `Approved` *(Decision B — `BD-03`, table choice; extended by ratified `OQ-09` business decisions `DP-01`–`DP-09` dated `2026-12-22`, see `§4.1` — SSOT `v1.37-R1` `APPLIED — PASS WITH QUALIFICATION` [`Q-APP-01`: EOL only, `2026-12-22`]; Independent Audit: `PASS WITH QUALIFICATION` [`0C/0H/1M/3L/3I`, `0` blocking])*
- **Implementation Authorization:** **`Implementation Not Authorized`**
- **Verification Status:** `Not Yet Verified` *(no migration, model, controller, action, or endpoint created)*

---

## 1. Context

Confirmed domain invariant **`INV-02`** requires **`Quotation = Accepted AND Commercial Readiness = Verified`** before a `Project` can be created. Three persistence options were evaluated in `DATABASE-DESIGN.md` §3.1: (1) attributes on `quotations`, (2) separate `commercial_readiness_verifications` table, and (3) unified `commercial_approvals` object.

---

## 2. Decision

1. Select **Option 2 — separate table `commercial_readiness_verifications`** for Commercial Readiness persistence.
2. Verification **history must be preserved** (append-only / non-destructive verification attempts).
3. **Verifier identity** and **verification timestamps** must remain traceable.
4. **Rejection history, re-verification attempts, and result changes must not be lost** by overwriting a single status attribute on the parent `quotations` entity.

---

## 3. Alternatives Evaluated

| Option | Summary | Putusan |
| :--- | :--- | :--- |
| **Option 1 — Attributes on `quotations`** | Store single status/verifier on `quotations`. | Rejected — overwrites rejection/re-verification history and couples verification lifecycle to Quotation. |
| **Option 2 — `commercial_readiness_verifications`** | Dedicated verification records per Quotation. | **Approved (`ADR-003`).** Preserves history, verifier attribution, timestamps, and extensibility. |
| **Option 3 — Unified `commercial_approvals`** | Merge readiness verification with Project-opening approval. | Rejected — risks duplicating/conflating approval concepts without source evidence. |

---

## 4. Ratified `OQ-09` Business Decisions & Remaining Open Questions

### 4.1 Ratified `OQ-09` Decisions (`DP-01`–`DP-09`, `2026-12-22` — `Implementation Not Authorized`)

Subsequent user ratification on **`2026-12-22`** resolved the `OQ-09` business decisions below without altering the `ADR-003` table selection or existing ratified controls (`Stage A3 Groups A–F`, `INV-02`, `INV-09`, `BR-113`, `BR-114`, `ADR-004`, `ADR-006`, `ADR-007`, `ADR-009`):

- **`DP-01` (Commercial Documents):** No universally mandatory `PO`, `DP`, or `SPK` is required for Commercial Readiness; document references may be recorded optionally. No DP percentage, SPK requirement, mandatory PO, or mandatory contract is assumed. Any future business-specific mandatory requirement requires a separate explicit decision.
- **`DP-02` (Storage — Initial Stage / VS1):** Commercial document tracking in the initial stage / VS1 uses **metadata and references only** — **no** commercial document or PDF upload. Upload is deferred until a separate storage/PDF policy is approved (`ADR-007 §4`). Commercial document records must **never** be mixed with field inspection `Original Evidence`; `ADR-007` restrictions and `DD-06` dependencies remain binding.
- **`DP-03` (Domain Separation):** Maintain strict separation between (1) **Commercial Readiness Verification** (`sales_account_officer` via `commercial_readiness.verify`), (2) **Quotation Internal Review / formal approval**, and (3) **Invoice and Payment execution** (`finance_officer`). Commercial Readiness Verification must **not** silently depend on `Payment = Verified` or DP clearance. Existing `INV-02`, `INV-09`, `BR-113`, `BR-114`, and role boundaries remain preserved.
- **`DP-04` (Quotation-to-Project Cardinality):** Business cardinality is **`1` `Quotation` → `0..1` `Project`**, and each `Project` references **exactly `1` `Quotation`** (`1:1`). Physical schema implication (no migration authorized): `projects.quotation_id` is `NOT NULL`, `UNIQUE`, `FK RESTRICT`, with `client_id` tenant consistency enforced. A `Project` may still contain multiple Assets, Inspection Plans, and Work Orders; splitting an award across multiple Projects requires separate Quotations. No pivot table or many-to-many model is introduced.
- **`DP-05` (Status Semantics — Resolves `CR-004` DB/API Status Semantic Conflict Only):** Primary aggregate Commercial Readiness status has **exactly two ratified values**: **`Pending Verification`** and **`Verified`**. **`Need Information`** is a **verification-attempt outcome**, **not** a primary aggregate status; persisted primary status and API status must **not** contradict each other. A missing/incomplete-document attempt may record `Need Information` while aggregate readiness stays `Pending Verification`. Do **not** silently add `Rejected`, `Superseded`, `Invalidated`, or other primary enum values. Keep aggregate readiness status, individual attempt outcome, `Quotation` status, `Quotation Internal Review` status, `Project` lifecycle status, and `Work Order` status distinct. *Note on `CR-004` scope:* this resolves the DB/API status semantic conflict **only**; the separate historical `UC-12` sequence-diagram representation defect (`Verified` branch drawn as a sibling branch rather than a post-resubmission verification loop) remains an **outstanding historical documentation/source correction** (image not modified or claimed repaired — `§4.2`).
- **`DP-06` (`Verified` Finality & Re-verification):** Once a `Project` is created, its associated Commercial Readiness `Verified` state is **locked**. Before `Project` creation, a new verification attempt may be opened **only** after rejection or missing/incomplete documentation. Material commercial or scope changes after Quotation acceptance require a **new `Quotation`**, not an in-place revision. No automatic TTL or unsupported re-verification triggers are introduced; every historical attempt remains append-only.
- **`DP-07a` (Active `Verified` & Append-Only History):** Every verification attempt remains historically preserved. At most **one effective `Verified` result** may exist per `Quotation` at a time. Prior verification records must **not** be overwritten or deleted when a later valid attempt supersedes them. The physical **MySQL `8.4` LTS** enforcement mechanism remains a separate technical design decision (`§4.2` — no PostgreSQL partial unique index syntax; do not lock generated keys, `UNIQUE` implementation, or locking design yet).
- **`DP-07b` (`SoD #2` Scope Extension — Not a Sixth SoD Rule):** For the **same `Quotation`**, neither the **original Quotation creator** nor **any user who edits/revises that Quotation** may act as its Commercial Readiness Verifier (`sales_account_officer` via `commercial_readiness.verify` — see [ACTORS-AND-PERMISSIONS.md](../01-product/ACTORS-AND-PERMISSIONS.md) `§2.2` and `§5`). Identity-based check (not role-based only); applies equally to multi-role internal users; enforced server-side on every relevant verification route; applies to the same `Quotation` only (does not block work on a different Quotation). Extends `SoD #2` only — does **not** weaken `Stage A3 SoD #2` and does **not** create a sixth SoD rule.
- **`DP-08` (Deferred Lifecycle Scope):** Full `Project` lifecycle, `Commercial Document` status lifecycle, and any separate Work Commencement Authorization lifecycle are deferred to **`OQ-06` / `BD-02`**. VS1 retains `Project` creation (`INV-02`) and the existing `Work Order` lifecycle without adding any `SPK` gate or commercial work-commencement status.
- **`DP-09` (Supporting `CR` Directions & Editorial Sync):** `CR-002` follows `BR-113` and the approved outbox pattern; `CR-003` avoids orphaned/pre-transaction file uploads (commercial document upload remains deferred; metadata-only applies to initial scope); `CR-018` requires missing-document and other relevant verification-attempt outcomes to be recorded consistently with `BR-114` and unified `audit_logs` (**without** inventing event action names, commercial event JSON schemas, or storage schemas here); `CR-021` is deferred to `OQ-06` / Phase 6; `CR-022` is deferred pending recovery of unreadable `UC-10` and Phase 6 design.

### 4.2 Remaining Open / Unresolved Questions (`OQ-09`)

Ratification of `DP-01`–`DP-09` closes the business-level choices above only. The following details remain **unresolved / open** and must **not** be assumed:

- Exact vocabulary for rejection / unsuccessful verification-attempt outcomes (beyond `Need Information` for missing/incomplete documentation) and exact attempt transition mechanics.
- Exact verification-attempt result schema and physical columns of `commercial_readiness_verifications`.
- Physical **MySQL `8.4` LTS** enforcement mechanism for the at-most-one-effective-`Verified` invariant (generated columns, `UNIQUE` design, locking strategy).
- Exact commercial audit event `action` names, commercial `context_json` event-family contract, and `schema_version` specification under unified `audit_logs` (`ADR-006`).
- Separate PDF / commercial document upload storage policy if uploads are reconsidered later (`ADR-007 §4`).
- Retention, archival, and anonymization policy (`DD-06` / `GAP-08`).
- Full `Project` lifecycle, `Commercial Document` status lifecycle, Work Commencement Authorization lifecycle (`OQ-06` / `BD-02`), `CR-021`, `CR-022`, and unreadable `UC-10` (`EG-01`–`EG-07`).
- **Historical `UC-12` diagram representation (`CR-004` non-semantic remainder):** `Verified` branch drawn as a sibling branch rather than a post-resubmission verification loop remains an **outstanding historical documentation/source correction** *(not a new business decision; historical `UC-12` image is unchanged and not claimed repaired)*.

---

## 5. References

- [ADR-INDEX.md](./ADR-INDEX.md)
- [DATABASE-DESIGN.md](../02-architecture/DATABASE-DESIGN.md)
- [DATA-DICTIONARY.md](../02-architecture/DATA-DICTIONARY.md)
- [OPEN-QUESTIONS.md](../99-project-control/OPEN-QUESTIONS.md)
- [BUSINESS-RULES.md](../01-product/BUSINESS-RULES.md) (`INV-02`)
- [ACTORS-AND-PERMISSIONS.md](../01-product/ACTORS-AND-PERMISSIONS.md) (`§2.2`, `§5` — `Stage A3 Group B`)

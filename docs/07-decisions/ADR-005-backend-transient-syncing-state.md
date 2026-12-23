# ADR-005 — Backend Transient `Syncing` State

- **ID:** `ADR-005` (`OQ-12` — state persistence model only)
- **Date:** `2026-12-20`
- **Forward Baseline Approval:** `Approved — Architecture Direction`
- **Formal Technical Decision:** `Approved` *(Decision D — `BD-03`, server state model only)*
- **Implementation Authorization:** **`Implementation Not Authorized`**
- **Verification Status:** `Not Yet Verified` *(no API, mobile code, backend code, or database schema changed)*

---

## 1. Context

Two options existed for `OQ-12`: (A) persist `Syncing` inside backend `evidence_upload_states`, or (B) treat `Syncing` strictly as a transient in-flight processing condition while persisting only durable receipt/verification states in backend storage. Persisting `Syncing` introduces stale/stuck states on worker crash or disconnect unless lease expiry and reaper jobs are maintained.

---

## 2. Decision

1. **`Syncing` is a transient status during backend processing — NOT a persistent status in `evidence_upload_states`.**
2. Persistent backend statuses retained for `evidence_upload_states` are:
   - **`Pending`**
   - **`Synced`**
   - **`Failed`**
   - **`Conflict`**
3. **`Local Only`** remains strictly a **mobile-side status** and must **never** be treated as a backend status.
4. **Inspection Session business status** (`In Progress` / `Submitted`) remains separate from Evidence synchronization status (`TD-12`).
5. **Finalization via `/finalize`** remains the sole official acknowledgment mechanism confirming that a session has been synchronized after all metadata, inspection results (`BR-111`), evidence manifest, and checksums are validated (`INV-04`).

---

## 3. Alternatives Evaluated

| Option | Summary | Putusan |
| :--- | :--- | :--- |
| **Option A — Persist `Syncing` in `evidence_upload_states`** | Store in-flight status in DB. | Rejected — creates stuck states on crash/OOM and requires lease/reaper complexity. |
| **Option B — Transient `Syncing` (durable states only)** | Persist only `Pending`, `Synced`, `Failed`, `Conflict`. | **Approved (`ADR-005`).** Eliminates phantom stuck states and simplifies reconciliation. |

---

## 4. Follow-Up Decisions & Preserved Open Questions (`OQ-12`)

Approval of transient `Syncing` closes the persistence choice only. Subsequent decisions in **[ADR-006](./ADR-006-offline-sync-finalization-and-conflict-recovery.md)** and **[ADR-009](./ADR-009-canonical-backend-database-mysql-8-4-lts.md)** *(superseding `ADR-002`)* address parts of the original open items below, **without closing all unresolved details** (`Implementation Not Authorized`, `Not Yet Verified`):

- Operational semantics of every transition — `/finalize` and Hybrid `Conflict` paths are documented in `ADR-006`; remaining transition/UI/disposition details stay **open**.
- Recovery process and exit transitions out of **`Conflict`** — approved Hybrid model and canonical codes are documented in `ADR-006`; reconciliation UI/workflow, post-reconciliation disposition, local mobile quarantine physical storage, and unproven conflict categories remain **open**.
- Retry and idempotency behavior details — baseline parameters and `idempotency_keys` retention are documented in `ADR-006`; retry cycle-reset semantics and other unratified edge cases remain **open**.
- Locking and concurrency control specifics — MySQL `8.4` LTS InnoDB baseline is documented in `ADR-009` and `ADR-006`; runtime verification on MySQL `8.4.3` remains **`NOT VERIFIED`**.
- Complete API contract for sync status and failure payloads — baseline sync endpoints are documented in `ADR-006` and [API-CONTRACT.md](../02-architecture/API-CONTRACT.md); unproven failure categories and separate specifications (e.g., `GET /api/v1/audit-logs` filters/response schema) remain **open**.

*Boundary:* Do **not** alter API routes, mobile code, backend code, or database schema under this ADR alone.

---

## 5. References

- [ADR-INDEX.md](./ADR-INDEX.md)
- [MOBILE-OFFLINE-SYNC.md](../02-architecture/MOBILE-OFFLINE-SYNC.md)
- [DATABASE-DESIGN.md](../02-architecture/DATABASE-DESIGN.md)
- [DATA-DICTIONARY.md](../02-architecture/DATA-DICTIONARY.md)
- [STATE-TRANSITIONS.md](../01-product/STATE-TRANSITIONS.md)
- [ADR-006](./ADR-006-offline-sync-finalization-and-conflict-recovery.md)
- [ADR-009](./ADR-009-canonical-backend-database-mysql-8-4-lts.md)
- [API-CONTRACT.md](../02-architecture/API-CONTRACT.md)
- [OPEN-QUESTIONS.md](../99-project-control/OPEN-QUESTIONS.md)

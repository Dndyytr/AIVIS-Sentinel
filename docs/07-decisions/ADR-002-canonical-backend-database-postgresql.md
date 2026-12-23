# ADR-002 — Canonical Backend Database Strategy (PostgreSQL 16+)

- **ID:** `ADR-002` (`TD-01`)
- **Date:** `2026-12-20`
- **Forward Baseline Approval:** `Approved — Architecture Direction` *(updated from `Recommended / Pending Decision`)*
- **Formal Technical Decision:** **`Superseded by [ADR-009](./ADR-009-canonical-backend-database-mysql-8-4-lts.md)`** *(formerly `Approved` on `2026-12-20`; retained strictly as historical record — MySQL `8.4` LTS is now the canonical backend engine)*
- **Implementation Authorization:** **`Implementation Not Authorized`**
- **Verification Status:** `Not Yet Verified` *(PostgreSQL local readiness, `pdo_pgsql` activation, and CI parity remain unverified separate work)*

> [!WARNING]
> **HISTORICAL RECORD — SUPERSEDED BY [ADR-009](./ADR-009-canonical-backend-database-mysql-8-4-lts.md) (`TD-01`):** PostgreSQL 16+ is no longer the active canonical backend database strategy. The content below is preserved unchanged for decision provenance and auditability. Active backend engine decisions now live in `ADR-009` (**MySQL 8.4 LTS**).

---

## 1. Context

AIVIS Web Backend acts as the **Server State Authority** for multi-user Staff/Client/Inspector operations, transactional gates (`INV-02`, `BR-111`, `BR-112`), concurrent Evidence uploads, and defense-in-depth Audit Trail protection (`BR-114`). Existing starter files use SQLite (`aivis-web/database/database.sqlite` and `:memory:` in `phpunit.xml`). Read-only environment verification (`2026-12-20`) observed `psql (PostgreSQL) 18.4` on `PATH`, while PHP 8.4 currently has `pdo_sqlite = yes`, `pdo_pgsql = no`, `pgsql = no`, `docker = False`, and `aivis-web/.github/workflows/tests.yml` runs PHP `8.3` without a PostgreSQL service container outside root `.github/`.

---

## 2. Decision

1. **PostgreSQL 16+** is the canonical database engine for **AIVIS Web Backend (Server State Authority)**.
2. **PostgreSQL 16+** is the target database for **final development, CI, staging, and production** environments.
3. **AIVIS Field Mobile (`aivis_mobile/`)** continues to use **Drift/SQLite** as its separate **Local State Authority** for offline-first operation (`TD-07`).
4. **SQLite on AIVIS Web Backend** may only be treated as a **temporary local transition** until PostgreSQL readiness is fulfilled — **not** as the final architectural target.

---

## 3. Alternatives Evaluated

| Alternative | Summary | Putusan |
| :--- | :--- | :--- |
| **SQLite for all backend environments** | Single file DB across dev/CI/prod. | Rejected — lacks per-role `GRANT`/`REVOKE` (`BR-114`), weaker concurrency locking, and engine limits under multi-user writes. |
| **PostgreSQL 16+ canonical backend (Dev final, CI, Staging, Prod)** | Full engine parity across backend environments while keeping mobile Drift/SQLite separate. | **Approved (`ADR-002`).** Strong constraints, `JSONB`, row-level locking, and DB-layer role separation (`BR-114`). |
| **Permanent SQLite dev + PostgreSQL staging/prod** | Dual-dialect backend permanently. | Rejected as final target — creates ongoing SQL/constraint/locking drift risk. |

---

## 4. Consequences & Preserved Open Items

- **Boundaries (Not Authorized by This ADR):** Do **not** alter `config/database.php`, `.env`, migrations, PHP extensions, local databases, or GitHub Actions / CI workflows under this decision alone.
- **Separate Unverified / Open Work:**
  - Local PostgreSQL runtime/server readiness (presence of `psql` client binary does **not** establish that a PostgreSQL server is ready).
  - Enabling `pdo_pgsql` (and `pgsql` if required) in PHP 8.4.
  - CI consolidation to root `.github/workflows/`, PostgreSQL service container setup, and PHP `8.3` vs `8.4.26` alignment (`DD-07` / `OQ-15`).
  - Hosting / managed PostgreSQL provisioning strategy for staging/production (`DD-07`).

---

## 5. References

- [ADR-INDEX.md](./ADR-INDEX.md)
- [DATABASE-DESIGN.md](../02-architecture/DATABASE-DESIGN.md)
- [MOBILE-OFFLINE-SYNC.md](../02-architecture/MOBILE-OFFLINE-SYNC.md)
- [IMPLEMENTATION-ROADMAP.md](../06-delivery/IMPLEMENTATION-ROADMAP.md)
- [OPEN-QUESTIONS.md](../99-project-control/OPEN-QUESTIONS.md)

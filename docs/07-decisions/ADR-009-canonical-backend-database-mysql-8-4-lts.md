# ADR-009 — Canonical Backend Database Strategy (MySQL 8.4 LTS)

- **ID:** `ADR-009` (`TD-01` — supersedes `ADR-002`)
- **Date:** `2026-12-21` *(SSOT documentation applied to repository via `v1.36.1`)*
- **Supersedes:** [ADR-002](./ADR-002-canonical-backend-database-postgresql.md) *(PostgreSQL 16+ canonical backend strategy retained as historical record)*
- **Forward Baseline Approval:** `Approved — Architecture Direction` (`TD-01` ratified by user)
- **Formal Technical Decision:** `Approved` *(user-approved decision superseding `ADR-002`)*
- **SSOT Documentation Status:** `Applied` *(synchronized via `v1.36.1`)*
- **Implementation Authorization:** **`Implementation Not Authorized`**
- **Verification Status:** `Not Yet Verified` *(local `PATH` points to XAMPP MariaDB `10.4.32`; Laragon `mysql-8.4.3-winx64` binary exists but server status is unverified; CI lacks MySQL `8.4` service container)*

---

## 1. Context

`ADR-002` (`2026-12-20`) initially designated PostgreSQL 16+ as the canonical backend engine for AIVIS Web Backend. Following subsequent architecture and local environment review (`v1.35`, `2026-12-21`), the project owner ratified **MySQL 8.4 LTS** as the canonical backend database engine, replacing PostgreSQL 16+.

Read-only environment inspection (`2026-12-21`) observed:
- `php -v`: PHP `8.4.26` with **`pdo_mysql`** and **`mysqli`** enabled (`pdo_pgsql` disabled).
- `Get-Command mysql`: resolves to `C:\xampp\mysql\bin\mysql.exe` (**MariaDB `10.4.32`**), which lacks MySQL `8.4` multi-valued JSON indexes and native binary `JSON` parity.
- `C:\laragon\bin\mysql\mysql-8.4.3-winx64`: present on disk (server runtime status **`NOT VERIFIED`**).
- `aivis-web/config/database.php`: defaults to `sqlite` (`mysql` connection uses `utf8mb4_unicode_ci`, `engine => null`).
- `aivis-web/phpunit.xml`: runs tests against `sqlite :memory:`.
- `aivis-web/.github/workflows/tests.yml`: runs PHP `8.3` without a MySQL `8.4` service container and resides outside root `.github/`.

---

## 2. Decision

1. **MySQL 8.4 LTS** (InnoDB storage engine) is the canonical database engine for **AIVIS Web Backend (Server State Authority)**, **superseding `ADR-002` (PostgreSQL 16+)**.
2. **MySQL 8.4 LTS** is the target database for **final development, CI, staging, and production** environments.
3. **AIVIS Field Mobile (`aivis_mobile/`)** continues to use **Drift/SQLite** as its separate **Local State Authority** for offline-first operation (`TD-07`).
4. **SQLite on AIVIS Web Backend** may only be treated as a **temporary local transition** until MySQL `8.4` LTS readiness is verified — **not** as the final architectural target.
5. **Transaction & Locking Baseline (`GAP-06`):**
   - InnoDB transaction isolation remains **`REPEATABLE READ`** (no global isolation level change).
   - Use `SELECT ... FOR UPDATE` / Laravel `lockForUpdate()` for concurrent locking paths (e.g., `/finalize`).
   - Use bounded retry (**maximum `3` attempts**) for eligible deadlocks (`1213`) or lock wait timeouts (`1205`), re-executing the full rolled-back transaction atomically without repeating external side effects.
6. **JSON & Indexing Baseline (`GAP-02`, `GAP-04`, `GAP-05`):**
   - Use native MySQL `JSON` (not PostgreSQL `JSONB`) for `audit_logs.context_json`; application-layer validation keyed by **`action` and `schema_version`** is mandatory before `INSERT`.
   - `D5.5` and `OQ-11` use distinct payload families within `context_json`; specific JSON Schema contracts per event family remain **`OPEN`**.
   - `CHECK (JSON_SCHEMA_VALID(...))` remains a **`PROPOSED`** database-layer mechanism requiring compatibility testing on MySQL `8.4.3` (not claimed implementation-ready). Readers must remain compatible with historical payloads under the versioning policy.
   - Use `VIRTUAL` generated columns + B-Tree indexes for scalar JSON query paths (`conflict_code`, `inspection_session_uuid`, `permission_used`) and a **multi-valued index** for `evidence_uuids` — **all pending runtime verification on MySQL `8.4.3`** (`NOT VERIFIED`). *(Proposed/illustrative expression: `CAST(context_json->'$.evidence_uuids' AS CHAR(36) ARRAY)` — **not** unconditionally executable DDL while final collation remains **`OPEN / Pending Decision`**; actual DDL compatibility is **`NOT VERIFIED`**.)*
   - **Multi-Valued Index Character Set & Collation Constraint (MySQL `8.4` Reference Manual: `create-index.html`, `cast-functions.html`, `case-sensitivity.html`):** character-array multi-valued indexes support **only** two combinations: (a) **`binary`** character set with **`binary`** collation, or (b) **`utf8mb4`** character set with **`utf8mb4_0900_as_cs`** collation. **Important `BINARY` Cast Qualification (`create-index.html`):** the listed `binary`/`binary` character-set/collation entry must **not** be interpreted as validation that `CAST(... AS BINARY ARRAY)` is supported — the manual separately states that multi-valued indexes cannot be defined on data cast as **`BINARY`** (exceptions to `CAST()` target types are `BINARY`, `JSON`, and `YEAR`); do **not** assume the `binary` combination is a usable implementation route for the proposed `evidence_uuids` expression. `CAST(... AS CHAR(...))` without explicit charset information inherits the connection character set/collation; MySQL's default **`utf8mb4` / `utf8mb4_0900_ai_ci`** is **not** one of the two supported combinations. A `COLLATE` clause may be applied to a `CAST` result, but final index DDL syntax and compatibility must be validated on actual MySQL `8.4.3` rather than assumed. **Canonical lowercase UUID requirement is preserved**; **final collation choice remains `OPEN / Pending Decision`** — neither `binary`, `utf8mb4_0900_as_cs`, nor any other collation is selected here.
   - **Multi-Valued Index Query Operators (MySQL `8.4` Reference Manual: `dev.mysql.com/doc/refman/8.4/en/create-index.html`, `json-search-functions.html`):** InnoDB optimizer eligibility is restricted to supported predicate forms — **`MEMBER OF()`** (single scalar element membership), **`JSON_CONTAINS()`** (all candidate elements contained — logical AND semantics), and **`JSON_OVERLAPS()`** (any shared element — logical OR semantics). These operators are **not** interchangeable semantically, and arbitrary JSON queries do **not** automatically use the index; expression form, data type, and collation must match the index definition. Index creation and optimizer usage require separate validation on the actual MySQL `8.4.3` server (no runtime verification or successful `EXPLAIN` is claimed).
   - **MySQL `8.4` Multi-Valued Index Constraints:** one multi-valued key part per index; no `ASC`/`DESC` ordering or primary key; cannot act as a covering index; empty arrays (`[]`) produce no index records; JSON `null` elements inside an indexed array are rejected; per-record key volume is bounded by undo log page space (`~65,221` bytes). MariaDB `10.4.32` (current `PATH`) and SQLite do **not** support MySQL `8.4` multi-valued indexes.
   - Avoid relying on transactional DDL (MySQL DDL issues implicit `COMMIT`).
7. **Append-Only Privilege Separation (`BR-114`):**
   - Separate **`aivis_runtime`** (`SELECT`, `INSERT` only on `audit_logs`; no `UPDATE`/`DELETE`/`DROP`/`TRUNCATE`/`TRIGGER`) from **`aivis_migrator`** (DDL/deploy only).
   - `BEFORE UPDATE`/`BEFORE DELETE` triggers are **not required** in the baseline; DB privileges remain primary enforcement.

---

## 3. Alternatives Evaluated

| Alternative | Summary | Putusan |
| :--- | :--- | :--- |
| **Keep PostgreSQL 16+ (`ADR-002`)** | Maintain earlier PostgreSQL decision. | **Superseded by `ADR-009`** — owner ratified MySQL `8.4` LTS aligned with local PHP `pdo_mysql` and Laragon MySQL `8.4.3` toolchain availability. |
| **MariaDB `10.4.32` (XAMPP)** | Use current `PATH` binary. | Rejected — lacks MySQL `8.4` native binary `JSON`, `JSON_SCHEMA_VALID()`, and multi-valued JSON index support. |
| **SQLite for all backend environments** | Single file DB across dev/CI/prod. | Rejected — lacks per-account `GRANT`/`REVOKE` (`BR-114`), InnoDB row locking, and multi-user concurrency guarantees. |
| **MySQL 8.4 LTS canonical backend (Dev final, CI, Staging, Prod)** | Engine parity across backend environments while keeping mobile Drift/SQLite separate. | **Approved (`ADR-009`).** Native `JSON`, InnoDB `FOR UPDATE`, `CHECK (JSON_SCHEMA_VALID(...))` *(proposed pending test)*, multi-valued index, and privilege separation (`BR-114`). |

---

## 4. Consequences & Preserved Open Items / Blockers

- **Boundaries (Not Authorized by This ADR):** Do **not** alter `PATH`, `.env`, `config/database.php`, `phpunit.xml`, migrations, PHP extensions, local databases, or GitHub Actions / CI workflows under this decision alone.
- **Readiness Blockers (Separate Unverified Work):**
  - Resolving local `PATH` collision (`C:\xampp\mysql\bin\mysql.exe` MariaDB `10.4.32` vs `C:\laragon\bin\mysql\mysql-8.4.3-winx64`).
  - Verifying local MySQL `8.4.3` server runtime readiness and testing `VIRTUAL` generated columns, multi-valued index, and `JSON_SCHEMA_VALID()` compatibility (`EXPLAIN` / runtime tests).
  - Finalizing specific JSON Schema contracts per event family (`D5.5`, `OQ-11`, etc. — **`OPEN`**).
  - CI consolidation to root `.github/workflows/`, adding a MySQL `8.4` service container, and PHP `8.3` vs `8.4.26` alignment (`DD-07` / `OQ-15`).
  - Finalizing `clients.id` physical type, exact MySQL collation selection, physical types for `ip_address`/`user_agent` (`PROPOSED`), and `aivis-web/config/database.php` `engine => 'InnoDB'` alignment (deferred until implementation authorization).
  - Hosting / managed MySQL `8.4` LTS provisioning strategy for staging/production (`DD-07`).

---

## 5. References

- [ADR-INDEX.md](./ADR-INDEX.md)
- [ADR-002 (Superseded Historical Record)](./ADR-002-canonical-backend-database-postgresql.md)
- [ADR-006](./ADR-006-offline-sync-finalization-and-conflict-recovery.md)
- [DATABASE-DESIGN.md](../02-architecture/DATABASE-DESIGN.md)
- [DATA-DICTIONARY.md](../02-architecture/DATA-DICTIONARY.md)
- [API-CONTRACT.md](../02-architecture/API-CONTRACT.md)
- [MOBILE-OFFLINE-SYNC.md](../02-architecture/MOBILE-OFFLINE-SYNC.md)
- [ENVIRONMENT-SETUP.md](../03-engineering/ENVIRONMENT-SETUP.md)
- [IMPLEMENTATION-ROADMAP.md](../06-delivery/IMPLEMENTATION-ROADMAP.md)
- [OPEN-QUESTIONS.md](../99-project-control/OPEN-QUESTIONS.md)

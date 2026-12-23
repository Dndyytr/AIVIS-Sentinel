# Database Design — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Desain skema relasional **AIVIS Web — Server State Authority (Database Backend)**, ERD konseptual, aturan integritas & immutability, opsi model `Commercial Readiness`, serta pertahanan berlapis Audit Trail (`BR-114`).
> **Catatan Otoritas Data:** Dokumen ini memodelkan **Database Backend (Server State Authority)**. Database lokal **AIVIS Field (Drift/SQLite — Local State Authority)** adalah penyimpanan terpisah di perangkat mobile yang dijelaskan di [MOBILE-OFFLINE-SYNC.md](./MOBILE-OFFLINE-SYNC.md).
> **Batas Keputusan:** Arah arsitektur **`TD-01` ([ADR-009](../07-decisions/ADR-009-canonical-backend-database-mysql-8-4-lts.md) — MySQL `8.4` LTS, menggantikan [ADR-002](../07-decisions/ADR-002-canonical-backend-database-postgresql.md))**, pilihan opsi **`OQ-09` ([ADR-003](../07-decisions/ADR-003-commercial-readiness-verifications-table.md))**, arah kebijakan **`OQ-11` ([ADR-004](../07-decisions/ADR-004-account-deactivation-and-restrictive-fk.md))**, model state **`OQ-12` ([ADR-005](../07-decisions/ADR-005-backend-transient-syncing-state.md))**, serta unified **`audit_logs`** & `GAP-01`–`GAP-07` (**[ADR-006](../07-decisions/ADR-006-offline-sync-finalization-and-conflict-recovery.md)**) telah disetujui secara arah desain. **`Implementation Authorization: Implementation Not Authorized`** (`Not Yet Verified`) — database lokal SQLite existing tidak diubah dan migration belum dibuat.

---

## 1. Strategi Database Engine (`TD-01` / [ADR-009](../07-decisions/ADR-009-canonical-backend-database-mysql-8-4-lts.md) — `Approved`, Supersedes `ADR-002`; `Implementation Not Authorized`, `Not Yet Verified`)

| Lingkungan | Keputusan / Kondisi Aktual | Status |
| :--- | :--- | :--- |
| **Canonical Target Backend (Dev Final, CI, Staging, Production)** | **MySQL 8.4 LTS (InnoDB)** — native `JSON`, `CHECK (JSON_SCHEMA_VALID(...))` *(usulan `PROPOSED`, belum diuji)*, multi-valued JSON index, InnoDB row-level locking (`REPEATABLE READ`), serta pemisahan akun DB `aivis_runtime` vs `aivis_migrator` (`BR-114`) | `Approved` (`ADR-009`, menggantikan `ADR-002`) / `Implementation Not Authorized` / `Not Yet Verified` |
| **Lokal Saat Ini (Transisi Sementara)** | SQLite (`aivis-web/database/database.sqlite` + PHPUnit `:memory:`) — **hanya solusi transisi lokal**, bukan target arsitektur final | `[Verified]` (existing starter; PHP `8.4.26` memiliki `pdo_mysql`/`mysqli`; `PATH` lokal masih MariaDB `10.4.32`; Laragon `mysql-8.4.3-winx64` & CI MySQL `8.4` belum diverifikasi) |
| **AIVIS Field Mobile (`aivis_mobile/`)** | Drift/SQLite sebagai *Local State Authority* terpisah (`TD-07`) | `Approved for Forward Baseline` |

---

## 2. ERD Konseptual — Server State Authority (Backend) `[Proposed]`

```mermaid
erDiagram
    CLIENTS ||--o{ USERS : "memiliki akun client"
    USERS ||--o{ USER_ROLES : "memiliki role internal atau client"
    USERS ||--o{ MOBILE_AUTH_CHALLENGES : "memiliki challenge autentikasi mobile"
    CLIENTS ||--o{ INSPECTION_REQUESTS : mengajukan
    INSPECTION_REQUESTS ||--o{ QUOTATIONS : menghasilkan
    QUOTATIONS ||--o| COMMERCIAL_APPROVAL_GATE : "dievaluasi pada BD-03 (Accepted + Commercial Readiness Verified)"
    COMMERCIAL_APPROVAL_GATE ||--o| PROJECTS : mengizinkan_pembuatan
    CLIENTS ||--o{ ASSETS : memiliki
    PROJECTS ||--o{ PROJECT_ASSETS : mencakup
    ASSETS ||--o{ PROJECT_ASSETS : ditugaskan
    PROJECTS ||--o{ INSPECTION_PLANS : mendefinisikan
    INSPECTION_PLANS ||--o{ INSPECTION_POINTS : memuat
    INSPECTION_PLANS ||--o{ WORK_ORDERS : menjadwalkan
    WORK_ORDERS ||--o{ INSPECTION_SESSIONS : dijalankan_oleh
    INSPECTION_SESSIONS ||--o{ INSPECTION_POINT_RESULTS : merekam
    INSPECTION_POINT_RESULTS ||--o{ RESULT_REVISIONS : "riwayat revisi (BR-112)"
    INSPECTION_SESSIONS ||--o{ EVIDENCE : menangkap
    EVIDENCE ||--|| EVIDENCE_UPLOAD_STATES : "Server SSOT status penerimaan file"
    EVIDENCE_UPLOAD_STATES ||--o{ EVIDENCE_UPLOAD_ATTEMPTS : "riwayat attempt diterima server"
    EVIDENCE ||--o{ EVIDENCE_ANNOTATIONS : "anotasi manual Inspector/Reviewer (terpisah)"
    TEST_EVALUATION_FIXTURES ||--o{ AI_PRELIMINARY_ANALYSES : "evaluasi uji advisory-only [Proposed]"
    AI_PRELIMINARY_ANALYSES ||--o{ AI_EVALUATION_ANNOTATIONS : "menghasilkan anotasi uji opsional [Proposed]"
    TEST_EVALUATION_FIXTURES |o--o{ AI_EVALUATION_ANNOTATIONS : "referensi fixture uji opsional [Proposed - Pending Decision]"
    INSPECTION_POINT_RESULTS ||--o{ FINDINGS : menimbulkan
    FINDINGS ||--o{ TECHNICAL_REVIEWS : "konfirmasi & severity resmi"
    FINDINGS ||--o{ REINSPECTION_REQUESTS : "original_finding_id (immutable)"
    REINSPECTION_REQUESTS ||--o| WORK_ORDERS : "menghasilkan WO baru"
    REINSPECTION_REQUESTS ||--o| INSPECTION_SESSIONS : "tautan sesi baru"
    PROJECTS ||--o| INSPECTION_REPORTS : "1 main final report (INV-07)"
    INSPECTION_REPORTS ||--o{ REPORT_VERSIONS : "versi revisi (INV-08)"
    PROJECTS ||--o{ INVOICES : menagih
    INVOICES ||--o{ PAYMENTS : melunasi
    INSPECTION_SESSIONS ||--o| SYNC_RECEIPTS : "strict 1:1 official final ack (ADR-006)"
    USERS |o--o{ AUDIT_LOGS : "actor_user_id (nullable FK RESTRICT, BR-114)"
    USERS |o--o{ AUDIT_LOGS : "target_user_id (nullable FK RESTRICT, OQ-11)"
```

> [!NOTE]
> **Batas Pemisahan Logis `[Proposed]` vs. Batas Isolasi Fisik `[Pending Decision]` — Isolated AI Evaluation Domain:**
> - **Batas pemisahan logis `[Proposed]`:** Entitas konseptual `TEST_EVALUATION_FIXTURES`, `AI_PRELIMINARY_ANALYSES`, dan `AI_EVALUATION_ANNOTATIONS` *(opsional)* dimodelkan terpisah pada tingkat domain/skema logis tanpa memiliki relasi domain maupun FK ke `EVIDENCE`, `FINDINGS`, atau Original Evidence klien (`ADR-001`).
> - **Batas isolasi fisik `[Pending Decision]`:** Belum ditentukan apakah penyimpanan fisiknya akan menggunakan database terpisah, schema terpisah, storage terpisah, atau mekanisme isolasi fisik lainnya. Definisi fisik ketiga entitas tersebut belum final, **isolasi fisik belum diklaim diterapkan**, dan belum ada migration, model, maupun class di repository.
> - **Redundansi Referensi Anotasi Uji (`[Pending Decision]`):** Kebutuhan mempertahankan `test_fixture_id` secara langsung pada `AI_EVALUATION_ANNOTATIONS` di samping `ai_preliminary_analysis_id` *(FK konseptual ke `AI_PRELIMINARY_ANALYSES`)* masih `[Pending Decision]` sampai desain fisik Phase 4 ditetapkan.

> [!NOTE]
> **Batas Representasi ERD Konseptual (`F-04` Clarification — `v1.32`; Bukan Skema Fisik Final):**
> - ERD di atas adalah **representasi konseptual** *Server State Authority*, bukan skema database fisik final dan belum mencakup seluruh entitas/tabel.
> - **`COMMERCIAL_APPROVAL_GATE`** merupakan *logical business boundary* (`INV-02`), **bukan** nama tabel fisik yang disetujui. Tabel **`commercial_readiness_verifications`** (`ADR-003`) dan keputusan bisnis `OQ-09` (`DP-01`–`DP-09`, `2026-12-22`, termasuk `1:1` `Quotation → 0..1 Project` dan `Pending Verification`/`Verified`) dirangkum pada **`§3.1`**; detail teknis fisik MySQL `8.4`, vocab penolakan, skema audit komersial, & kebijakan PDF tetap terbuka.
> - Representasi Client/tenant menggunakan tenant key aktif **`client_id`** sesuai baseline (`§3.1A`).
> - Multi-role internal, `5` permission workflow, serta entitas/enum Master Data (termasuk `Site`/`SiteStatus`) harus dibaca sebagai model otorisasi dan kosakata domain konseptual pada **`§3.1A`** — **tidak** otomatis berarti tabel, relasi, FK, atau constraint fisik baru telah disetujui. Detail yang belum final mengikuti bagian terkait dan daftar open decisions (`OQ-09`, `OQ-11`).
- **Klarifikasi Relasi `USERS` → `AUDIT_LOGS` (`F-AUD-09`):** Kedua relasi terpisah di atas (`|o--o{` = nol-atau-satu `USERS` ke nol-atau-banyak `AUDIT_LOGS`) mewakili dua kolom FK berbeda yang sama-sama **nullable** dengan **`ON DELETE RESTRICT`**: `audit_logs.actor_user_id` (aktor pencatat) dan `audit_logs.target_user_id` (referensi FK historis otoritatif untuk event `OQ-11`, lihat **`§3.5`** & [DATA-DICTIONARY.md](./DATA-DICTIONARY.md)). Karena tipe fisik **`clients.id`** masih **`OPEN`** (`BIGINT` vs `UUID`), tidak ditambahkan tipe FK atau garis relasi `CLIENTS -> AUDIT_LOGS` fisik baru pada ERD ini.

---

## 3. Keputusan Desain Skema Kritis

### 3.1 Model Penyimpanan `Commercial Readiness` (`OQ-09` / [ADR-003](../07-decisions/ADR-003-commercial-readiness-verifications-table.md) — Pilihan Tabel `Approved`; `DP-01`–`DP-09` Diratifikasi `2026-12-22`; Detail Teknis Terbuka; `Implementation Not Authorized`)
- **Business Invariant `[Confirmed]` (`INV-02`):** `Project` hanya dapat dibuat jika `Quotation = Accepted` **AND** `Commercial Readiness = Verified`.
- **Keputusan Disetujui (`ADR-003`, `2026-12-20`):** Memilih **Opsi 2 — tabel terpisah `commercial_readiness_verifications`** (append-only, histori penolakan/re-verifikasi tidak ditimpa; Opsi 1 dan Opsi 3 ditolak).
- **Verifier Mapping & `SoD #2` (`Stage A3 Group B & F` + `DP-07b`):** dijalankan oleh `sales_account_officer` yang ditunjuk melalui `commercial_readiness.verify` (bukan Role Enum baru); untuk `Quotation` yang sama, baik pembuat awal maupun editor/perevisi dilarang menjadi verifier (identitas user, server-side, multi-role tetap tunduk, bukan aturan SoD ke-6).
- **Keputusan Bisnis Diratifikasi (`DP-01`–`DP-09`, `2026-12-22` — lihat `ADR-003 §4.1`):**
  - **Dokumen & Storage (`DP-01`, `DP-02`, `DP-03`):** tanpa `PO`/`DP`/`SPK` wajib baku; metadata/referensi opsional saja pada tahap awal/VS1 (tanpa upload PDF; dilarang mencampur dengan `Original Evidence` lapangan); terpisah tegas dari `Quotation Internal Review` dan `Invoice`/`Payment` (`BP-07`).
  - **Kardinalitas `1:1` (`DP-04`):** `1` `Quotation` → `0..1` `Project`; setiap `Project` merujuk tepat `1` `Quotation` (**implikasi fisik — belum dimigrasikan:** `projects.quotation_id` `NOT NULL`, **`UNIQUE`**, `FK RESTRICT`, konsistensi `client_id`, tanpa tabel pivot).
  - **Status & Append-Only (`DP-05`, `DP-06`, `DP-07a`):** status utama tepat **`Pending Verification`** \| **`Verified`** (`Need Information` = hasil attempt verifikasi, bukan status utama — menyelesaikan konflik semantik DB/API `CR-004`; koreksi loop diagram historis `UC-12` tetap terbuka sebagai dokumentasi sumber). Terkunci pasca-`Project`; re-verifikasi pra-`Project` hanya pasca penolakan/dokumen kurang; perubahan material pasca-`Accepted` butuh `Quotation` baru; maks. **`1` `Verified` efektif** per `Quotation` tanpa menimpa histori.
  - **Arah `CR` (`DP-09`):** `CR-002` (outbox notif `BR-113`), `CR-003` (hindari upload pre-txn yatim; upload ditunda), `CR-018` (catatan attempt relevan wajib selaras `BR-114` & unified `audit_logs` tanpa mengarang nama `action`/skema JSON).
- **Detail Teknis & Source Gap yang Tetap Terbuka (`OQ-09` / `ADR-003 §4.2`):** mekanisme fisik **MySQL `8.4` LTS** untuk menegakkan maks. `1` `Verified` efektif (**jangan** memakai sintaks *partial unique index* PostgreSQL; generated column/`UNIQUE`/strategi locking belum dipilih final), vocabulary eksak penolakan/attempt gagal, skema kolom fisik attempt, kontrak `action` & `context_json` audit komersial (`ADR-006`), kebijakan PDF (`ADR-007 §4`), retensi `DD-06`, lifecycle `DP-08` (`OQ-06`/`BD-02`), serta koreksi loop diagram historis `UC-12` (`CR-004` non-semantik).

### 3.1A Tenant Key, `RoleSlug`, Function Permissions, Exclusivity, & Enum Forward Baseline (`Stage A3`, `2026-12-21`; `Implementation Not Authorized`)
- **Tenant Key Aktif (`Group A3`):** tetap **`client_id`** (bukan `client_company_id`) dengan isolasi *fail-closed* `Rule #20` pada seluruh akses Client Portal (`null`/tak terverifikasi → tolak atau hasil kosong).
- **Role Enum (`8` `RoleSlug` verbatim `Group A1`) & Function Permissions (`Group B`):** `7` role internal (`system_administrator`, `sales_account_officer`, `project_coordinator`, `field_inspector`, `technical_reviewer`, `quality_approver`, `finance_officer`) + `1` eksternal (`client_representative`); `5` permission workflow (`commercial_readiness.verify`, `report.prepare`, `report.review`, `report.approve`, `report.issue`) tanpa slug Role Enum baru. *(Tanpa menetapkan tabel permission fisik baru sebelum keputusan desain fisik.)*
- **Account Exclusivity (`Group C`):** larangan server-side menggabungkan `client_representative` dengan salah satu dari `7` role internal pada satu user. Multi-role internal diperbolehkan tetapi tetap tunduk pada `5` aturan SoD berbasis identitas user (`Group F`).
- **Master Data Enums (`Group A2`) & Domain Vocabulary (`Group D & E`):** `AssetConditionStatus` (`not_inspected`, `good`, `fair`, `poor`, `critical`), `AssetType` (`storage_tank`, `steel_structure`, `external_piping`, `industrial_platform`, `metal_stair_and_handrail`, `other`), `ClientCompanyStatus` (`active`, `inactive`, `suspended`), `SiteStatus` (`active`, `inactive`, `decommissioned`); `exception_status` (`Pending Review`, `Accepted`, `Rejected`, `Resolved` — terpisah dari `result_outcome` & `exception_reason`); dan `formal_severity` (`Low`, `Medium`, `High`, `Critical` — eksklusif `Technical Reviewer`, AI dilarang). Seluruh skema fisik/migration tetap belum diotorisasi dan selaras dengan `ADR-003`–`ADR-009` (`ADR-002` berstatus *Superseded by `ADR-009`*; `ADR-001` khusus developer agent).

### 3.2 Server SSOT Status Upload Evidence (`TD-11` / [ADR-006](../07-decisions/ADR-006-offline-sync-finalization-and-conflict-recovery.md) & `OQ-12` / [ADR-005](../07-decisions/ADR-005-backend-transient-syncing-state.md) — `Approved`; `Implementation Not Authorized`)
Untuk menghindari duplikasi status upload terkini sekaligus menjaga immutability tabel `evidence`:
- **`evidence`**: Hanya menyimpan identitas file (`client_uuid`, `inspection_session_id`, `inspection_point_id`), metadata akuisisi (`source_type`, `captured_at`, `mime_type`, `byte_size`), lokasi private vault (`storage_disk`, `storage_path`), dan `sha256_checksum`.
- **`evidence_upload_states`** (`1:1` dengan `evidence`): Satu-satunya **Server SSOT** atas status penerimaan & verifikasi file di server — status persisten: **`Pending` | `Synced` | `Failed` | `Conflict`**. Sesuai **`ADR-005`**, **`Syncing` adalah status transien** selama proses backend berjalan (bukan status persisten). **Tidak pernah menyimpan `Local Only`** (status tersebut khusus Mobile). Penanda lokal Mobile (`Resolved / Server Acknowledged`, Local Conflict Quarantine) dan kategori tindakan rekonsiliasi (`RETAIN_LOCAL_QUARANTINE`, `AUTHORIZE_REVISION`, `REJECT_LOCAL_SUBMISSION`) **bukan** status baru pada tabel ini (`ADR-006`).
- **`evidence_upload_attempts`** (`1:N`): Menyimpan riwayat setiap percobaan upload yang benar-benar diterima server (`attempt_number`, `idempotency_key`, `http_status`, `error_message`, `received_at`).
- **`sync_receipts`** (**strict `1:1`** — `INSPECTION_SESSIONS ||--o| SYNC_RECEIPTS`, `ADR-006`): Satu-satunya record otoritatif (Server SSOT) untuk official Backend acknowledgment agregat Session (`final_sync_status = Synced`, `server_ack_at`) dari `POST /api/v1/sync/sessions/{clientUuid}/finalize` (`UNIQUE inspection_session_id`). Gagal finalisasi tidak membuat receipt; idempotent replay tidak membuat receipt kedua. **Tidak membuat `session_finalize_attempts` di VS1** (failed attempts dicatat lewat `idempotency_keys`, `audit_logs`, & structured logs).
- **`idempotency_keys`** (`ADR-006`): Menyimpan `idempotency_key`, `client_id`, `endpoint`, `user_id` & `device_id` (audit), `http_method`, `resource_path`, `request_payload_hash`, `response_status_code`, `response_body`, `is_terminal`, `terminal_at`, dan `expires_at` (**`UNIQUE (client_id, endpoint, idempotency_key)`**). Retensi **`90` hari setelah status terminal** (non-terminal tidak kedaluwarsa; `422 SESSION_FINALIZATION_NOT_READY` non-terminal dievaluasi ulang dengan key sama). Terpisah dari retensi `audit_logs` (`DD-06`).

### 3.3 Pemisahan Business State vs. Sync State pada `inspection_sessions` `[Confirmed]` / `[Proposed]`
- Kolom bisnis `status` hanya bernilai **`In Progress`** atau **`Submitted`** `[Confirmed]`.
- Apabila proyeksi agregat penerimaan sinkronisasi disimpan pada `inspection_sessions` untuk efisiensi kueri, field DB tersebut bernama **`derived_server_sync_status`** *(proyeksi opsional / derived materialized read-cache dari `evidence_upload_states` per file dan `sync_receipts` otoritas tunggal final ack — bukan SSOT kedua)*. `server_sync_status` adalah **field respons API** yang dikomputasi dari sumber server otoritatif, sedangkan `server_ack_at` hanya disimpan secara otoritatif pada **`sync_receipts`** (`TD-11` / [ADR-006](../07-decisions/ADR-006-offline-sync-finalization-and-conflict-recovery.md) **`Approved`**; `Implementation Not Authorized`).

### 3.4 Integritas `reinspection_requests`, `inspection_reports`, `result_revisions`, & `ai_preliminary_analyses`
- **`reinspection_requests` (`[Confirmed]`):** Menyimpan `original_finding_id` (`FK RESTRICT` ke `findings`), `requesting_party`, `requested_by_user_id`, `request_reason`, `coverage_review_status`, `coverage_review_notes`, `commercial_decision`, `approval_status`, `linked_work_order_id` (unique nullable), dan `linked_inspection_session_id` (unique nullable).
- **`inspection_reports` (`INV-07`):** Memiliki `UNIQUE (project_id)` untuk menegakkan tepat satu main final report per Project; setiap revisi disimpan di `report_versions` dengan `UNIQUE (inspection_report_id, version_number)` (`INV-08`).
- **`result_revisions` (`BR-112`):** Menyimpan snapshot immutable sebelum/sesudah koreksi, alasan revisi, dan aktor berizin.
- **`ai_preliminary_analyses`, `test_evaluation_fixtures` & `ai_evaluation_annotations` — Isolated AI Evaluation Domain (`[Proposed]` — Pagar AI & `ADR-001`):**
  - **Batas pemisahan logis `[Proposed]`:** Ketiganya (`test_evaluation_fixtures` konseptual, `ai_preliminary_analyses` konseptual, dan `ai_evaluation_annotations` opsional/konseptual) dimodelkan tanpa relasi domain maupun FK ke `evidence`, `findings`, atau Original Evidence klien, serta tanpa jalur tulis atau mutasi ke `findings.formal_severity` resmi. Entitas evaluasi AI hanya mereferensikan input uji konseptual (`test_fixture_id`, `test_input_sha256` — tanpa `evidence_id` klien); pada `ai_evaluation_annotations`, `ai_preliminary_analysis_id` berperan sebagai **FK konseptual** ke `ai_preliminary_analyses`, sementara potensi redundansi antara `test_fixture_id` langsung dan turunan melalui `ai_preliminary_analysis_id` berstatus `[Pending Decision]`.
  - **Batas isolasi fisik `[Pending Decision]`:** Belum ditentukan apakah menggunakan database, schema, storage, atau mekanisme isolasi fisik terpisah lainnya; definisi fisik tabel belum final, serta tidak mengklaim isolasi fisik sudah diterapkan maupun membuat migration/model. (`evidence.sha256_checksum` pada domain Evidence klien tetap dipertahankan khusus untuk verifikasi integritas Original Evidence.)

### 3.5 Unified `audit_logs`, Pertahanan Berlapis (`BR-114`), & Relasi FK `users` (`ADR-004`, `ADR-006`, `ADR-009` — `Approved` Arah Desain; `Implementation Not Authorized`)
- **Unified `audit_logs` (Alternative A — Tanpa Tabel Audit Rekonsiliasi Terpisah):** `11`-field common envelope (`request_id`: `CHAR(36) NULL` wajib untuk event HTTP/API; `correlation_id`: `CHAR(36) NULL` wajib untuk rangkaian event berkorelasi; keduanya **bukan** `NOT NULL` global) + native MySQL `JSON` `context_json` (`schema_version` `SMALLINT UNSIGNED`, awal `1`) + kolom tambahan nullable di luar envelope dan di luar `context_json`: `ip_address` (`VARCHAR(45) NULL`, tipe fisik **`PROPOSED`** dari starter), `user_agent` (`TEXT NULL`, tipe fisik **`PROPOSED`** dari starter), dan **`target_user_id`** (`BIGINT UNSIGNED NULL`, `FK -> users.id ON DELETE RESTRICT` sebagai referensi FK historis otoritatif untuk event `OQ-11` `ACCOUNT_DEACTIVATED`/`ACCOUNT_REACTIVATED`; lihat [DATA-DICTIONARY.md](./DATA-DICTIONARY.md)).
- **Atomicity & InnoDB Locking (`GAP-06`):** tindakan bisnis dan penulisan `audit_logs` wajib dalam **satu `DB::transaction(...)` InnoDB** (`REPEATABLE READ`, `SELECT ... FOR UPDATE` / `lockForUpdate()`, bounded retry maks. **`3`** percobaan untuk deadlock/lock timeout yang memenuhi syarat; kegagalan audit membatalkan tindakan bisnis; jangan ubah isolation level global; DDL MySQL menyebabkan implicit `COMMIT`).
- **Validasi JSON & Trigger (`GAP-05`):** `D5.5` dan `OQ-11` menggunakan keluarga payload berbeda dalam `context_json`. Validasi `context_json` berdasarkan **`action` dan `schema_version`** wajib dilakukan pada application layer sebelum `INSERT`. Kontrak JSON Schema spesifik per keluarga event masih **`OPEN`**; bentuk `CHECK (JSON_SCHEMA_VALID(...))` tetap **`PROPOSED`** dan memerlukan pengujian kompatibilitas di MySQL `8.4.3` aktual (belum siap implementasi tanpa bukti). Reader harus tetap dapat menangani payload historis sesuai kebijakan versioning. Trigger `BEFORE UPDATE`/`DELETE` **tidak diwajibkan** dalam baseline.
- **4 Lapis Append-Only (`BR-114`):**
  1. **API & Web Layer:** Tidak ada endpoint `PUT`/`PATCH`/`DELETE` untuk `audit_logs`; hanya `GET /api/v1/audit-logs` berizin (`GAP-07`).
  2. **Application Layer:** `AuditLog` Eloquent Model dan `AuditService` hanya menyediakan pencatatan dan pembacaan; `update()`, `delete()`, dan `forceDelete()` ditolak.
  3. **Database Privilege Layer:** Akun runtime **`aivis_runtime`** hanya diberi **`SELECT`** dan **`INSERT`** pada `audit_logs` (tanpa `UPDATE`, `DELETE`, `DROP`, `TRUNCATE`, `TRIGGER`); akun terpisah **`aivis_migrator`** khusus DDL/deploy. *(Hak **DBA/root** berada di luar batas akun runtime dan membutuhkan tata kelola operasional tersendiri.)*
  4. **Referential Integrity Layer:** Seluruh FK historis (`actor_user_id -> users.id`, `target_user_id -> users.id`, `client_id -> clients.id`, `causation_event_id -> audit_logs.id`) memakai **`ON DELETE RESTRICT`** / **`NO ACTION`** (bukan `CASCADE DELETE`). Koreksi event dilakukan via event baru, bukan mengubah histori.
- **Catatan `OQ-11` (`ADR-004`):** Deaktivasi/reaktivasi (`ACCOUNT_DEACTIVATED`/`ACCOUNT_REACTIVATED`) eksklusif `system_administrator` tanpa workflow permintaan in-app di VS1, mencabut seluruh PAT & sesi web, tidak memulihkan token lama saat reaktivasi, tidak mengubah status perusahaan klien, serta mempertahankan WO/Session/pending review. Retensi/anonimisasi tetap **`OPEN`** (`DD-06` / `GAP-08`). Tipe fisik **`clients.id`** (`BIGINT` vs `UUID`) masih **`OPEN`**.

---

## 4. Strategi Indexing Utama `[Proposed]`

- Unique index pada `client_uuid` untuk entitas beridentitas klien (`inspection_sessions`, `inspection_point_results`, `evidence`, dan `evidence_annotations` — catatan `ADR-007`: anotasi manual dipakai **Web Phase 4** dan **deferred** dari Mobile VS1, namun `client_uuid` wajib & unik untuk Web maupun Mobile pasca-VS1).
- Composite unique index **`(client_id, endpoint, idempotency_key)`** pada `idempotency_keys` (`ADR-006`).
- Index scoping tenant `client_id` pada `users`, `inspection_requests`, `assets`, `projects`, `inspection_reports`, `invoices`.
- Index assignment `assigned_inspector_id` + `updated_at` pada `work_orders` untuk delta sync `GET /api/v1/work-orders?updated_since=`.
- Index `audit_logs` pada MySQL `8.4` LTS (`PROPOSED` — **`NOT VERIFIED`**, wajib uji `EXPLAIN` di MySQL `8.4.3` aktual): B-Tree `(client_id, created_at)`, `(actor_user_id, created_at)`, `(target_user_id, created_at)`, `(entity_type, entity_id, created_at)`, `(correlation_id, created_at)`, `(causation_event_id)`, `(request_id)`; **`VIRTUAL` generated columns + B-Tree** (`GAP-04`) untuk `conflict_code`, `inspection_session_uuid`, dan `permission_used`; serta **multi-valued index** untuk array `evidence_uuids` *(ekspresi usulan/ilustratif: `CAST(context_json->'$.evidence_uuids' AS CHAR(36) ARRAY)` — **bukan** DDL yang pasti dapat dieksekusi tanpa syarat selama collation final masih **`OPEN / Pending Decision`**; kompatibilitas DDL aktual **`NOT VERIFIED`**)*. **Batasan charset/collation MySQL `8.4` (`create-index.html`, `cast-functions.html`, `case-sensitivity.html`):** multi-valued index berbasis array karakter hanya mendukung **`binary` / `binary`** atau **`utf8mb4` / `utf8mb4_0900_as_cs`**. **Kualifikasi penting `BINARY` cast (`create-index.html`):** pencantuman kombinasi charset/collation `binary`/`binary` **tidak boleh** ditafsirkan bahwa `CAST(... AS BINARY ARRAY)` didukung — manual MySQL `8.4` secara terpisah melarang multi-valued index pada data hasil cast ke **`BINARY`** (pengecualian target `CAST()`: `BINARY`, `JSON`, dan `YEAR`); jangan mengasumsikan kombinasi `binary` sebagai jalur implementasi yang dapat dipakai untuk ekspresi `evidence_uuids`. `CAST(... AS CHAR(...))` tanpa charset eksplisit mewarisi charset/collation koneksi; default MySQL (**`utf8mb4` / `utf8mb4_0900_ai_ci`**) **bukan** salah satu dari dua kombinasi yang didukung. Klausa `COLLATE` dapat diterapkan pada hasil `CAST`, namun sintaks dan kompatibilitas akhir wajib divalidasi pada server MySQL `8.4.3` aktual (kebutuhan canonical lowercase UUID tetap dipertahankan; pilihan collation final tetap **`OPEN / Pending Decision`** — tidak memilih `binary`, `utf8mb4_0900_as_cs`, atau collation lain di sini). **Operator & batasan MySQL `8.4` (`dev.mysql.com/doc/refman/8.4/en/create-index.html`, `json-search-functions.html` — `NOT VERIFIED` di runtime MySQL `8.4.3`):** optimizer InnoDB hanya mendukung bentuk predikat **`MEMBER OF()`** (keanggotaan satu elemen skalar), **`JSON_CONTAINS()`** (seluruh kandidat termuat — semantik AND), dan **`JSON_OVERLAPS()`** (minimal satu elemen beririsan — semantik OR); ketiganya **tidak** saling dapat dipertukarkan secara semantik, dan tidak setiap query JSON otomatis memakai indeks (ekspresi, tipe data, & collation wajib cocok; pembuatan indeks & pemakaian optimizer wajib divalidasi terpisah di MySQL `8.4.3`, tanpa klaim `EXPLAIN` berhasil). Batasan utama: satu key part multi-valued per indeks, tanpa `ASC`/`DESC`/primary key/covering index, array kosong `[]` tidak diindeks, elemen JSON `null` ditolak, dan batas ukuran key per baris mengikuti undo log page (`~65,221` bytes). MariaDB `10.4.32` dan SQLite `:memory:` **tidak** mendukung multi-valued index MySQL `8.4`.
> **Addendum Autentikasi Mobile VS1 (`2026-12-23`):** `user_roles` dan `mobile_auth_challenges` adalah relasi logis yang telah disetujui tetapi belum dimigrasikan. `account_type` diturunkan dari role; tidak dimodelkan sebagai role kedua atau atribut otoritatif terpisah. `personal_access_tokens` tetap memakai relasi polymorphic Sanctum (`tokenable_type`/`tokenable_id`). Detail fisik dan migration harus mengikuti [DATA-DICTIONARY.md](./DATA-DICTIONARY.md) serta ADR-008.
### Supplement v1.39.2 — Mobile Authentication Enforcement (`2026-12-23`)

- `DP-AUTH-17`: logout route uses `auth:sanctum` + `abilities:field:mobile`, while bypassing only dynamic eligibility checks. This is a route/middleware composition rule, not a new entity or permission for other endpoints.
- `DP-AUTH-18`: active-device count is checked before challenge issuance and atomically re-checked before PAT creation under the account/token lock. Same-device active PAT replacement does not increase the active-device count; a new device cannot exceed three active devices.
- No new database entity is introduced by these two decisions. Physical audit event schema details remain open as recorded in `DATA-DICTIONARY.md`.
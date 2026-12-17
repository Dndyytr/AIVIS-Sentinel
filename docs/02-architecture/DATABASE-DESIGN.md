# Database Design — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Desain skema relasional **AIVIS Web — Server State Authority (Database Backend)**, ERD konseptual, aturan integritas & immutability, opsi model `Commercial Readiness`, serta pertahanan berlapis Audit Trail (`BR-114`).
> **Catatan Otoritas Data:** Dokumen ini memodelkan **Database Backend (Server State Authority)**. Database lokal **AIVIS Field (Drift/SQLite — Local State Authority)** adalah penyimpanan terpisah di perangkat mobile yang dijelaskan di [MOBILE-OFFLINE-SYNC.md](./MOBILE-OFFLINE-SYNC.md).
> **Batas Keputusan:** `TD-01` (PostgreSQL 16+) masih berstatus `[Recommended] / [Pending Decision]`. Database lokal SQLite existing tidak diubah dan migration final tidak dibuat sebelum `TD-01` dan `BD-03` disetujui pengguna.

---

## 1. Strategi Database Engine (`TD-01` — `[Recommended]` / `[Pending Decision]`)

| Lingkungan | Kondisi Aktual / Rekomendasi | Klasifikasi |
| :--- | :--- | :--- |
| **Lokal Saat Ini** | SQLite (`aivis-web/database/database.sqlite` + PHPUnit `:memory:`) | `[Verified]` (existing starter) |
| **Target Produksi / Staging** | **PostgreSQL 16+** (mendukung constraint ketat, `JSONB`, locking andal, serta pemisahan DB runtime role vs migration owner untuk pertahanan berlapis `BR-114`) | `[Recommended]` / `[Pending Decision]` (`BD-03`) |

---

## 2. ERD Konseptual — Server State Authority (Backend) `[Proposed]`

```mermaid
erDiagram
    CLIENTS ||--o{ USERS : "memiliki akun client"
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
    EVIDENCE ||--o{ EVIDENCE_ANNOTATIONS : "anotasi terpisah"
    EVIDENCE ||--o{ AI_PRELIMINARY_ANALYSES : "screening awal advisory"
    INSPECTION_POINT_RESULTS ||--o{ FINDINGS : menimbulkan
    FINDINGS ||--o{ TECHNICAL_REVIEWS : "konfirmasi & severity resmi"
    FINDINGS ||--o{ REINSPECTION_REQUESTS : "original_finding_id (immutable)"
    REINSPECTION_REQUESTS ||--o| WORK_ORDERS : "menghasilkan WO baru"
    REINSPECTION_REQUESTS ||--o| INSPECTION_SESSIONS : "tautan sesi baru"
    PROJECTS ||--o| INSPECTION_REPORTS : "1 main final report (INV-07)"
    INSPECTION_REPORTS ||--o{ REPORT_VERSIONS : "versi revisi (INV-08)"
    PROJECTS ||--o{ INVOICES : menagih
    INVOICES ||--o{ PAYMENTS : melunasi
    INSPECTION_SESSIONS ||--o{ SYNC_RECEIPTS : "server ack & waktu verifikasi"
    USERS ||--o{ AUDIT_LOGS : "protected append-only (BR-114)"
```

---

## 3. Keputusan Desain Skema Kritis

### 3.1 Opsi Penyimpanan `Commercial Readiness` (`OQ-09` — `[Pending Decision]`)
- **Business Invariant `[Confirmed]` (`INV-02`):** `Project` hanya dapat dibuat jika `Quotation = Accepted` **AND** `Commercial Readiness = Verified`.
- **Skema Penyimpanan Belum Dikunci (`BD-03`):** Tiga opsi yang dievaluasi sebelum migration Phase 3:
  1. **Opsi 1 — Atribut pada `quotations`:** Cocok bila verifikasi kesiapan komersial selalu 1:1 sederhana tanpa checklist multi-langkah.
  2. **Opsi 2 — Tabel Terpisah `commercial_readiness_verifications`:** Cocok bila memerlukan bukti dokumen PO/DP, identitas verifikator, timestamp, serta histori penolakan/re-verifikasi.
  3. **Opsi 3 — Objek Persetujuan Komersial (`commercial_approvals`):** Menggabungkan verifikasi komersial dengan persetujuan pembukaan Project.
- Pilihan final diputuskan melalui `BD-03` sebelum migration final Phase 3.

### 3.2 Server SSOT Status Upload Evidence (`TD-11` — `[Recommended]` / `[Pending Decision]`)
Untuk menghindari duplikasi status upload terkini sekaligus menjaga immutability tabel `evidence`:
- **`evidence`**: Hanya menyimpan identitas file (`client_uuid`, `inspection_session_id`, `inspection_point_id`), metadata akuisisi (`source_type`, `captured_at`, `mime_type`, `byte_size`), lokasi private vault (`storage_disk`, `storage_path`), dan `sha256_checksum`.
- **`evidence_upload_states`** (`1:1` dengan `evidence`): Satu-satunya **Server SSOT** atas status penerimaan & verifikasi file di server (`Pending` | `Synced` | `Failed` | `Conflict`; penggunaan state transien `Syncing` di server berstatus `[Pending Decision]` — `OQ-12`). **Tidak pernah menyimpan `Local Only`** (status tersebut khusus Mobile).
- **`evidence_upload_attempts`** (`1:N`): Menyimpan riwayat setiap percobaan upload yang benar-benar diterima server (`attempt_number`, `idempotency_key`, `http_status`, `error_message`, `received_at`).
- **`sync_receipts`**: Menjadi **satu-satunya record otoritatif (Server SSOT)** untuk official Backend acknowledgment agregat Session (`final_sync_status = Synced`, `server_ack_at`) dari `POST /api/v1/sync/sessions/{clientUuid}/finalize` (agar tidak ada dua sumber acknowledgment resmi).
- **`idempotency_keys`**: Menyimpan `idempotency_key`, `user_id`, `endpoint`, `request_payload_hash`, `response_status_code`, `response_body`, dan `expires_at` (unique constraint pada `(user_id, endpoint, idempotency_key)`).

### 3.3 Pemisahan Business State vs. Sync State pada `inspection_sessions` `[Confirmed]` / `[Proposed]`
- Kolom bisnis `status` hanya bernilai **`In Progress`** atau **`Submitted`** `[Confirmed]`.
- Apabila proyeksi agregat penerimaan sinkronisasi disimpan pada `inspection_sessions` untuk efisiensi kueri, field DB tersebut bernama **`derived_server_sync_status`** *(proyeksi opsional / derived materialized read-cache dari `evidence_upload_states` per file dan `sync_receipts` otoritas tunggal final ack — bukan SSOT kedua)*. `server_sync_status` adalah **field respons API** yang dikomputasi dari sumber server otoritatif, sedangkan `server_ack_at` hanya disimpan secara otoritatif pada **`sync_receipts`** (`TD-11` `[Recommended]` / `[Pending Decision]`).

### 3.4 Integritas `reinspection_requests`, `inspection_reports`, `result_revisions`, & `ai_preliminary_analyses`
- **`reinspection_requests` (`[Confirmed]`):** Menyimpan `original_finding_id` (`FK RESTRICT` ke `findings`), `requesting_party`, `requested_by_user_id`, `request_reason`, `coverage_review_status`, `coverage_review_notes`, `commercial_decision`, `approval_status`, `linked_work_order_id` (unique nullable), dan `linked_inspection_session_id` (unique nullable).
- **`inspection_reports` (`INV-07`):** Memiliki `UNIQUE (project_id)` untuk menegakkan tepat satu main final report per Project; setiap revisi disimpan di `report_versions` dengan `UNIQUE (inspection_report_id, version_number)` (`INV-08`).
- **`result_revisions` (`BR-112`):** Menyimpan snapshot immutable sebelum/sesudah koreksi, alasan revisi, dan aktor berizin.
- **`ai_preliminary_analyses` (Pagar AI):** Tabel terpisah yang mereferensikan `evidence_id` tanpa foreign key tulis maupun jalur mutasi ke `findings.severity` resmi.

### 3.5 Pertahanan Berlapis Audit Trail (`BR-114`) & Audit Relasi FK `users` `[Confirmed]` / `[Proposed]`
1. **API & Web Layer:** Tidak ada endpoint `PUT`/`PATCH`/`DELETE` untuk `audit_logs`; hanya endpoint `GET` berizin.
2. **Application Layer:** `AuditLog` Eloquent Model dan `AuditService` melempar exception bila dipanggil `update()`, `delete()`, atau `forceDelete()`.
3. **Database Privilege Layer:** Role/user database runtime aplikasi hanya diberikan privilege **`INSERT`** dan **`SELECT`** pada `audit_logs` — **tanpa `UPDATE` dan tanpa `DELETE`**.
4. **Role Separation (Lingkungan Produksi/Staging):** Memisahkan DB **migration owner** (hanya untuk DDL/deploy) dari **application runtime user**.
5. **Audit Relasi FK ke `users`:** Seluruh relasi FK dari `audit_logs`, `inspection_sessions`, `findings`, `technical_reviews`, `result_revisions`, dan `reinspection_requests` ke `users` wajib memakai **`ON DELETE RESTRICT`** / **`NO ACTION`** (bukan `CASCADE DELETE`) agar deaktivasi akun tidak pernah merusak integritas historis.

---

## 4. Strategi Indexing Utama `[Proposed]`

- Unique index pada `client_uuid` untuk seluruh entitas buatan mobile (`inspection_sessions`, `inspection_point_results`, `evidence`, `evidence_annotations`).
- Composite unique index `(user_id, endpoint, idempotency_key)` pada `idempotency_keys`.
- Index scoping tenant `client_id` pada `users`, `inspection_requests`, `assets`, `projects`, `inspection_reports`, `invoices`.
- Index assignment `assigned_inspector_id` + `updated_at` pada `work_orders` untuk delta sync `GET /api/v1/work-orders?updated_since=`.
- Index `(entity_type, entity_id, created_at)` dan `(actor_user_id, created_at)` pada `audit_logs`.

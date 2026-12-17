# Data Dictionary — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Definisi atribut tingkat kolom, tipe data logis, nullability, enum status verbatim, dan aturan integritas untuk entitas inti **AIVIS Web (Server State Authority)**.
> **Aturan Verbatim & Skema:** Nilai status bisnis di bawah ini mengikuti vocabulary baseline domain (`[Confirmed]`), sementara **tipe kolom / enum database fisik final tetap `[Pending Decision]` sampai `BD-03`** (tidak mengunci migration). Entitas yang lifecycle status lengkapnya belum tersedia di sumber tertulis tetap ditandai `[Pending Source Input]` (`OQ-06`) — tidak ada status baru yang dikarang.

---

## 1. Identitas, Organisasi & Akun

### `clients`
| Kolom | Tipe Logis | Null | Constraint / Keterangan |
| :--- | :--- | :---: | :--- |
| `id` | `BIGINT` / `UUID` (`[Pending Decision]`) | No | Primary Key |
| `code` | `VARCHAR(50)` | No | `UNIQUE` — kode internal organisasi Client |
| `name` | `VARCHAR(255)` | No | Nama organisasi Client (representatif/generik saat testing) |
| `status` | `VARCHAR(50)` | No | `[Pending Source Input]` |
| `created_at`, `updated_at` | `TIMESTAMP` | No | Audit waktu standar |

### `users` *(Memperluas tabel starter `0001_01_01_000000_create_users_table.php` `[Verified]`)*
| Kolom | Tipe Logis | Null | Constraint / Keterangan |
| :--- | :--- | :---: | :--- |
| `id`, `name`, `email`, `email_verified_at`, `password`, `remember_token`, `two_factor_*`, `created_at`, `updated_at` | Existing Laravel Fortify | Sesuai starter | `[Verified]` di migration starter `aivis-web/database/migrations/` |
| `account_type` | `VARCHAR(20)` | No | `staff` \| `client` `[Proposed]` |
| `role` | `VARCHAR(50)` | No | Backed `Role` Enum (`TD-04` `[Pending Decision]`; daftar lengkap sub-role `[Pending Source Input]` `OQ-07`) |
| `client_id` | `FK -> clients.id` | Yes | Wajib terisi bila `account_type = client`; `NULL` untuk `staff`; `ON DELETE RESTRICT` |
| `deactivated_at` | `TIMESTAMP` | Yes | Mekanisme deaktivasi terkontrol (`BD-03`) |

---

## 2. Komersial & Perencanaan Proyek (`BP-01`, `BP-02`, `BP-03`)

### `inspection_requests`, `quotations`, & `Commercial Readiness`
| Tabel | Kolom Kunci | Keterangan & Klasifikasi |
| :--- | :--- | :--- |
| `inspection_requests` | `id`, `client_id` (`FK RESTRICT`), `request_number` (`UNIQUE`), `status` *(nilai domain diketahui: `Received` \| `Need Information` \| `Qualified` \| `Rejected` \| `Cancelled`; tipe kolom DB `[Pending Decision]` `BD-03`)*, `requested_by_user_id` (`FK RESTRICT`) | `INV-01`: `Qualified` hanya berarti layak untuk quotation, bukan approved Project. |
| `quotations` | `id`, `inspection_request_id` (`FK RESTRICT`), `quotation_number` (`UNIQUE`), `status` *(nilai domain diketahui: `Draft` \| `Internal Review` \| `Ready to Send` \| `Sent` \| `Accepted` \| `Rejected` \| `Expired`)*, atribut konseptual terpisah `internal_review_status` *(nilai domain diketahui: `Not Required` \| `Pending` \| `Approved` \| `Returned` \| `Rejected`; representasi fisik `[Pending Decision]` `BD-03`)*, `accepted_at` | `Quotation Status` wajib terpisah dari `Quotation Internal Review Status`; `Accepted` prasyarat pertama `INV-02`. |
| `Commercial Readiness` *(skema `[Pending Decision]` — `OQ-09`)* | Nilai terkonfirmasi `Verified` `[Confirmed]` *(nilai lain `[Pending Source Input]`)*, `verified_by_user_id`, `verified_at`, catatan/referensi verifikasi | Prasyarat kedua `INV-02`. Lokasi kolom/tabel ditentukan pada `BD-03`. |

### `projects`, `assets`, `project_assets`, `inspection_plans`, `inspection_points`, `work_orders`
| Tabel | Kolom Kunci | Constraint & Keterangan |
| :--- | :--- | :--- |
| `projects` | `id`, `client_id` (`FK RESTRICT`), `quotation_id` (`FK RESTRICT`, wajib), `project_code` (`UNIQUE`), `status` (`[Pending Source Input]`), `created_by_user_id` (`FK RESTRICT`) | Pembuatan wajib lewat validasi `Quotation = Accepted AND Commercial Readiness = Verified` (`INV-02`). |
| `assets` | `id`, `client_id` (`FK RESTRICT`), `asset_tag` (`UNIQUE` per `client_id`), `name`, `asset_type`, `location`, `metadata_json`, *(lifecycle status bila ada: `[Pending Source Input]`)* | Aset industri milik Client. |
| `project_assets` | `id`, `project_id`, `asset_id` | `UNIQUE (project_id, asset_id)`. |
| `inspection_plans` | `id`, `project_id`, `title`, `version`, `status` (`[Pending Source Input]`) | Mendefinisikan cakupan titik inspeksi. |
| `inspection_points` | `id`, `inspection_plan_id`, `asset_id`, `point_code`, `label`, `is_required` (`BOOLEAN`, default `true`), `sequence_order` | Menentukan titik wajib yang diperiksa oleh `BR-111`. |
| `work_orders` | `id`, `project_id`, `inspection_plan_id`, `reinspection_request_id` (`FK NULLABLE` untuk WO reinspection), `assigned_inspector_id` (`FK -> users.id RESTRICT`), `wo_number` (`UNIQUE`), `status` *(nilai domain diketahui: `Draft` \| `Assigned` \| `Ready` \| `Released` \| `In Progress` \| `Submitted` \| `Completed` \| `Cancelled`; tipe kolom DB `[Pending Decision]` `BD-03`)*, `released_at` | Reinspection selalu menghasilkan baris `work_orders` baru (`INV-05`). |

---

## 3. Eksekusi Inspeksi, Evidence & Sinkronisasi (`BP-04`)

### `inspection_sessions`
| Kolom | Tipe Logis | Null | Constraint / Keterangan |
| :--- | :--- | :---: | :--- |
| `id` | `BIGINT` / `UUID` | No | Primary Key |
| `client_uuid` | `UUID` | No | `UNIQUE` — identitas deterministik buatan AIVIS Field |
| `work_order_id` | `FK -> work_orders.id` | No | `ON DELETE RESTRICT` |
| `inspector_user_id` | `FK -> users.id` | No | `ON DELETE RESTRICT` |
| `status` | `VARCHAR(30)` | No | **Business State verbatim `[Confirmed]`:** `In Progress` \| `Submitted` |
| `submitted_at_device` | `TIMESTAMP` | Yes | Waktu submit lokal di perangkat |
| `declared_evidence_count` | `INT` | No | Jumlah file Evidence pada manifest `/sync/sessions` |
| `verified_evidence_count` | `INT` | No | **Derived / materialized read-cache** (opsional) jumlah file berstatus `Synced` pada `evidence_upload_states` |
| `derived_server_sync_status` | `VARCHAR(30)` *(atau nullable opsional)* | Yes / Opsional | **Proyeksi / derived read-cache opsional (`[Proposed]`)** (`Pending` \| `Synced` \| `Failed` \| `Conflict`; bukan SSOT kedua) yang diturunkan dari `evidence_upload_states` & `sync_receipts` *(tidak pernah `Local Only`)* |

> [!NOTE]
> **Pemisahan SSOT & Pemetaan Penamaan Server Sync Status (`[Proposed]` / `[Pending Decision]` pada `TD-11` & `BD-03`):**
> - **Otoritas Tunggal Server Acknowledgment Agregat Session:** **`sync_receipts`** adalah satu-satunya record otoritatif (Server SSOT) untuk official Backend acknowledgment (`final_sync_status = Synced` dan `server_ack_at`) dari `POST /api/v1/sync/sessions/{clientUuid}/finalize`. `inspection_sessions` **tidak** menyimpan kolom `server_ack_at` terpisah sebagai sumber otoritatif kedua.
> - **Otoritas Tunggal Per-File di Backend:** **`evidence_upload_states`** adalah satu-satunya Server SSOT status upload per file Evidence di Backend (`Pending` \| `Synced` \| `Failed` \| `Conflict`; `Syncing` `[Pending Decision]` `OQ-12`).
> - **Pemetaan Nama Field Server Sync Status:**
>   - **Proyeksi DB Logis/Fisik (opsional):** `derived_server_sync_status` *(dan `verified_evidence_count`)* pada `inspection_sessions` — hanya read-cache yang direkonsiliasi ulang dari `evidence_upload_states` & `sync_receipts`, **bukan SSOT kedua**.
>   - **Field Respons API:** `server_sync_status` pada payload respons `/api/v1/sync/sessions*` — properti respons yang dikomputasi dari sumber server otoritatif, bukan otomatis nama kolom fisik database.
> - **Status Keputusan:** Desain kolom & tipe DB final tetap **`[Pending Decision]`** sampai `TD-11` dan `BD-03` disetujui (tidak mengunci migration pada dokumen ini).

### `inspection_point_results` & `result_revisions`
| Tabel | Kolom Kunci | Constraint & Keterangan |
| :--- | :--- | :--- |
| `inspection_point_results` | `id`, `client_uuid` (`UNIQUE`), `inspection_session_id`, `inspection_point_id`, `result_value` (nullable), `exception_status` (nullable — daftar nilai resmi `[Pending Source Input]`), `exception_reason` (nullable), `current_version` (`INT`, default `1`) | **BR-111:** Bila `inspection_point.is_required = true`, saat submit wajib terisi `result_value` ATAU (`exception_status` valid + `exception_reason`). `UNIQUE (inspection_session_id, inspection_point_id)`. |
| `result_revisions` | `id`, `inspection_point_result_id`, `version_number`, `before_payload_json`, `after_payload_json`, `revision_reason`, `revised_by_user_id` (`FK RESTRICT`), `created_at` | **BR-112 (`[Proposed]`):** Rancangan tabel append-only riwayat revisi berizin. |

### `evidence`, `evidence_upload_states`, `evidence_upload_attempts`, `evidence_annotations`, `sync_receipts`, `idempotency_keys`
| Tabel | Kolom Kunci | Constraint & Keterangan |
| :--- | :--- | :--- |
| `evidence` | `id`, `client_uuid` (`UNIQUE`), `inspection_session_id`, `inspection_point_id` (nullable), `source_type` (contoh ilustratif: `mobile_camera` \| `drone` \| `upload` — **`[Proposed Example — Not Official Enum]`**), `storage_disk`, `storage_path`, `sha256_checksum` (`CHAR(64)`), `mime_type`, `byte_size`, `captured_at`, `created_at` | **Immutable:** Tidak memuat status upload yang berubah-ubah; biner & metadata asli immutable sejak ditangkap di perangkat dan saat diterima server. |
| `evidence_upload_states` | `id`, `evidence_id` (`UNIQUE FK`), `status` (`Pending` \| `Synced` \| `Failed` \| `Conflict`; `Syncing` `[Pending Decision]` `OQ-12`), `verified_at`, `last_error_code`, `updated_at` | **Server SSOT** satu-satunya untuk status penerimaan per file Evidence di Backend (`TD-11` `[Pending Decision]`). |
| `evidence_upload_attempts` | `id`, `evidence_upload_state_id`, `attempt_number`, `idempotency_key`, `http_status`, `error_message`, `received_at` | Riwayat percobaan upload yang diterima server (`TD-11` `[Pending Decision]`). |
| `evidence_annotations` | `id`, `client_uuid` (`UNIQUE`), `evidence_id` (`FK RESTRICT`), `author_type` (contoh ilustratif: `inspector` \| `reviewer` \| `ai_advisory` — **`[Proposed Example — Not Official Enum]`**), `author_user_id` (nullable), `geometry_json`, `label`, `notes`, `created_at` | Objek anotasi terpisah dari Original Evidence. |
| `sync_receipts` | `id`, `inspection_session_id` (`UNIQUE FK` untuk final ack), `idempotency_key`, `final_sync_status` (`Synced`), `verified_evidence_count`, `server_ack_at` | **Server SSOT tunggal** untuk official Backend acknowledgment agregat Session pada `/finalize` (`TD-11` `[Pending Decision]`). |
| `idempotency_keys` | `id`, `user_id`, `endpoint`, `idempotency_key`, `request_payload_hash`, `response_status_code`, `response_body`, `expires_at` | `UNIQUE (user_id, endpoint, idempotency_key)` (`TD-11` `[Pending Decision]`). |

---

## 4. Finding, Visual Intelligence, Reporting, Billing, Reinspection & Audit (`BP-05`..`BP-07`)

| Tabel | Kolom Kunci | Constraint & Keterangan |
| :--- | :--- | :--- |
| `ai_preliminary_analyses` | `id`, `evidence_id`, `status` (contoh ilustratif: `queued` \| `completed` \| `failed` — **`[Proposed Example — Not Official Enum]`**), `provider`, `model_id`, `prompt_version`, `schema_version`, `evidence_sha256`, `confidence_score` (`DECIMAL(5,4)`), `result_json`, `limitations_notice`, `latency_ms`, `created_at` | **Advisory-only (`[Proposed Implementation Design]`):** Tidak memiliki kolom severity formal dan tidak terhubung tulis ke `findings`. |
| `findings` | `id`, `project_id`, `asset_id`, `inspection_point_result_id`, `status` *(lifecycle penuh `Finding` di luar Finding Decision tetap `[Pending Source Input]`)*, `formal_severity` (`NULL` hingga ditetapkan Technical Reviewer; daftar level `[Pending Source Input]`), `confirmed_by_reviewer_id` (`FK RESTRICT`), `confirmed_at` | **`INV-06`:** Original Finding tidak boleh ditimpa. Finding Decision outcome (`Confirmed` \| `Returned` \| `Rejected` \| `Escalated`) terpisah dari lifecycle penuh Finding. |
| `technical_reviews` | `id`, `finding_id`, `reviewer_user_id` (`FK RESTRICT`), *(atribut konseptual outcome **Finding Decision**: `Confirmed` \| `Returned` \| `Rejected` \| `Escalated` — nama kolom fisik & status penuh `Technical Review` tetap `[Pending Decision]` / `[Pending Source Input]`)*, `assigned_severity`, `technical_notes`, `reviewed_at` | Otoritas eksklusif Technical Reviewer; nama kolom/enum DB final tidak dikunci sebelum `BD-03`. |
| `reinspection_requests` | `id`, `original_finding_id` (`FK -> findings.id RESTRICT`), `requesting_party`, `requested_by_user_id` (`FK RESTRICT`), `request_reason`, `coverage_review_status`, `coverage_review_notes`, `commercial_decision`, `approval_status`, `approved_by_user_id`, `linked_work_order_id` (`UNIQUE NULLABLE`), `linked_inspection_session_id` (`UNIQUE NULLABLE`) | Objek bisnis tersendiri (`BP-07`, `INV-05`, `INV-06`); katalog status lengkap `[Pending Source Input]`. |
| `inspection_reports` | `id`, `project_id` (`UNIQUE FK`), `report_number` (`UNIQUE`), `current_version_number`, `status` (`[Pending Source Input]`) | **`INV-07`:** Tepat 1 main final report per Project. |
| `report_versions` | `id`, `inspection_report_id`, `version_number`, `storage_disk`, `storage_path`, `sha256_checksum`, `revision_notes`, `approved_by_user_id`, `delivered_at` *(status versi bila ada: `[Pending Source Input]`)* | **`INV-08`:** `UNIQUE (inspection_report_id, version_number)`; versi lama immutable. |
| `invoices` & `payments` | `invoices`: `id`, `project_id`, `invoice_number` (`UNIQUE`), `billing_term_type` (`deposit` \| `milestone` \| `final` — `INV-09`), `amount`, `status` *(nilai domain diketahui: `Draft` \| `Issued` \| `Partially Paid` \| `Paid` \| `Overdue` \| `Cancelled`; tipe DB `[Pending Decision]` `BD-03`)*; `payments`: `id`, `invoice_id`, `amount`, `verified_by_user_id`, `verified_at`, `status` *(nilai domain diketahui: `Pending Verification` \| `Verified` \| `Rejected`; tipe DB `[Pending Decision]` `BD-03`)* | Invoice tidak menunggu final report selesai (`INV-09`); verifikasi pembayaran tidak digantikan Notification (`BR-113`). Tipe enum DB final tetap `[Pending Decision]` sampai `BD-03`. |
| `audit_logs` | `id`, `actor_user_id` (`FK RESTRICT NULLABLE`), `actor_type`, `action`, `entity_type`, `entity_id`, `context_json`, `ip_address`, `user_agent`, `created_at` *(tanpa `updated_at` / `deleted_at`)* | **`BR-114`:** Append-only; DB runtime user hanya diberi privilege `INSERT` dan `SELECT`. |

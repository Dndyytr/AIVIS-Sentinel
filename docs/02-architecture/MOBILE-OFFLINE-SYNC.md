# Mobile Offline Synchronization Design — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Arsitektur sinkronisasi offline-first AIVIS Field, pemisahan **Local State Authority** vs. **Server State Authority**, pemisahan `Inspection Session Status` vs. `Synchronization Status`, dukungan partial sync, penanganan timeout aman tanpa asumsi Server state, retry/idempotency, dan conflict handling.

---

## 1. Prinsip & 9 Aturan Konsistensi Wajib `[Confirmed]`

1. **`Local Only`** hanya berlaku sebagai keadaan lokal Mobile; Backend tidak pernah menyimpan atau mengasumsikan `Local Only`.
2. Status lokal (`Local Submitted`) tidak otomatis berarti data telah diterima Backend (`INV-03`).
3. Status **`Synced`** pada Mobile hanya boleh diset setelah acknowledgment resmi dari Backend (rancangan `TD-11` `[Recommended] / [Pending Decision]`: per file dari `/upload` dan agregat penuh Session dari `POST /api/v1/sync/sessions/{clientUuid}/finalize` — `INV-04`).
4. Backend tidak boleh dianggap mengetahui status lokal yang belum pernah dikirim.
5. **Partial synchronization** wajib didukung secara eksplisit per entity dan per file.
6. **`Inspection Session Status`** (`In Progress`, `Submitted`) wajib dipisahkan tegas dari **`Synchronization Status`** (`Local Only`, `Pending`, `Syncing`, `Synced`, `Failed`, `Conflict`).
7. **`BR-111`** (validasi kelengkapan Point Result/Exception sebelum submit) dan **`BR-112`** (koreksi pasca-submit hanya lewat authorized revision) wajib dipatuhi.
8. **Original Evidence** tetap immutable pada local vault maupun server vault.
9. Status server dan status lokal tidak boleh saling menimpa tanpa validasi/rekonsiliasi resmi.

---

## 2. Pemisahan Dua Otoritas Penyimpanan (`TD-07`..`TD-11` — `[Recommended]` / `[Pending Decision]`)

> *Catatan Status:* Seluruh paket penyimpanan mobile (`Drift/SQLite`, `flutter_secure_storage`, `GetStorage`, `path_provider`) **belum terpasang** di `aivis_mobile/pubspec.yaml` (`[Verified]`) dan mekanisme penyimpanan/sync (`TD-07`..`TD-11`) tetap **`[Recommended] / [Pending Decision]`** sampai `BD-03` disetujui.

| Aspek | AIVIS Field — **Local State Authority** (`aivis_mobile/`) | AIVIS Web — **Server State Authority** (`aivis-web/`) |
| :--- | :--- | :--- |
| **Media Penyimpanan (`[Recommended]` / `[Pending Decision]`)** | Drift (SQLite) (`TD-07`) + App-Private Filesystem (`path_provider`) + `flutter_secure_storage` untuk token (`TD-08`) + `GetStorage` khusus preferensi ringan non-sensitif saja (`TD-09`) | Database Backend (Rekomendasi `TD-01`: PostgreSQL) + Private Evidence Vault (`TD-10`: `local` dev / `s3` prod) |
| **Entitas Kunci** | `local_work_orders`, `local_inspection_plans`, `local_inspection_points`, `local_inspection_sessions` (`business_status`, `local_sync_status`), `local_inspection_point_results`, `local_evidence_records`, `local_evidence_upload_states`, `local_evidence_upload_attempts`, `local_sync_outbox_jobs` | `work_orders`, `inspection_sessions` (`status`, `derived_server_sync_status` *(proyeksi opsional / derived materialized read-cache, bukan SSOT)*), `inspection_point_results`, `evidence` (immutable), `evidence_upload_states` (Server SSOT per file), `evidence_upload_attempts`, `sync_receipts` (Server SSOT tunggal final ack & `server_ack_at`), `idempotency_keys` |
| **Peran Otoritas** | Mengelola keadaan lokal di perangkat, validasi `BR-111` offline, antrean outbox, dan percobaan kirim. | Otoritas final penerimaan data, validasi aturan bisnis & SHA-256, pencatatan Audit Trail, dan penerbitan acknowledgment resmi `Synced`. |

> **Pemetaan Penamaan Status Sinkronisasi Server (`TD-11` — `[Recommended]` / `[Pending Decision]`):**
> - **Physical/logical DB projection (opsional):** `derived_server_sync_status` pada `inspection_sessions` *(proyeksi opsional / derived materialized read-cache, bukan SSOT kedua)*.
> - **API response field:** `server_sync_status` *(properti respons yang dikomputasi dari sumber server otoritatif, bukan otomatis nama kolom database)*.
> - **Official acknowledgment record:** `sync_receipts` *(satu-satunya record otoritatif untuk final acknowledgment agregat Session dan `server_ack_at`)*.
> - **Per-file Server SSOT:** `evidence_upload_states` *(satu-satunya sumber kebenaran status upload per file di Backend)*.

---

## 3. Alur Partial Synchronization, Penanganan Timeout & `/finalize` `[Proposed]`

```mermaid
sequenceDiagram
    participant UI as AIVIS Field UI (GetX)
    participant Local as Local State Authority (Drift/SQLite + Vault)
    participant Server as Server State Authority (Laravel /api/v1 + DB)

    UI->>Local: Submit Session (validasi BR-111 lokal)
    Note over Local: Session.business_status = Submitted<br/>local_sync_status = Pending<br/>local_evidence_upload_states[E1..E3] = Pending
    Local->>Server: POST /api/v1/sync/sessions (Idempotency-Key + manifest E1..E3)
    Server->>Server: Validasi auth, WO, BR-111; buat Server SSOT evidence_upload_states[E1..E3] = Pending
    Server-->>Local: 200 Metadata & Results Diterima (missing_evidence: [E1, E2, E3], server_aggregate: Pending)
    Local->>Server: POST /api/v1/evidence/E1/upload (Idempotency-Key-E1, SHA-256)
    Server->>Server: Verifikasi SHA-256; simpan immutable; Server evidence_upload_states[E1] = Synced
    Server-->>Local: 200 E1 Server Ack -> Local updates local_evidence_upload_states[E1] = Synced
    Local->>Server: POST /api/v1/evidence/E2/upload (Idempotency-Key-E2, SHA-256)
    Server--xLocal: Timeout / 503 (Request Belum Terkonfirmasi)
    Note over Local: Mobile mencatat E2 belum terkonfirmasi (local_evidence_upload_states[E2] = Failed, E3 = Pending)<br/>Session.business_status TETAP Submitted (bukan In Progress)<br/>Mobile TIDAK menyimpulkan status Server dari timeout (Server mungkin belum menerima, sudah menyimpan, atau menolak validasi)
    Note over Local,Server: Koneksi pulih -> Rekonsiliasi status Server ATAU retry idempoten dengan Idempotency-Key sama
    Local->>Server: GET /api/v1/sync/sessions/{clientUuid}/status (cek status aktual E2 & E3 di Server)
    Server-->>Local: 200 Status Aktual Server per file (mis. E2 belum ada atau sudah Synced)
    Local->>Server: Retry POST /api/v1/evidence/E2/upload (Idempotency-Key-E2 sama jika perlu) & E3/upload
    Server->>Server: Jamin retry idempoten bebas duplikasi file/record (BR-112 tetap terjaga)
    Server-->>Local: 200 Official Server Ack untuk E2 & E3 -> Mobile baru perbarui status lokal E2 & E3 = Synced
    Local->>Server: POST /api/v1/sync/sessions/{clientUuid}/finalize (Idempotency-Key)
    Server->>Server: Verifikasi metadata + Results + seluruh Evidence + SHA-256; simpan sync_receipts & Audit Log
    Server-->>Local: 200 Official Backend Acknowledgment (sync_status: Synced, server_ack_at)
    Note over Local: Local aggregate Session = Synced (hanya setelah Official Backend Ack)
```

---

## 4. Kebijakan Outbox, Retry, Timeout & Conflict Resolution (`[Proposed]` / `[Pending Decision]` pada `TD-07`, `TD-11`)

### 4.1 Outbox Transaksional (Drift/SQLite)
- Setiap perubahan `Submitted` dan setiap file Evidence masuk ke `local_sync_outbox_jobs` dalam satu transaksi ACID bersama pembaruan `local_inspection_sessions` / `local_evidence_upload_states`.
- Setiap job memiliki `idempotency_key` deterministik yang tetap sama selama seluruh siklus retry operasi tersebut.
- Worker sinkronisasi memakai lock tunggal per perangkat agar job yang sama tidak dijalankan paralel ganda.

### 4.2 Penanganan Timeout & Exponential Backoff
- **Saat Timeout / `503`:** Mobile hanya menandai upaya lokal sebagai belum terkonfirmasi (`Failed`) dan **tidak boleh menyimpulkan status Server**. Saat konektivitas pulih, Mobile terlebih dahulu memanggil `GET /api/v1/sync/sessions/{clientUuid}/status` untuk rekonsiliasi atau mengulang request dengan `Idempotency-Key` yang sama.
- **Jadwal Backoff:** Exponential backoff dengan jitter (`15s -> 30s -> 1m -> 5m -> 15m`) untuk kegagalan jaringan, `429`, dan `5xx`.
- **Henti Otomatis (Tanpa Loop Buta):**
  - `401 Unauthorized` → hentikan worker, tampilkan prompt re-login (data lokal tetap aman).
  - `422 Unprocessable Entity` → hentikan retry otomatis pada item terkait, tampilkan detail validasi (`BR-111` / checksum mismatch).
  - `409 Conflict` → ubah `local_sync_status` menjadi `Conflict`, tampilkan alasan konflik dari server; **Inspection Session memiliki Business State `Submitted` yang tidak boleh ditimpa akibat retry**, sementara **data yang telah memperoleh server aggregate `Synchronization Status = Synced` tidak boleh ditimpa melalui sync biasa** (koreksi pasca-submit hanya melalui alur authorized revision `BR-112`).

### 4.3 Pemulihan Crash / App Restart
- Saat aplikasi dimulai ulang, sync worker memindai job yang tertahan di status `Syncing` (akibat crash) dan mengembalikannya ke antrean rekonsiliasi (`GET .../status` → resume hanya langkah yang belum `Synced`).
- Kegagalan sinkronisasi atau crash **tidak pernah** mengubah `Inspection Session Status` dari `Submitted` kembali ke `In Progress`.

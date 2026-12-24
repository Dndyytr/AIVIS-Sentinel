# Mobile Offline Synchronization Design — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Arsitektur sinkronisasi offline-first AIVIS Field, pemisahan **Local State Authority** vs. **Server State Authority**, pemisahan `Inspection Session Status` vs. `Synchronization Status`, dukungan partial sync, penanganan timeout aman tanpa asumsi Server state, retry/idempotency, dan conflict handling.

---

## 1. Prinsip & 9 Aturan Konsistensi Wajib `[Confirmed]`

1. **`Local Only`** hanya berlaku sebagai keadaan lokal Mobile; Backend tidak pernah menyimpan atau mengasumsikan `Local Only`.
2. Status lokal (`Local Submitted`) tidak otomatis berarti data telah diterima Backend (`INV-03`).
3. Status **`Synced`** pada Mobile hanya boleh diset setelah acknowledgment resmi dari Backend (`TD-11` / [ADR-006](../07-decisions/ADR-006-offline-sync-finalization-and-conflict-recovery.md) `Approved`, `Implementation Not Authorized`: verifikasi integritas seluruh manifest Evidence dan official acknowledgment agregat Session terjadi pada `POST /api/v1/sync/sessions/{clientUuid}/finalize` — `INV-04`, `ADR-010`). Upload biner direct multipart ke private local staging (`ADR-010`, route/schema `OPEN` `ES-OPEN-05`) **bukan** acknowledgment `Synced`.
4. Backend tidak boleh dianggap mengetahui status lokal yang belum pernah dikirim.
5. **Partial synchronization** wajib didukung secara eksplisit per entity dan per file.
6. **`Inspection Session Status`** (`In Progress`, `Submitted`) wajib dipisahkan tegas dari **`Synchronization Status`** (`Local Only`, `Pending`, `Syncing`, `Synced`, `Failed`, `Conflict`).
7. **`BR-111`** (validasi kelengkapan Point Result/Exception sebelum submit) dan **`BR-112`** (koreksi pasca-submit hanya lewat authorized revision) wajib dipatuhi.
8. **Original Evidence** tetap immutable pada local vault maupun server vault.
9. Status server dan status lokal tidak boleh saling menimpa tanpa validasi/rekonsiliasi resmi.

---

## 2. Pemisahan Dua Otoritas Penyimpanan (`TD-07`–`TD-09` `Recommended / Pending Decision`; `TD-10`–`TD-11` `Approved`)

> *Catatan Status:* Seluruh paket penyimpanan mobile (`Drift/SQLite`, `flutter_secure_storage`, `GetStorage`, `path_provider`) **belum terpasang** di `aivis_mobile/pubspec.yaml` (`[Verified]`). Keputusan arsitektur **`TD-10` ([ADR-010](../07-decisions/ADR-010-local-evidence-storage-domain-separation-and-device-audit-recovery.md), *partially superseding* [ADR-007](../07-decisions/ADR-007-evidence-storage-signed-upload-and-annotation-policy.md) untuk coursework scope)** dan **`TD-11` ([ADR-006](../07-decisions/ADR-006-offline-sync-finalization-and-conflict-recovery.md))** telah **`Approved`** (`Implementation Not Authorized`, `Not Yet Verified`), sementara formalisasi detail **`TD-07`–`TD-09`** tetap **`Recommended / Pending Decision`** (`Approved for Forward Baseline`).

| Aspek | AIVIS Field — **Local State Authority** (`aivis_mobile/`) | AIVIS Web — **Server State Authority** (`aivis-web/`) |
| :--- | :--- | :--- |
| **Media Penyimpanan (`TD-01` `ADR-009` `Approved`; `TD-07`..`TD-10` `Approved for Forward Baseline`)** | Drift (SQLite) (`TD-07`) + App-Private Filesystem (`Mobile Local Evidence Vault`, `path_provider`, `ES-021`–`ES-025`) + `flutter_secure_storage` untuk token (`TD-08`) + `GetStorage` khusus preferensi ringan non-sensitif saja (`TD-09`) | Database Backend: **MySQL 8.4 LTS (InnoDB)** (`TD-01` / [ADR-009](../07-decisions/ADR-009-canonical-backend-database-mysql-8-4-lts.md) `Approved`, menggantikan `ADR-002`; `Not Yet Verified` secara lokal/CI) + Dedicated Private Local Evidence Vault (`ADR-010`, coursework local-only; `serve => false`, `throw => true` concept) |
| **Entitas Kunci** | `local_work_orders`, `local_inspection_plans`, `local_inspection_points`, `local_inspection_sessions` (`business_status`, `local_sync_status`), `local_inspection_point_results`, `local_evidence_records`, `local_evidence_upload_states`, `local_evidence_upload_attempts`, `local_sync_outbox_jobs` | `work_orders`, `inspection_sessions` (`status`, `derived_server_sync_status` *(proyeksi opsional / derived materialized read-cache, bukan SSOT)*), `inspection_point_results`, `evidence` (immutable), `evidence_upload_states` (Server SSOT per file), `evidence_upload_attempts`, `sync_receipts` (Server SSOT tunggal final ack & `server_ack_at`), `idempotency_keys` |
| **Peran Otoritas** | Mengelola keadaan lokal di perangkat, validasi `BR-111` offline, antrean outbox, dan percobaan kirim. | Otoritas final penerimaan data, validasi aturan bisnis & SHA-256, pencatatan Audit Trail, dan penerbitan acknowledgment resmi `Synced`. |

> **Pemetaan Penamaan Status Sinkronisasi Server (`TD-11` / [ADR-006](../07-decisions/ADR-006-offline-sync-finalization-and-conflict-recovery.md) — `Approved`; `Implementation Not Authorized`):**
> - **Physical/logical DB projection (opsional):** `derived_server_sync_status` pada `inspection_sessions` *(proyeksi opsional / derived materialized read-cache, bukan SSOT kedua)*.
> - **API response field:** `server_sync_status` *(properti respons yang dikomputasi dari sumber server otoritatif, bukan otomatis nama kolom database)*.
> - **Official acknowledgment record:** `sync_receipts` *(satu-satunya record otoritatif untuk final acknowledgment agregat Session dan `server_ack_at`)*.
> - **Per-file Server SSOT:** `evidence_upload_states` *(satu-satunya sumber kebenaran status upload per file di Backend — status persisten: **`Pending` \| `Synced` \| `Failed` \| `Conflict`**; **`Syncing` transien**, bukan persisten per [ADR-005](../07-decisions/ADR-005-backend-transient-syncing-state.md) `Approved`; `Local Only` khusus mobile; `Implementation Not Authorized`)*.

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
    Server-->>Local: 201 Created + Location (missing_evidence_uuids: [E1, E2, E3], server_sync_status: Pending)
    Note over Local,Server: Replay identik menghasilkan 200 OK tanpa duplikasi/overwrite
    Local->>Server: Direct multipart upload E1 (ADR-010; route OPEN ES-OPEN-05; Idempotency-Key-E1) -> private local staging (bukan ack Synced)
    Local->>Server: Direct multipart upload E2 (ADR-010; Idempotency-Key-E2) -> private local staging
    Server--xLocal: Timeout / 503 (Request Belum Terkonfirmasi)
    Note over Local: Mobile mencatat E2 belum terkonfirmasi (local_evidence_upload_states[E2] = Failed, E3 = Pending)<br/>Session.business_status TETAP Submitted (bukan In Progress)<br/>Mobile TIDAK menyimpulkan status Server dari timeout (Server mungkin belum menerima, sudah menyimpan, atau menolak validasi)
    Note over Local,Server: Koneksi pulih -> Rekonsiliasi status Server ATAU retry idempoten dengan Idempotency-Key sama
    Local->>Server: GET /api/v1/sync/sessions/{clientUuid}/status (cek status aktual E2 & E3 di Server)
    Server-->>Local: 200 Status Aktual Server per file (mis. E2 belum ada atau sudah Synced)
    Local->>Server: Retry direct multipart upload E2 (Idempotency-Key-E2 sama) & E3 -> private local staging
    Server->>Server: Jamin retry idempoten bebas duplikasi file/record (BR-112 tetap terjaga)
    Local->>Server: POST /api/v1/sync/sessions/{clientUuid}/finalize (no body, Idempotency-Key UUID-v4)
    Server->>Server: Verifikasi ext/MIME/magic bytes/size/SHA-256 & atomic promotion di luar txn panjang; InnoDB row lock Session (retry max 3); simpan sync_receipts (1:1) & Audit Log
    Server-->>Local: 200 Official Backend Acknowledgment (sync_receipt_id, server_sync_status: Synced, server_ack_at)
    Note over Local: Local aggregate Session = Synced (hanya setelah Official Backend Ack)
```

---

## 4. Kebijakan Outbox, Retry, Timeout & Hybrid Conflict Recovery (`ADR-006` — `Approved`; `Implementation Not Authorized`)

### 4.1 Outbox Transaksional (Drift/SQLite)
- Setiap perubahan `Submitted` dan setiap file Evidence masuk ke `local_sync_outbox_jobs` dalam satu transaksi ACID bersama pembaruan `local_inspection_sessions` / `local_evidence_upload_states`.
- Setiap job memiliki `idempotency_key` (UUID-v4) deterministik yang tetap sama selama seluruh siklus retry operasi tersebut; unik pada `(client_id, endpoint, idempotency_key)` di server dengan retensi **`90` hari setelah status terminal**.
- Worker sinkronisasi memakai lock tunggal per perangkat agar job yang sama tidak dijalankan paralel ganda.
- **Catatan Anotasi (`ADR-007`):** Mobile annotation **ditunda pasca-VS1**; kelak bila dibuat, sinkronisasi anotasi berjalan terpisah di luar `/finalize` dan kegagalannya tidak membatalkan finalisasi Session.

### 4.2 Penanganan Timeout, Retry Policy & Exponential Backoff (`ADR-006`)
- **Saat Timeout / `503`:** Mobile hanya menandai upaya lokal sebagai belum terkonfirmasi (`Failed`) dan **tidak boleh menyimpulkan status Server**. Saat konektivitas pulih, panggil `GET /api/v1/sync/sessions/{clientUuid}/status` atau retry dengan `Idempotency-Key` yang sama.
- **Jadwal Retry:** Exponential backoff dengan jitter — **jeda awal `2` detik**, **jeda maksimum `5` menit**, **maksimum `10` percobaan otomatis per siklus**; setelah `10` percobaan, operasi menunggu pemulihan atau intervensi pengguna. Outbox dan Original Evidence lokal tetap dipertahankan *(semantik cycle-reset masih terbuka)*.
- **Aturan Per Kode HTTP:**
  - `429` → ikuti header `Retry-After`.
  - `5xx` / timeout / network failure → boleh retry.
  - `401 Unauthorized` → hentikan worker, tampilkan prompt re-login (data lokal tetap aman).
  - `422` validasi biasa → hentikan retry otomatis, tampilkan detail perbaikan.
  - **`422 SESSION_FINALIZATION_NOT_READY`** → **non-terminal**, boleh retry setelah prasyarat terpenuhi memakai `Idempotency-Key` yang sama (backend mengevaluasi ulang kondisi terbaru).
  - **`409 Conflict`** → **hentikan retry otomatis**, ubah `local_sync_status` menjadi `Conflict`, dan ikuti Hybrid Conflict Recovery (§4.3).

### 4.3 Hybrid Conflict Recovery & Local Conflict Quarantine (`ADR-006` Option D)
- **Server-authoritative:** Bila server sudah `Synced` dan payload identik → successful reconciliation (**bukan `409`**), tanpa duplikasi/resend; penanda lokal **`Resolved / Server Acknowledged`** *(metadata lokal saja, bukan status backend)*; Original Evidence lokal tetap non-destruktif.
- **Human-approved reconciliation:** Untuk payload berbeda, WO dibatalkan, atau WO dialihkan (`meta.reconciliation_required: true`) → butuh keputusan manusia ber-permission khusus (**tanpa Role baru**, Field Inspector tidak sepihak, AI dilarang) + catatan append-only di unified `audit_logs` (`D5.5`). Kategori tindakan & permission (bukan status backend baru): `RETAIN_LOCAL_QUARANTINE` (`project_coordinator`, `conflict.retain_quarantine`), `AUTHORIZE_REVISION` (`technical_reviewer`, `conflict.authorize_revision`, `BR-112`), `REJECT_LOCAL_SUBMISSION` (`project_coordinator`, `conflict.reject_submission`). Penolakan `TECHNICAL` wajib didahului Event 1 `CONFLICT_TECHNICAL_REVIEW_RECORDED` (`technical_reviewer`, `conflict.review_technical`) dengan identitas berbeda (SoD); jika `Technical Reviewer` tidak tersedia, rekonsiliasi ditahan dan Evidence tetap di Local Conflict Quarantine (`GAP-01`).
- **Local Conflict Quarantine (metadata lokal Mobile):** Original Evidence utuh di private local storage, tidak di-retry otomatis, terikat WO & Session asal, tidak dihapus selama unresolved (tanpa expiry otomatis), pembersihan hanya lewat disposisi sah & tercatat (`REJECT_LOCAL_SUBMISSION` tidak berarti auto-delete).

### 4.4 Pemulihan Crash / App Restart
- Saat aplikasi dimulai ulang, sync worker memindai job yang tertahan di status `Syncing` (akibat crash) dan mengembalikannya ke antrean rekonsiliasi (`GET .../status` → resume hanya langkah yang belum `Synced`).
- Kegagalan sinkronisasi atau crash **tidak pernah** mengubah `Inspection Session Status` dari `Submitted` kembali ke `In Progress`.


---

## 5. Siklus Biner Lokal Mobile, Device-Reported Audit & Pemulihan (`ADR-010` — `ES-021`–`ES-039`; `Implementation Not Authorized`)

- **Retensi Lokal & Verified-Sync-Gated Local Deletion (`ES-021`–`ES-023`):** File Original Evidence tetap disimpan di perangkat setelah `Synced` (tanpa auto-delete scheduler). Penghapusan lokal manual hanya boleh setelah ada official `sync_receipt`, status `Synced`, tidak ada konflik belum selesai, tidak ada upload/finalisasi aktif, dan konfirmasi eksplisit pengguna. Hanya biner lokal yang dihapus; metadata/UUID/checksum/receipt/riwayat tetap utuh dan kegagalan hapus filesystem tidak boleh menandai terhapus. Status ketersediaan lokal **`Present` | `Deleted Locally`** dipisahkan dari `evidence_upload_states` Backend (`Pending` | `Synced` | `Failed` | `Conflict`).
- **Verified Backend-to-Mobile Restore (`ES-024`, `ES-025`):** User-initiated untuk Evidence `Synced` via Authenticated Backend Streaming ke temporary private restore storage → verifikasi SHA-256, ukuran, dan identitas → promosi atomik ke Local Evidence Vault (`Present`). Unduhan terputus atau hash tidak cocok ditolak; file temporary terbengkalai dibersihkan setelah `24` jam *(belum diimplementasikan)*.
- **Local Audit Ledger & Delivery Outbox Terpisah (`ES-026`–`ES-032`):** Konsep `local_evidence_audit_events` append-only mencatat `LOCAL_DELETE` dan `LOCAL_RESTORE` (termasuk gagal/terputus) tanpa binary/PAT/credentials, tanpa auto-cleanup atau hapus manual (`ES-OPEN-14`). Pengiriman ke store Backend terpisah (bukan `audit_logs` Backend, bukan `/finalize`, bukan `sync_receipts`) memakai outbox terpisah dengan `device_event_id`, `device_id`, monotonic `device_sequence`, untrusted `occurred_at`, dan origin actor. Out-of-order diterima; gap ditandai tanpa memblokir; `10`-year Backend retention dari `created_at` UTC (`DD-06` Group C). Skema/endpoint tetap `OPEN` (`ES-OPEN-08`).
- **Device Identity, Fork, Revocation & Retirement (`ES-033`–`ES-039`):** UUID `device_id` per instalasi (bukan hardware fingerprint); restore backup lintas perangkat wajib `device_id` baru & sequence `1` (`ES-OPEN-09`); cabut PAT mempertahankan identitas/histori; pensiun perangkat memblokir pengiriman tertunda secara permanen (`DEVICE_RETIRED`); origin actor immutable (tidak dialihkan ke user lain). Pencatatan kejadian pasca pensiun perangkat hanya via **Administrative Recovery Record** terpisah (`device_audit_recovery.create`/`approve`, creator ≠ approver, `ES-OPEN-10`/`11`).

# State Transitions — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Tabel transisi status entitas bisnis dan pemisahan tegas antara **Inspection Session Status** (Business State) dan **Synchronization Status** (Technical Transport State) beserta batas otoritas Mobile vs. Backend.
> **Aturan Keras:** Jangan mengganti atau menormalisasi nama status dari dokumen sumber. Entitas yang daftar status lengkapnya belum tersedia pada sumber tertulis resmi ditandai `[Pending Source Input]` (`OQ-06`) — tidak diekstrak dari 30 diagram lama yang belum selesai.

---

## 1. Pemisahan Tegas Dua Domain State pada Inspeksi Lapangan `[Confirmed]`

### 1.1 Inspection Session Status *(Business State)*

| Status Verbatim | Makna Operasional | Transisi Diizinkan | Guard / Aturan Bisnis |
| :--- | :--- | :--- | :--- |
| **`In Progress`** | Field Inspector sedang mengisi Inspection Points dan menangkap Evidence. | `In Progress -> Submitted` | **BR-111:** Setiap required Inspection Point wajib memiliki Result atau exception status yang valid beserta alasan sebelum transisi ke `Submitted`. |
| **`Submitted`** | Inspeksi telah selesai disubmit oleh Field Inspector. | **Tidak kembali otomatis ke `In Progress`** akibat kegagalan sinkronisasi. | **BR-112:** Koreksi pasca-submit hanya diizinkan melalui authorized revision dengan mempertahankan versi dan riwayat; dilarang menimpa diam-diam. |

### 1.2 Synchronization Status *(Technical Transport & Verification State — per Entity & per File)*

| Status Verbatim | Makna di **AIVIS Field (Local State Authority)** | Makna di **AIVIS Web (Server State Authority)** | Transisi & Aturan Konsistensi |
| :--- | :--- | :--- | :--- |
| **`Local Only`** | Data baru tersimpan secara lokal di perangkat, belum masuk antrean outbox. | **Tidak berlaku di Backend.** Backend tidak mengetahui data lokal yang belum pernah dikirim. | Khusus keadaan lokal Mobile; tidak boleh dipaksakan menjadi status server. |
| **`Pending`** | Data siap dikirim dan sudah masuk `local_sync_outbox_jobs`. | Manifest Session/Evidence sudah diterima Backend, tetapi seluruh atau sebagian file Evidence masih menunggu upload/verifikasi. | Mendukung **partial synchronization** (`INV-03`, `INV-04`). |
| **`Syncing`** | Outbox lokal sedang aktif mengirim payload/file ke jaringan (terkunci agar tidak paralel ganda). | **Transien (bukan status persisten di `evidence_upload_states`) — `Approved` ([ADR-005](../07-decisions/ADR-005-backend-transient-syncing-state.md), `2026-12-20`; `Implementation Not Authorized`).** Status persisten backend: `Pending`, `Synced`, `Failed`, `Conflict`. | Prinsip retry, idempotency, locking, dan Hybrid `Conflict` recovery telah **`Approved`** ([ADR-006](../07-decisions/ADR-006-offline-sync-finalization-and-conflict-recovery.md), `2026-12-21`); detail terbuka (mis. *cycle-reset* retry, mapping permission Role Enum, UI/disposisi rekonsiliasi, penyimpanan fisik karantina/audit) belum ditutup. |
| **`Synced`** | **Hanya diset** setelah Mobile menerima acknowledgment resmi dari Backend pada `POST /api/v1/sync/sessions/{clientUuid}/finalize` (upload multipart ke private local staging `ADR-010` — bukan ack `Synced`). | Otoritas final: metadata, Point Results, atau file Evidence telah diterima, tervalidasi (`BR-111` / ekstensi, MIME, magic bytes, ukuran, SHA-256 saat `/finalize`), dan disimpan immutable (`ADR-006`, `ADR-007`). | `Local Submitted` (`Submitted` + `Pending`) bukan `Synced` (`INV-03`, `INV-04`). |
| **`Failed`** | Pengiriman lokal gagal atau belum terkonfirmasi (timeout, offline, `5xx`). **Mobile tidak boleh menyimpulkan status Server hanya dari timeout.** | Upload/verifikasi yang diterima server gagal (mis. SHA-256 tidak cocok / payload invalid), dicatat pada `evidence_upload_attempts`. | **Tidak pernah mengembalikan `Inspection Session Status` ke `In Progress`.** Rekonsiliasi via `GET /api/v1/sync/sessions/{clientUuid}/status` atau retry dengan `Idempotency-Key` sama. |
| **`Conflict`** | Entitas lokal ditandai konflik untuk resolusi aman tanpa menimpa data lokal maupun server. | Server mendeteksi benturan versi/status WO/submission immutable dan menolak dengan HTTP `409 Conflict`. | Server otoritatif; koreksi pasca-submit mengikuti **BR-112**. |

### 1.3 Pemisahan Tiga Representasi State Machine (Business vs. Mobile Local vs. Backend Server) `[Confirmed]` / `[Proposed]`

Agar **Local State Authority (Mobile)** dan **Server State Authority (Backend)** tidak pernah tercampur dalam satu transisi yang sama, state dimodelkan sebagai **tiga state machine terpisah**:

#### A. Inspection Session Status *(Domain Bisnis — Terpisah dari Sinkronisasi)* `[Confirmed]`
```mermaid
stateDiagram-v2
    [*] --> InProgress: Mulai Inspection Session
    InProgress --> Submitted: Validasi BR-111 Lulus (Result atau Exception + Alasan)
    note right of Submitted
        Gagal sinkronisasi / timeout TIDAK
        mengembalikan status ke In Progress.
        Koreksi pasca-submit hanya lewat BR-112.
    end note
```

#### B. Mobile Local Synchronization State *(AIVIS Field — Local State Authority)* `[Confirmed]` / `[Proposed]`
```mermaid
stateDiagram-v2
    [*] --> LocalOnly: Tersimpan lokal di perangkat (Mobile only)
    LocalOnly --> Pending: Masuk antrean outbox lokal
    Pending --> Syncing: Outbox worker mengirim payload/file
    Syncing --> Synced: Hanya setelah Official Backend Ack pada /finalize (ADR-006/ADR-010; verifikasi & immutability ADR-007 dipertahankan)
    Syncing --> Failed: Timeout / offline / 5xx (tidak membuktikan Backend gagal menerima)
    Failed --> Syncing: Rekonsiliasi GET /status atau retry idempoten
    Syncing --> Conflict: Respons HTTP 409 Conflict dari Backend (stop retry otomatis)
    Pending --> Conflict: Konflik terdeteksi saat rekonsiliasi
    Conflict --> ResolvedLocal: Server sudah Synced & payload identik -> Resolved / Server Acknowledged (metadata lokal)
    Conflict --> HumanReconciliation: Payload beda / WO batal / WO dialihkan (stop retry; Local Conflict Quarantine)
    note right of Synced
        Partial sync != keseluruhan Session Synced.
        Aggregat Session lokal hanya Synced setelah
        official ack Backend pada /finalize.
        Local Conflict Quarantine & Resolved / Server Acknowledged
        adalah metadata lokal — bukan status backend baru (ADR-006).
    end note
```

#### C. Backend Server Evidence / Sync State *(AIVIS Web — Server State Authority)* `[Proposed]` / `ADR-005 Approved`
*(Catatan: `Local Only` **tidak berlaku** di Backend; sesuai **`ADR-005`** (`2026-12-20`), **`Syncing` adalah status transien** selama proses backend berjalan dan **bukan** status persisten di `evidence_upload_states`. Status persisten backend hanya `Pending`, `Synced`, `Failed`, `Conflict`. Prinsip retry, idempotency, MySQL `8.4` LTS InnoDB row-level locking (`ADR-009` / `GAP-06`, bounded retry maks. `3`), `/finalize`, unified `audit_logs` (`D5.5`), dan Hybrid `Conflict` recovery (`GAP-01`) telah **`Approved`** melalui **`ADR-006`** (`2026-12-21`); detail operasional terbuka (*cycle-reset* retry, UI/disposisi rekonsiliasi, penyimpanan fisik karantina lokal mobile, & kategori konflik lain) tetap belum ditutup; `Implementation Not Authorized`.)*
```mermaid
stateDiagram-v2
    [*] --> PendingManifest: POST /sync/sessions diterima & BR-111 lolos (201 Created + Location)
    PendingManifest --> StagingUploaded: Direct multipart upload ke private local staging (ADR-010; route OPEN ES-OPEN-05; belum Synced)
    StagingUploaded --> SessionSynced: POST /sync/sessions/{uuid}/finalize lulus seluruh manifest & SHA-256 (Official Ack = Synced)
    StagingUploaded --> FileFailed: Gagal validasi ekstensi/MIME/magic bytes/size/SHA-256 (status Failed + private quarantine maks. 7 hari)
    FileFailed --> StagingUploaded: Retry multipart upload baru dengan Idempotency-Key
    PendingManifest --> ServerConflict: Benturan versi / WO dibatalkan / server aggregate sudah Synced (HTTP 409)
    StagingUploaded --> ServerConflict: Konflik terdeteksi saat finalisasi (HTTP 409)
    note right of PendingManifest
        Local Only tidak berlaku di Backend.
        Syncing bersifat transien di backend
        (bukan status persisten — ADR-005).
    end note
```

---

## 2. Inventaris Nama Status Diketahui & Kelengkapan Transition Guard (SSOT)

> **Aturan Sumber:** Nama status di bawah dicatat secara verbatim sesuai baseline domain yang tersedia. Kepemilikan daftar nama status **tidak otomatis** berarti seluruh *allowed transitions* dan *transition guards* sudah terkonfirmasi; **tidak ada state machine lengkap** yang dibuat untuk entitas yang aturan transisinya masih `[Pending Source Input]`.

### 2.1 Entitas dengan Status Vocabulary Verbatim yang Sudah Diketahui

| Entitas / Sub-Domain | Nama Status Verbatim (`[Confirmed]` sebagai Vocabulary) | Klasifikasi Status | Aturan Bisnis Terkonfirmasi (`[Confirmed]`) | Status Kelengkapan Transition Guard |
| :--- | :--- | :--- | :--- | :--- |
| **Inspection Request** | `Received`, `Need Information`, `Qualified`, `Rejected`, `Cancelled` | Core Business Status | **`INV-01`:** `Qualified` hanya berarti memenuhi syarat untuk quotation — **bukan** approved Project (`BP-01`). | Allowed transitions & guard rinci **`[Pending Source Input]`** (`OQ-06`). |
| **Quotation** | `Draft`, `Internal Review`, `Ready to Send`, `Sent`, `Accepted`, `Rejected`, `Expired` | Core Business Status *(terpisah dari `Quotation Internal Review`)* | **`INV-02`:** `Project` hanya dapat dibuat apabila `Quotation = Accepted` **AND** `Commercial Readiness = Verified`. | Allowed transitions & syarat transisi antar state **`[Pending Source Input]`** (`OQ-06`). |
| **Quotation Internal Review** | `Not Required`, `Pending`, `Approved`, `Returned`, `Rejected` | Sub-Status Internal Review Quotation *(terpisah dari `Quotation Status`)* | Mengatur status tinjauan internal penawaran sebelum dikirim ke Client (`BP-02`). | Allowed transitions & guard persetujuan internal **`[Pending Source Input]`** (`OQ-06`). |
| **Work Order** | `Draft`, `Assigned`, `Ready`, `Released`, `In Progress`, `Submitted`, `Completed`, `Cancelled` | Core Business Status | Dibuat & dirilis oleh Staff (`BP-03`), dieksekusi oleh Field Inspector (`BP-04`); Reinspection yang disetujui membuat Work Order baru (`INV-05`). | Allowed transitions penuh & role guard per transisi **`[Pending Source Input]`** (`OQ-06`). |
| **Inspection Session** | `In Progress`, `Submitted` | Core Business Status *(terpisah dari Synchronization Status)* | **`BR-111`** (`In Progress -> Submitted` wajib Result atau exception+alasan pada seluruh required point); **`BR-112`** (`Submitted` tidak kembali ke `In Progress` karena gagal sync; koreksi hanya lewat authorized revision). | **Terkonfirmasi penuh** (`BR-111`, `BR-112`, `INV-03`, `INV-04`). |
| **Synchronization** | `Local Only`, `Pending`, `Syncing`, `Synced`, `Failed`, `Conflict` | Technical Synchronization Status | `Local Only` khusus Mobile; `Synced` di Mobile hanya setelah official acknowledgment Backend (`INV-03`, `INV-04`); `Local Submitted` bukan server ack. Status persisten backend (`evidence_upload_states`): `Pending`, `Synced`, `Failed`, `Conflict`. | Mobile transitions terdokumentasi. Model **`Syncing` transien backend** (`ADR-005`) & **Hybrid `Conflict` recovery** ([ADR-006](../07-decisions/ADR-006-offline-sync-finalization-and-conflict-recovery.md), `2026-12-21`) telah **`Approved`** (`Implementation Not Authorized`). Kategori tindakan & permission rekonsiliasi: `RETAIN_LOCAL_QUARANTINE` (`conflict.retain_quarantine` — `project_coordinator`), `AUTHORIZE_REVISION` (`conflict.authorize_revision` — `technical_reviewer`), `REJECT_LOCAL_SUBMISSION` (`conflict.reject_submission` — `project_coordinator`), plus Event 1 `CONFLICT_TECHNICAL_REVIEW_RECORDED` (`conflict.review_technical` — `technical_reviewer`, `GAP-01`) (*bukan* status backend baru). *Cycle-reset* retry, UI rekonsiliasi, disposisi pasca rekonsiliasi, penyimpanan fisik karantina lokal mobile, & kategori konflik lain tetap terbuka. |
| **Finding Decision** | `Confirmed`, `Returned`, `Rejected`, `Escalated` | Finding Decision Outcome *(bukan lifecycle penuh `Finding`)* | Otoritas eksklusif Technical Reviewer; AI dilarang mengonfirmasi Finding atau menetapkan severity resmi; `Original Finding` tidak boleh ditimpa (`INV-06`). | Guard transisi per keputusan & kelanjutan lifecycle `Finding` **`[Pending Source Input]`** (`OQ-06`). |
| **Invoice** | `Draft`, `Issued`, `Partially Paid`, `Paid`, `Overdue`, `Cancelled` | Core Business Status | **`INV-09`:** Invoice dapat diterbitkan atas deposit, milestone, atau final billing terms tanpa menunggu final report selesai. | Allowed transitions & pemicu `Overdue` / `Cancelled` **`[Pending Source Input]`** (`OQ-06`). |
| **Payment** | `Pending Verification`, `Verified`, `Rejected` | Core Business Status | **`BR-113`:** Notification tidak menggantikan payment verification. | Allowed transitions & otorisasi verifikasi **`[Pending Source Input]`** (`OQ-06`). |

### 2.2 Entitas & Sub-Domain yang Lifecycle Status dan Guard-nya Masih `[Pending Source Input]`

| Entitas / Sub-Domain | Aturan Bisnis Terkonfirmasi (`[Confirmed]`) | Status Katalog Nama Status & Transition Guard |
| :--- | :--- | :--- |
| **Commercial Readiness** | `Verified` wajib dipenuhi bersama `Quotation = Accepted` sebelum Project dapat dibuat (`INV-02`). Setelah `Project` dibuat, status `Verified` **terkunci** (`DP-06`). | **Status utama diratifikasi (`DP-05`, `2026-12-22` — menyelesaikan konflik semantik DB/API `CR-004`):** tepat dua nilai, **`Pending Verification`** dan **`Verified`**. **`Need Information`** adalah **hasil attempt verifikasi** (bukan status utama; agregat tetap `Pending Verification` saat dokumen kurang; DB & API tidak boleh bertentangan). Jangan menambah `Rejected`/`Superseded`/`Invalidated` ke status utama tanpa keputusan baru. Re-verifikasi pra-`Project` hanya pasca penolakan/dokumen kurang; perubahan material pasca-`Accepted` butuh `Quotation` baru; tanpa TTL otomatis (`DP-06`). Append-only, maks. `1` `Verified` efektif (`DP-07a`). Verifier: `sales_account_officer` via `commercial_readiness.verify` + `SoD #2` diperluas `DP-07b`. **Tetap terbuka:** vocabulary eksak penolakan/attempt gagal, mekanisme transisi penolakan, enforcement fisik MySQL `8.4`, & koreksi loop diagram historis `UC-12` (`CR-004` non-semantik; gambar tidak diubah — [ADR-003](../07-decisions/ADR-003-commercial-readiness-verifications-table.md) `§4.1`–`§4.2`). |
| **Project** | Terbentuk hanya setelah guard `INV-02` terpenuhi (`1:1` dengan `Quotation` — `DP-04`); memiliki maksimal 1 main final Inspection Report (`INV-07`). | Lifecycle status & transition guard lengkap `Project` (`CR-020`), status `Commercial Document`, serta otorisasi mulai kerja terpisah tetap **`[Pending Source Input]`** / **ditunda ke `OQ-06` / `BD-02`** (`DP-08`; tanpa gate `SPK`). |
| **Asset** | Aset industri Client yang ditugaskan ke Project untuk inspeksi berkala. | **Approved Vocabulary Master Data (`Stage A3 Group A2`):** `AssetConditionStatus` (`not_inspected`, `good`, `fair`, `poor`, `critical`) & `AssetType` (`storage_tank`, `steel_structure`, `external_piping`, `industrial_platform`, `metal_stair_and_handrail`, `other`). *`Transition / Guard Not Yet Defined`* — lifecycle operasional Asset di luar enum Master Data tetap **`[Pending Source Input]`** (`OQ-06`). |
| **Client Company & Site *(Master Data)*** | Isolasi tenant berbasis **`client_id`** *fail-closed* (`Rule #20`, `Stage A3 Group A3`). | **Approved Vocabulary Master Data (`Stage A3 Group A2`):** `ClientCompanyStatus` (`active`, `inactive`, `suspended`) & `SiteStatus` (`active`, `inactive`, `decommissioned`). *`Transition / Guard Not Yet Defined`*. |
| **Inspection Plan** | Mendefinisikan required `Inspection Points` dalam Project (`BR-111`). | Lifecycle status & transition guard Inspection Plan **`[Pending Source Input]`** (`OQ-06`). |
| **Inspection Point Exception (`exception_status`)** | Wajib terisi bersama `exception_reason` saat `result_outcome` = `Not Accessible` \| `Not Applicable` (`BR-111`, `UDQ-04B`); **tidak** mengubah `result_outcome` otomatis. | **Approved Vocabulary (`Stage A3 Group D`):** `Pending Review`, `Accepted`, `Rejected`, `Resolved` *(terpisah dari `result_outcome` & `exception_reason`)*. **`Transition / Guard Not Yet Defined`** — urutan transisi, guard, aktor per transisi, & terminal state **belum ditetapkan**. |
| **Finding *(Full Lifecycle)* & Technical Review** | Konfirmasi formal & penetapan **`formal_severity`** hanya oleh `Technical Reviewer` (AI dilarang); `Original Finding` tidak boleh ditimpa (`INV-06`); revisi hasil mengikuti `BR-112`. | **Approved Vocabulary (`Stage A3 Group E`):** `formal_severity` = `Low`, `Medium`, `High`, `Critical` *(terpisah dari `AssetConditionStatus` & `exception_status`)*. Ambang teknis, konsekuensi operasional, lifecycle penuh `Finding` (di luar `Finding Decision`), status `Technical Review`, serta transisi/guard **`Transition / Guard Not Yet Defined` / `[Pending Source Input]`** (`OQ-06`). |
| **Inspection Report & Report Version** | Tepat 1 main final report per Project (`INV-07`); revisi menghasilkan versi baru tanpa menimpa versi lama (`INV-08`). | Lifecycle status `Inspection Report` & `Report Version` **`[Pending Source Input]`** (`OQ-06`). |
| **Reinspection Request** | Objek bisnis tersendiri dengan Coverage Review, Commercial Decision, Approval atau Rejection; jika disetujui menghasilkan Work Order & Inspection Session baru (`INV-05`) tanpa menimpa Original Finding (`INV-06`). | Status eksplisit & transition guard `Reinspection Request` **`[Pending Source Input]`** (`OQ-06`). |
| **AI Preliminary Analysis** | Jalur advisory terpisah **khusus untuk evaluasi dataset/fixture uji terisolasi** yang lolos `Privacy Gate` fail-closed (tidak berlaku untuk Original Evidence klien — `ADR-001`; tanpa `evidence_id` klien). Contoh ilustratif state: `queued` / `completed` / `failed` (`[Proposed Example — Not Official Enum]`); **nol** transisi ke `Finding` terkonfirmasi atau `formal_severity` resmi. | Pagar AI `[Confirmed]`; batas evaluasi uji terisolasi `ADR-001`; finalisasi enum teknis & keputusan provider pada Phase 4 (`DD-01`..`DD-03` `[Pending Decision]`). |


### 2.3 Domain Status Tambahan `ADR-010` (`ES-023`, `ES-039` — Terpisah dari `evidence_upload_states` & `sync_receipts`)

| Sub-Domain | Nilai Status Verbatim (`ADR-010` — `Implementation Not Authorized`) | Pemisahan Otoritas |
| :--- | :--- | :--- |
| **Mobile Local Binary Availability (`ES-023`)** | `Present` \| `Deleted Locally` | Khusus perangkat Mobile; tidak menambah `Deleted` ke Backend `evidence_upload_states` dan tidak mengubah `Synced`. |
| **Administrative Recovery Record (`ES-039`)** | `PENDING_REVIEW` \| `ACCEPTED_AS_ADMINISTRATIVE_RECORD` \| `REJECTED` | Domain terpisah (`device_audit_recovery.create`/`approve`, creator ≠ approver); penerimaan hanya mengonfirmasi kelengkapan laporan administratif, bukan kebenaran event perangkat asli; tidak membuat `sync_receipt`. |

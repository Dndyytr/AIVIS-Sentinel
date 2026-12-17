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
| **`Syncing`** | Outbox lokal sedang aktif mengirim payload/file ke jaringan (terkunci agar tidak paralel ganda). | **Opsional / `[Pending Decision]`** (`OQ-12`: apakah Backend menyimpan state transien atau langsung `Pending -> Synced/Failed`). | Tidak memaksakan status lokal menjadi status server. |
| **`Synced`** | **Hanya diset** setelah Mobile menerima acknowledgment resmi dari Backend (per file dari `/upload` dan agregat Session penuh dari `/finalize`). | Otoritas final: metadata, Point Results, atau file Evidence telah diterima, tervalidasi (`BR-111` / SHA-256), dan disimpan immutable. | `Local Submitted` (`Submitted` + `Pending`) bukan `Synced` (`INV-03`, `INV-04`). |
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
    Syncing --> Synced: Hanya setelah Official Backend Ack (/upload per file & /finalize agregat)
    Syncing --> Failed: Timeout / offline / 5xx (tidak membuktikan Backend gagal menerima)
    Failed --> Syncing: Rekonsiliasi GET /status atau retry idempoten
    Syncing --> Conflict: Respons HTTP 409 Conflict dari Backend
    Pending --> Conflict: Konflik terdeteksi saat rekonsiliasi
    note right of Synced
        Partial sync != keseluruhan Session Synced.
        Aggregat Session lokal hanya Synced setelah
        official ack Backend pada /finalize.
    end note
```

#### C. Backend Server Evidence / Sync State *(AIVIS Web — Server State Authority)* `[Proposed]` / `[Pending Decision]`
*(Catatan: `Local Only` **tidak berlaku** di Backend; state transien `Syncing` di sisi Server tetap **`[Pending Decision]`** — `OQ-12`. Alur ini membedakan penerimaan manifest/metadata, verifikasi upload Evidence per file di `evidence_upload_states`, dan acknowledgment agregat Session melalui `/finalize`.)*
```mermaid
stateDiagram-v2
    [*] --> PendingManifest: POST /sync/sessions diterima & BR-111 lolos (manifest Evidence terdaftar)
    PendingManifest --> FileVerified: POST /evidence/{uuid}/upload lulus SHA-256 (per file = Synced)
    PendingManifest --> FileFailed: Upload diterima server tetapi gagal validasi / SHA-256 mismatch (per file = Failed)
    FileFailed --> FileVerified: Retry upload valid dengan Idempotency-Key
    FileVerified --> SessionSynced: POST /sync/sessions/{uuid}/finalize lulus seluruh manifest (Official Ack = Synced)
    PendingManifest --> ServerConflict: Benturan versi / WO dibatalkan / server aggregate sudah Synced (HTTP 409)
    FileVerified --> ServerConflict: Konflik terdeteksi saat finalisasi (HTTP 409)
    note right of PendingManifest
        Local Only tidak berlaku di Backend.
        State transien Syncing di server masih
        [Pending Decision] (OQ-12).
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
| **Synchronization** | `Local Only`, `Pending`, `Syncing`, `Synced`, `Failed`, `Conflict` | Technical Synchronization Status | `Local Only` khusus Mobile; `Synced` di Mobile hanya setelah official acknowledgment Backend (`INV-03`, `INV-04`); `Local Submitted` bukan server ack. | Mobile transitions terdokumentasi; state transien `Syncing` di Backend **`[Pending Decision]`** (`OQ-12`, `TD-11`). |
| **Finding Decision** | `Confirmed`, `Returned`, `Rejected`, `Escalated` | Finding Decision Outcome *(bukan lifecycle penuh `Finding`)* | Otoritas eksklusif Technical Reviewer; AI dilarang mengonfirmasi Finding atau menetapkan severity resmi; `Original Finding` tidak boleh ditimpa (`INV-06`). | Guard transisi per keputusan & kelanjutan lifecycle `Finding` **`[Pending Source Input]`** (`OQ-06`). |
| **Invoice** | `Draft`, `Issued`, `Partially Paid`, `Paid`, `Overdue`, `Cancelled` | Core Business Status | **`INV-09`:** Invoice dapat diterbitkan atas deposit, milestone, atau final billing terms tanpa menunggu final report selesai. | Allowed transitions & pemicu `Overdue` / `Cancelled` **`[Pending Source Input]`** (`OQ-06`). |
| **Payment** | `Pending Verification`, `Verified`, `Rejected` | Core Business Status | **`BR-113`:** Notification tidak menggantikan payment verification. | Allowed transitions & otorisasi verifikasi **`[Pending Source Input]`** (`OQ-06`). |

### 2.2 Entitas & Sub-Domain yang Lifecycle Status dan Guard-nya Masih `[Pending Source Input]`

| Entitas / Sub-Domain | Aturan Bisnis Terkonfirmasi (`[Confirmed]`) | Status Katalog Nama Status & Transition Guard |
| :--- | :--- | :--- |
| **Commercial Readiness** | `Verified` wajib dipenuhi bersama `Quotation = Accepted` sebelum Project dapat dibuat (`INV-02`). | Nama status selain `Verified` **`[Pending Source Input]`** (`OQ-06`); skema penyimpanan **`[Pending Decision]`** (`OQ-09`). |
| **Project** | Terbentuk hanya setelah guard `INV-02` terpenuhi; memiliki maksimal 1 main final Inspection Report (`INV-07`). | Lifecycle status & transition guard lengkap Project **`[Pending Source Input]`** (`OQ-06`). |
| **Asset** | Aset industri Client yang ditugaskan ke Project untuk inspeksi berkala. | Lifecycle status Asset (bila digunakan) **`[Pending Source Input]`** (`OQ-06`). |
| **Inspection Plan** | Mendefinisikan required `Inspection Points` dalam Project (`BR-111`). | Lifecycle status & transition guard Inspection Plan **`[Pending Source Input]`** (`OQ-06`). |
| **Finding *(Full Lifecycle)* & Technical Review** | Konfirmasi formal & severity resmi hanya oleh Technical Reviewer; `Original Finding` tidak boleh ditimpa (`INV-06`); revisi hasil mengikuti `BR-112`. | Lifecycle penuh `Finding` (di luar `Finding Decision`), status `Technical Review`, serta level severity resmi **`[Pending Source Input]`** (`OQ-06`). |
| **Inspection Report & Report Version** | Tepat 1 main final report per Project (`INV-07`); revisi menghasilkan versi baru tanpa menimpa versi lama (`INV-08`). | Lifecycle status `Inspection Report` & `Report Version` **`[Pending Source Input]`** (`OQ-06`). |
| **Reinspection Request** | Objek bisnis tersendiri dengan Coverage Review, Commercial Decision, Approval atau Rejection; jika disetujui menghasilkan Work Order & Inspection Session baru (`INV-05`) tanpa menimpa Original Finding (`INV-06`). | Status eksplisit & transition guard `Reinspection Request` **`[Pending Source Input]`** (`OQ-06`). |
| **AI Preliminary Analysis** | Jalur advisory terpisah (contoh ilustratif: `queued` / `completed` / `failed` — `[Proposed Example — Not Official Enum]`); **nol** transisi ke `Finding` terkonfirmasi atau `severity` resmi. | Pagar AI `[Confirmed]`; finalisasi enum teknis pada Phase 4 (`DD-01`..`DD-03`). |

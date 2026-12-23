# Business Processes — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Baseline 7 Business Process resmi (`BP-01` s.d. `BP-07`), keterkaitan alur tingkat tinggi, objek `Reinspection Request`, serta penandaan eksplisit detail aktivitas yang masih `[Pending Source Input]`.
> **Koreksi Sumber Diagram:** Delapan Activity Diagram JPG terdahulu di direktori induk terhenti sebelum selesai dan **tidak** digunakan untuk mengekstrak aktivitas, aktor, decision, atau status final. Dokumen ini hanya mendokumentasikan baseline yang terkonfirmasi di Master Plan Revision 1.2 Final Candidate v2.

---

## 1. Peta Alur Tingkat Tinggi (`BP-01` s.d. `BP-07`) `[Confirmed]`

```mermaid
flowchart LR
    BP01["BP-01<br/>Client Acquisition &<br/>Inspection Request"] --> BP02["BP-02<br/>Quotation &<br/>Project Approval"]
    BP02 -->|"Quotation = Accepted AND<br/>Commercial Readiness = Verified"| BP03["BP-03<br/>Inspection Project<br/>Planning"]
    BP03 --> BP04["BP-04<br/>Field Inspection &<br/>Evidence (Offline-First)"]
    BP04 -->|"Backend Official Ack<br/>(Synced)"| BP05["BP-05<br/>Finding Management &<br/>Technical Review"]
    BP05 --> BP06["BP-06<br/>Inspection Report &<br/>Client Delivery"]
    BP02 -.->|"Deposit / Milestone / Final Terms"| BP07A["BP-07 (Billing)<br/>Invoice & Payment"]
    BP06 --> BP07A
    BP05 -->|"Original Finding Immutable"| BP07B["BP-07 (Reinspection)<br/>Reinspection Request"]
    BP07B -->|"Approved -> New WO & Session"| BP03
```

---

## 2. Katalog 7 Business Process Baseline

### BP-01 — Client Acquisition & Inspection Request `[Confirmed]`
- **Tujuan Terkonfirmasi:** Mengelola akuisisi & onboarding Client melalui controlled account provisioning serta penerimaan dan kualifikasi Inspection Request.
- **Aturan & Invariant Kunci:**
  - `INV-01`: `Qualified Inspection Request` hanya berarti memenuhi syarat untuk quotation — **bukan** Project yang disetujui.
  - Tidak ada pendaftaran publik bebas untuk akun Client.
- **Detail Aktivitas, Aktor Sub-Role, & Decision Points Rinci:** `[Pending Source Input]` (`OQ-07`, `OQ-08` — menunggu sumber tertulis resmi `BD-02`).

### BP-02 — Quotation & Project Approval `[Confirmed]`
- **Tujuan Terkonfirmasi:** Penyusunan dan persetujuan Quotation, verifikasi Commercial Readiness, serta persetujuan pembentukan Project.
- **Aturan & Invariant Kunci:**
  - `INV-02`: `Project` hanya dapat dibuat jika **`Quotation = Accepted`** **AND** **`Commercial Readiness = Verified`**.
  - Penyimpanan `Commercial Readiness` menggunakan tabel terpisah **`commercial_readiness_verifications`** (`ADR-003`), dengan keputusan bisnis `DP-01`–`DP-09` diratifikasi pada `2026-12-22` (tanpa `PO`/`DP`/`SPK` wajib baku, metadata-only di tahap awal/VS1, pemisahan tegas dari `Invoice`/`Payment` `BP-07`, kardinalitas `1:1` `Quotation → 0..1 Project`, `Verified` terkunci pasca-`Project`; lihat [ADR-003](../07-decisions/ADR-003-commercial-readiness-verifications-table.md) `§4.1`). Detail teknis fisik MySQL `8.4`, vocab penolakan, skema audit komersial, & kebijakan PDF bila upload dibuka kelak tetap terbuka (`OQ-09`).
- **Detail Aktivitas & Decision Points Rinci:** `[Pending Source Input]` (`OQ-08`).

### BP-03 — Inspection Project Planning `[Confirmed]`
- **Tujuan Terkonfirmasi:** Menyiapkan struktur operasional Project: registrasi Asset terkait Project, pembuatan Inspection Plan beserta daftar required Inspection Points, serta pembuatan dan rilis Work Order kepada Field Inspector.
- **Detail Aktivitas & Decision Points Rinci:** `[Pending Source Input]` (`OQ-08`).

### BP-04 — Field Inspection & Evidence `[Confirmed]`
- **Tujuan Terkonfirmasi:** Penerimaan Work Order oleh Field Inspector pada AIVIS Field, pelaksanaan Inspection Session secara offline-first, perekaman Result/Exception dan pengambilan Original Evidence immutable, hingga sinkronisasi ke Backend dan penerimaan acknowledgment resmi.
- **Aturan & Invariant Kunci:**
  - `BR-111`: Setiap required Inspection Point wajib memiliki Result atau exception status yang valid beserta alasan sebelum Session disubmit.
  - `INV-03`: `Local Submitted` bukan server acknowledgment.
  - `INV-04`: `Synced` hanya diberikan setelah Backend menerima dan memvalidasi data (termasuk dukungan partial synchronization).
  - Original Evidence bersifat immutable; Annotation disimpan terpisah.
  - `Inspection Session Status` (`In Progress`, `Submitted`) terpisah tegas dari `Synchronization Status` (`Local Only`, `Pending`, `Syncing`, `Synced`, `Failed`, `Conflict`).
- **Detail Aktivitas & Exception Flow Tambahan:** `[Pending Source Input]` (`OQ-08`).

### BP-05 — Finding Management & Technical Review `[Confirmed]`
- **Tujuan Terkonfirmasi (Pemisahan Alur Produksi vs. Evaluasi AI Terisolasi):**
  1. **Alur Operasional Produksi (Finding & Technical Review):** Pengelolaan Finding dari hasil inspeksi, penelaahan Inspection Results, Original Evidence klien, dan Manual Annotation (Inspector/Reviewer) oleh Technical Reviewer untuk konfirmasi formal Finding dan penetapan severity resmi (`INV-06`), serta authorized revision pasca-submit (`BR-112`). AI Preliminary Analysis **tidak menjadi bagian dari alur produksi yang memproses Original Evidence klien**.
  2. **Evaluasi Internal Visual Intelligence Terisolasi (`ADR-001` / `[Proposed]` / `[Pending Decision]` `DD-01`..`DD-03`):** Eksekusi Preliminary Visual Screening AI (*advisory-only*) hanya dijalankan secara internal pada dataset/fixture uji terisolasi yang memenuhi kebijakan privasi/training provider dan lolos `Privacy Gate` fail-closed (`mayTrainOnYourPrompts = true` hanya data sintetis/publik; `mayTrainOnYourPrompts = false` terverifikasi & disetujui untuk data non-sensitif internal).
- **Aturan & Invariant Kunci:**
  - `BR-112`: Hasil yang telah disubmit hanya boleh dikoreksi melalui authorized revision dengan mempertahankan versi dan riwayat.
  - `INV-06`: `Original Finding` tidak boleh ditimpa.
  - `ADR-001` & Pagar AI: Original Evidence klien dan data rahasia industri dilarang keras dikirim kepada provider/model AI mana pun; AI hanya bersifat *advisory-only* (tidak pernah mengonfirmasi Finding, menentukan severity resmi, menyatakan asset fitness, atau menggantikan Technical Reviewer; `AI confidence score` ≠ `Finding severity`).
- **Detail Aktivitas & Alur Revisi Rinci:** `[Pending Source Input]` (`OQ-08`). *(Tidak ada BP ID baru yang ditambahkan di dokumen ini.)*

### BP-06 — Inspection Report & Client Delivery `[Confirmed]`
- **Tujuan Terkonfirmasi:** Penyusunan laporan inspeksi resmi, pengelolaan revisi laporan, dan pengiriman terkendali kepada Client melalui Client Portal.
- **Aturan & Invariant Kunci:**
  - `INV-07`: Tepat **satu main final report** untuk setiap `Project`.
  - `INV-08`: Setiap `Report revision` menghasilkan **Report Version baru** (versi sebelumnya tidak ditimpa).
- **Detail Aktivitas Approval & Delivery Rinci:** `[Pending Source Input]` (`OQ-08`).

### BP-07 — Invoice, Payment & Reinspection `[Confirmed]`
Proses ini mencakup dua cabang utama yang sudah terkonfirmasi di Master Plan:

#### Cabang Keuangan (Invoice & Payment) `[Confirmed]`
- **Aturan & Invariant Kunci:**
  - `INV-09`: `Invoice` dapat diterbitkan berdasarkan **deposit, milestone, atau final billing terms** — tidak harus menunggu final report selesai.
  - `BR-113` / `INV-10`: Notification hanya informasional dan tidak menggantikan verifikasi pembayaran atau keputusan resmi.
- **Detail Aktivitas Penagihan & Rekonsiliasi Pembayaran:** `[Pending Source Input]` (`OQ-08`).

#### Cabang Reinspection (`Reinspection Request` sebagai Objek Bisnis Tersendiri) `[Confirmed]`
Reinspection **tidak** dimodelkan sebagai relasi langsung `Finding -> Work Order`, melainkan melalui objek bisnis tersendiri **`Reinspection Request`**:

```mermaid
flowchart LR
    OF["Original Finding<br/>(Immutable — Tidak Ditimpa)"] --> RR["Reinspection Request<br/>(Original Finding Ref, Requesting Party,<br/>Request Reason)"]
    RR --> CR["Coverage Review &<br/>Commercial Decision"]
    CR -->|"Rejected"| RJ["Reinspection Request Rejected<br/>(Closed + Audit Trail)"]
    CR -->|"Approved"| AP["Reinspection Request Approved"]
    AP --> NWO["New Work Order<br/>(Linked to Reinspection Request)"]
    NWO --> NS["New Inspection Session<br/>(Linked to New WO & Reinspection Request)"]
    NS --> NF["Follow-up Verification /<br/>New Finding Record"]
```

- **Atribut Domain Wajib `Reinspection Request` `[Confirmed]`:**
  1. `Original Finding Reference`
  2. `Requesting Party`
  3. `Request Reason`
  4. `Coverage Review`
  5. `Commercial Decision`
  6. `Approval atau Rejection`
  7. `New Work Order Linkage`
  8. `New Inspection Session Linkage`
- **Aturan & Invariant Kunci:** `INV-05` (menggunakan Work Order dan Inspection Session baru), `INV-06` (`Original Finding` tidak boleh ditimpa).
- **Detail Transisi Status Eksak `Reinspection Request`:** `[Pending Source Input]` (`OQ-06`).

---

## 3. Lintas Proses — Notification & Audit Trail `[Confirmed]`

- **Notification (`BR-113`, `INV-10`):** Berjalan lintas `BP-01`..`BP-07` secara informasional murni; tidak menggantikan approval, keputusan bisnis, verifikasi pembayaran, atau acknowledgment sinkronisasi.
- **Audit Trail (`BR-114`, `INV-11`):** Mencatat seluruh peristiwa bisnis dan keamanan penting lintas `BP-01`..`BP-07` serta dilindungi dari pengubahan dan penghapusan melalui fungsi operasional biasa.

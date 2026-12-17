# Use Cases — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Indeks katalog Use Case proyek beserta status provenance dan pemetaannya terhadap `BP-01`..`BP-07` dan 10 area pemodelan prioritas.
> **Koreksi Sumber Diagram (`Generated Draft / Incomplete — Non-authoritative`):** Dua puluh dua Sequence Diagram JPG (`UC-05` s.d. `UC-26`) di direktori induk merupakan hasil generasi visual pemodelan terdahulu yang dihentikan sebelum selesai. Gambar-gambar tersebut **bukan sumber bisnis resmi**, tidak lengkap, dipertahankan di lokasi arsip asal (tidak disalin/dipindahkan/diedit/dihapus), dan **tidak** diekstrak menjadi interaksi/aktor/requirement final di dokumen ini.

---

## 1. Status Baseline Use Case

| Rentang / Cakupan | Konteks Historis | Status Sumber Saat Ini | Kebijakan Dokumentasi Wave 1 |
| :--- | :--- | :--- | :--- |
| **`Approximately 42 historical baseline Use Cases; exact inventory pending source input`** | Konteks proyek historis menyebut sekitar 42 baseline Use Case (dan pembahasan sebelumnya sempat mencakup sebagian alur Sequence Diagram), namun belum terdapat inventaris katalog tertulis final yang terverifikasi. | **`[Pending Source Input]`** (`OQ-02`, gate `BD-02`). Katalog tertulis resmi Use Case belum tersedia di workspace. | **Dilarang mengarang ID, jumlah final, judul, atau alur Use Case.** Tabel di bawah memetakan ruang lingkup fungsional terkonfirmasi dari Master Plan Revision 1.2 ke 7 Business Process (`BP-01`..`BP-07`) sambil menampung slot impor resmi `UC-*` saat sumber tertulis dipasok. |

---

## 2. Pemetaan Kapabilitas Terkonfirmasi per Business Process (Menunggu Pengikatan ID `UC-*`)

| Business Process | Cakupan Kapabilitas Terkonfirmasi (dari Master Plan Rev 1.2) | Aktor Utama Terkonfirmasi | Slot ID `UC-*` Resmi | Klasifikasi |
| :--- | :--- | :--- | :--- | :--- |
| **Lintas Proses (Auth & Akun)** | Login Web (Fortify: Email Verification, 2FA, Password Confirmation, Reset Password; tanpa Public Registration/Passkeys), Controlled Account Provisioning Staff & Client, Login/Logout Mobile API terikat perangkat (`TD-02`), manajemen RBAC & isolasi Client Portal. | Staff, Field Inspector, Technical Reviewer, Client | `[Pending Source Input]` | `[Confirmed]` *(konfigurasi Fortify `[Verified]`; ID UC pending)* |
| **BP-01** | Akuisisi Client, pengajuan Inspection Request, dan kualifikasi Inspection Request (`Qualified` ≠ approved Project — `INV-01`). | Staff, Client | `[Pending Source Input]` | `[Confirmed]` *(rincian langkah & ID UC pending)* |
| **BP-02** | Pembuatan/persetujuan Quotation (`Accepted`), verifikasi `Commercial Readiness` (`Verified`), dan gerbang persetujuan pembuatan Project (`INV-02`). | Staff, Client | `[Pending Source Input]` | `[Confirmed]` *(rincian langkah & ID UC pending)* |
| **BP-03** | Pembuatan Inspection Project, pendaftaran Asset, pembuatan Inspection Plan & required Inspection Points, serta pembuatan & rilis Work Order. | Staff | `[Pending Source Input]` | `[Confirmed]` *(rincian langkah & ID UC pending)* |
| **BP-04** | Penerimaan Work Order pada AIVIS Field, eksekusi Inspection Session offline (`In Progress` → `Submitted` dengan validasi `BR-111`), pengambilan Original Evidence immutable (kamera / drone opsional), penyimpanan offline, partial sync & retry idempoten, finalisasi `/finalize`, dan review Result/Evidence di Staff Portal. | Field Inspector, Staff | `[Pending Source Input]` | `[Confirmed]` *(rincian langkah & ID UC pending)* |
| **BP-05** | Pencatatan Annotation terpisah, eksekusi Preliminary Visual Screening AI (*advisory-only*), manajemen Finding, Technical Review & konfirmasi formal + penetapan severity resmi oleh Technical Reviewer (`INV-06`), serta authorized revision pasca-submit (`BR-112`). | Staff, Technical Reviewer, Visual Intelligence (advisory) | `[Pending Source Input]` | `[Confirmed]` *(rincian langkah & ID UC pending)* |
| **BP-06** | Penyusunan 1 main final Inspection Report per Project (`INV-07`), pembuatan Report Version baru pada setiap revisi (`INV-08`), dan pengiriman terkendali ke Client Portal. | Staff, Technical Reviewer, Client | `[Pending Source Input]` | `[Confirmed]` *(rincian langkah & ID UC pending)* |
| **BP-07 (Billing)** | Penerbitan Invoice (deposit, milestone, atau final billing terms — `INV-09`) dan verifikasi pembayaran. | Staff, Client | `[Pending Source Input]` | `[Confirmed]` *(rincian langkah & ID UC pending)* |
| **BP-07 (Reinspection)** | Pengajuan `Reinspection Request` (merujuk `Original Finding` immutable — `INV-06`), Coverage Review, Commercial Decision, Approval/Rejection, dan pembuatan `Work Order` + `Inspection Session` baru (`INV-05`). | Client / Staff, Technical Reviewer, Field Inspector | `[Pending Source Input]` | `[Confirmed]` *(rincian langkah & ID UC pending)* |
| **Lintas Proses (Notification & Audit)** | Pengiriman Notification informasional (`BR-113`, `INV-10`), pencatatan & pembacaan berwenang atas Audit Trail terlindungi (`BR-114`, `INV-11`), serta dashboard operasional & Client. | Staff, Client | `[Pending Source Input]` | `[Confirmed]` *(rincian langkah & ID UC pending)* |

---

## 3. Strategi Pemodelan (Tanpa Fase UML Berulang) `[Confirmed]`

- Tidak dibuat 1 Sequence Diagram per Use Case tanpa alasan implementasi khusus.
- Pemodelan interaksi mendalam difokuskan pada 10 area prioritas langsung di dokumen arsitektur Markdown terkait (`AUTHENTICATION-AUTHORIZATION.md`, `DATABASE-DESIGN.md`, `API-CONTRACT.md`, `MOBILE-OFFLINE-SYNC.md`, `EVIDENCE-STORAGE.md`, `VISUAL-INTELLIGENCE.md`).
- Setelah katalog tertulis Use Case dipasok pada gate `BD-02`, tabel pada Bagian 2 akan diikat secara verbatim ke daftar ID `UC-*` resmi yang terverifikasi (sekitar 42 baseline historis; inventaris eksak menunggu sumber) beserta tautannya di [REQUIREMENT-TRACEABILITY.md](./REQUIREMENT-TRACEABILITY.md).

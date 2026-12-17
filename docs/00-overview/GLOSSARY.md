# Glossary — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Kamus istilah domain, akronim, dan definisi status eksak yang digunakan lintas AIVIS Web, AIVIS Field, Visual Intelligence, dan dokumentasi proyek.
> **Aturan Keras:** Nama status resmi dari sumber dipertahankan secara verbatim; tidak ada normalisasi diam-diam. Istilah/status yang belum memiliki sumber tertulis resmi ditandai `[Pending Source Input]`.

---

## 1. Istilah Produk & Domain Utama

| Istilah | Klasifikasi | Definisi Resmi |
| :--- | :--- | :--- |
| **AIVIS Sentinel** | `[Confirmed]` | Sistem terintegrasi visual inspection dan periodic visual condition monitoring aset industri untuk perusahaan representatif. |
| **AIVIS Web** | `[Confirmed]` | Aplikasi web (`aivis-web/`) yang menyediakan Staff Portal dan Client Portal. |
| **AIVIS Field** | `[Confirmed]` | Aplikasi mobile Flutter offline-first (`aivis_mobile/`) untuk pelaksanaan inspeksi lapangan, pengambilan Evidence, dan sinkronisasi ke Backend. |
| **Visual Intelligence** | `[Confirmed]` | Modul Computer Vision dan Preliminary Visual Screening berbasis `laravel/ai` v1.6.0 untuk indikasi visual awal terkait korosi yang bersifat *advisory-only*. |
| **Inspection Request** | `[Confirmed]` | Permintaan inspeksi visual dari atau untuk Client (`BP-01`). Status `Qualified` hanya berarti memenuhi syarat untuk quotation, bukan Project yang disetujui (`INV-01`). |
| **Quotation** | `[Confirmed]` | Penawaran komersial atas Inspection Request (`BP-02`). |
| **Commercial Readiness** | `[Confirmed]` | Prasyarat kesiapan komersial yang wajib berstatus `Verified` bersama `Quotation = Accepted` sebelum Project dapat dibuat (`INV-02`). Bentuk skema penyimpanannya masih `[Pending Decision]` (`OQ-09`). |
| **Inspection Project (Project)** | `[Confirmed]` | Proyek inspeksi resmi yang hanya dapat dibuat ketika `Quotation = Accepted` dan `Commercial Readiness = Verified`. |
| **Asset** | `[Confirmed]` | Aset industri milik Client yang menjadi objek inspeksi visual dan pemantauan kondisi visual berkala. |
| **Inspection Plan** | `[Confirmed]` | Rencana inspeksi untuk suatu Project yang mendefinisikan daftar required **Inspection Points**. |
| **Inspection Point** | `[Confirmed]` | Titik pemeriksaan visual terdefinisi pada Inspection Plan. Setiap required Inspection Point wajib memiliki Result atau exception status yang valid beserta alasan sebelum Session disubmit (`BR-111`). |
| **Work Order (WO)** | `[Confirmed]` | Perintah kerja inspeksi yang dibuat, dirilis oleh Staff, dan diterima oleh Field Inspector pada AIVIS Field. Reinspection menghasilkan Work Order baru (`INV-05`). |
| **Inspection Session** | `[Confirmed]` | Sesi pelaksanaan inspeksi lapangan untuk suatu Work Order. Memiliki status bisnis terpisah (`In Progress`, `Submitted`) dari status sinkronisasi. |
| **Original Evidence (Evidence)** | `[Confirmed]` | Berkas citra/media visual asli hasil pengambilan lapangan (kamera mobile, drone opsional, atau upload) beserta metadata akuisisi. Bersifat **immutable**. |
| **Annotation** | `[Confirmed]` | Objek anotasi visual (markup, koordinat, catatan review, atau indikasi advisory AI) yang disimpan **terpisah** dari Original Evidence. |
| **Finding** | `[Confirmed]` | Temuan kondisi visual dari hasil inspeksi. Konfirmasi formal dan penetapan severity resmi adalah otoritas eksklusif Technical Reviewer; Original Finding tidak boleh ditimpa (`INV-06`). |
| **Technical Review** | `[Confirmed]` | Proses penelaahan dan keputusan teknis resmi oleh Technical Reviewer atas Inspection Results, Evidence, AI Preliminary Analysis, dan Findings (`BP-05`). |
| **AI Preliminary Analysis** | `[Confirmed]` | Hasil screening visual awal oleh AI untuk indikasi korosi; bersifat *advisory-only* dan bukan konfirmasi Finding maupun severity resmi. |
| **AI Confidence Score** | `[Confirmed]` | Nilai tingkat keyakinan model AI atas indikasi visual awal; **bukan** `Finding severity`. |
| **Inspection Report** | `[Confirmed]` | Laporan inspeksi resmi untuk Client. Terdapat tepat **satu main final report** per Project (`INV-07`); setiap revisi menghasilkan **Report Version baru** (`INV-08`). |
| **Reinspection Request** | `[Confirmed]` | Objek bisnis tersendiri yang menjembatani Original Finding dengan permintaan inspeksi ulang, mencakup referensi Original Finding, Requesting Party, Request Reason, Coverage Review, Commercial Decision, Approval/Rejection, serta linkage ke Work Order dan Inspection Session baru. |
| **Invoice & Payment** | `[Confirmed]` | Penagihan berdasarkan deposit, milestone, atau final billing terms (tidak harus menunggu final report selesai — `INV-09`) beserta verifikasi pembayarannya (`BP-07`). |
| **Notification** | `[Confirmed]` | Pemberitahuan sistem yang murni bersifat informasional; tidak menggantikan approval, business decision, payment verification, atau synchronization acknowledgment (`BR-113`, `INV-10`). |
| **Audit Trail** | `[Confirmed]` | Catatan jejak audit aktivitas penting yang dilindungi dari pengubahan dan penghapusan melalui fungsi operasional biasa (`BR-114`, `INV-11`). |

---

## 2. Istilah Sinkronisasi & Otoritas Data

| Istilah | Klasifikasi | Definisi |
| :--- | :--- | :--- |
| **Local State Authority** | `[Recommended]` / `[Pending Decision]` (`TD-07`, `TD-11`) | Rancangan penyimpanan lokal di perangkat AIVIS Field (rekomendasi `TD-07`..`TD-09`: Drift/SQLite + app-private file vault + `flutter_secure_storage` + `GetStorage` untuk preferensi ringan non-sensitif saja; seluruh paket belum terpasang di `pubspec.yaml`) yang mengelola state lokal inspeksi, status upload lokal, outbox, dan percobaan kirim. |
| **Server State Authority** | `[Recommended]` / `[Pending Decision]` (`TD-01`, `TD-10`, `TD-11`) | Database Backend AIVIS Web yang menjadi otoritas final penerimaan data, validasi aturan bisnis, verifikasi SHA-256, dan penerbitan acknowledgment resmi `Synced`. |
| **Local Submitted** | `[Confirmed]` | Kondisi ketika `Inspection Session Status = Submitted` secara lokal di perangkat, tetapi **belum `Synced`** — dengan kemungkinan status sinkronisasi lokal non-Synced yang relevan mencakup **`Local Only`**, **`Pending`**, **`Syncing`**, **`Failed`**, maupun **`Conflict`**. **Bukan** server acknowledgment (`INV-03`). |
| **Partial Synchronization** | `[Confirmed]` | Kondisi ketika sebagian komponen Session sudah diterima Backend (mis. metadata & Point Results), tetapi satu atau lebih file Evidence belum terunggah/terverifikasi; keseluruhan Session **belum** berstatus `Synced`. |
| **Idempotency-Key** | `[Recommended]` / `[Pending Decision]` (`TD-11`) | Kunci unik deterministik per operasi mutasi/upload agar retry akibat timeout/gangguan jaringan tidak menghasilkan duplikasi record atau file di Backend. |

---

## 3. Kamus Status Verbatim (Baseline Domain Terkategori)

> **Aturan Klasifikasi Status:**
> - Penulisan dan kapitalisasi nilai status di bawah ini dipertahankan secara verbatim sesuai baseline domain yang diketahui (`[Confirmed]`).
> - **Status Quotation** wajib dibedakan dari **Quotation Internal Review Status**.
> - **Finding Decision** wajib dibedakan dari siklus hidup (*lifecycle*) penuh **Finding**.
> - Pengetahuan atas daftar nama status **tidak otomatis** berarti seluruh aturan transisi (*transition guard*) sudah terkonfirmasi atau tipe enum database final sudah dikunci (`BD-03`).

### A. Status Bisnis Inti *(Core Business Entity Statuses)* `[Confirmed]`

| Entitas Bisnis | Nilai Status Verbatim | Catatan & Kelengkapan Lifecycle |
| :--- | :--- | :--- |
| **Inspection Request** | `Received`, `Need Information`, `Qualified`, `Rejected`, `Cancelled` | `Qualified` hanya berarti memenuhi syarat untuk quotation — bukan approved Project (`INV-01`). Transition guard rinci sebagian masih `[Pending Source Input]` (`OQ-06`). |
| **Quotation** | `Draft`, `Internal Review`, `Ready to Send`, `Sent`, `Accepted`, `Rejected`, `Expired` | Terpisah dari **Quotation Internal Review Status**. `Accepted` adalah prasyarat pertama pembuatan Project (`INV-02`). |
| **Work Order** | `Draft`, `Assigned`, `Ready`, `Released`, `In Progress`, `Submitted`, `Completed`, `Cancelled` | Reinspection menghasilkan Work Order baru (`INV-05`). Transition guard lengkap menunggu sumber tertulis (`OQ-06`). |
| **Inspection Session** | `In Progress`, `Submitted` | **Business State** sesi lapangan; wajib terpisah tegas dari **Synchronization Status** (`INV-03`, `INV-04`, `BR-111`, `BR-112`). |
| **Invoice** | `Draft`, `Issued`, `Partially Paid`, `Paid`, `Overdue`, `Cancelled` | Dapat diterbitkan atas deposit, milestone, atau final billing terms tanpa menunggu final report selesai (`INV-09`). |
| **Payment** | `Pending Verification`, `Verified`, `Rejected` | Verifikasi pembayaran adalah keputusan bisnis; tidak dapat digantikan Notification (`BR-113`). |

### B. Status Internal Review Quotation *(Quotation Internal Review Status)* `[Confirmed]`

| Entitas / Sub-Status | Nilai Status Verbatim | Catatan |
| :--- | :--- | :--- |
| **Quotation Internal Review** | `Not Required`, `Pending`, `Approved`, `Returned`, `Rejected` | Dimodelkan terpisah dari `Quotation Status` utama agar alur persetujuan internal tidak tercampur dengan siklus pengiriman ke Client. |

### C. Status Keputusan Finding *(Finding Decision Status)* `[Confirmed]`

| Domain Keputusan | Nilai Status Verbatim | Catatan |
| :--- | :--- | :--- |
| **Finding Decision** | `Confirmed`, `Returned`, `Rejected`, `Escalated` | Merupakan hasil keputusan Technical Reviewer; **harus dibedakan** dari lifecycle penuh `Finding` (lifecycle Finding di luar Decision Status ini masih `[Pending Source Input]` — `OQ-06`). `Original Finding` tetap immutable (`INV-06`). |

### D. Status Teknis Sinkronisasi *(Technical Synchronization Status)* `[Confirmed]`

| Domain Teknis | Nilai Status Verbatim | Catatan |
| :--- | :--- | :--- |
| **Synchronization** | `Local Only`, `Pending`, `Syncing`, `Synced`, `Failed`, `Conflict` | `Local Only` hanya berlaku pada AIVIS Field (Mobile); `Syncing` di sisi Server tetap `[Pending Decision]` (`OQ-12`). Status `Synced` di Mobile hanya diset setelah official acknowledgment dari Backend. |

### E. Entitas yang Lifecycle Status Lengkapnya Masih `[Pending Source Input]` (`OQ-06`)
- Status lengkap untuk **Project**, **Asset** (bila berstatus lifecycle), **Inspection Plan**, **Technical Review** (di luar nilai **Finding Decision**), **Finding** (lifecycle penuh di luar Decision Status), **Inspection Report**, **Report Version**, **Reinspection Request** (status eksplisit di luar alur konseptual Approval/Rejection `BP-07`), serta **Commercial Readiness** (selain nilai `Verified` yang sudah terkonfirmasi di `INV-02`) tetap berstatus **`[Pending Source Input]`** hingga sumber tertulis resmi dipasok melalui `BD-02` (lihat [STATE-TRANSITIONS.md](../01-product/STATE-TRANSITIONS.md) dan [OPEN-QUESTIONS.md](../99-project-control/OPEN-QUESTIONS.md)).
- Daftar resmi `exception_status` Inspection Point (mis. `BR-111`) dan daftar level `formal_severity` Finding juga tetap **`[Pending Source Input]`**.

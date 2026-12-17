# Project Charter & Scope — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Visi produk, tiga pilar sistem, batasan ruang lingkup (in-scope dan out-of-scope), serta pagar otoritas AI dan Evidence.
> **Sumber:** Master Plan Revision 1.2 Final Candidate v2 `[Confirmed]`.

---

## 1. Identitas & Konteks Produk `[Confirmed]`

**AIVIS Sentinel** adalah sistem terintegrasi untuk sebuah perusahaan representatif yang menyediakan jasa **visual inspection** dan **periodic visual condition monitoring** terhadap aset industri.

- **Kebijakan Identitas:** Seluruh dokumentasi, data uji, dan antarmuka hanya menggunakan identitas perusahaan representatif generik. **Dilarang** menyebut atau mengimplikasikan identitas perusahaan nyata mana pun.

---

## 2. Tiga Pilar Platform `[Confirmed]`

| Pilar | Lokasi Repository | Cakupan Fungsional Utama |
| :--- | :--- | :--- |
| **A. AIVIS Web** | `aivis-web/` | Staff Portal, Client Portal, Project Management, Operational Management, Reporting, Commercial Workflow, dan Financial Workflow. |
| **B. AIVIS Field** | `aivis_mobile/` | Aplikasi mobile Flutter offline-first untuk akses Work Order, pelaksanaan Field Inspection, pengambilan Evidence immutable, penyimpanan offline, dan sinkronisasi terkendali ke Backend. |
| **C. Visual Intelligence** | Terintegrasi pada `aivis-web/` (`laravel/ai` v1.6.0) | Computer Vision dan Preliminary Visual Screening untuk mendeteksi indikasi visual awal terkait korosi sebagai bagian dari alur inspeksi berbantuan AI (*advisory-only*). |

---

## 3. Ruang Lingkup Resmi (In-Scope) `[Confirmed]`

1. Akuisisi klien dan pengajuan permintaan inspeksi visual (`BP-01`).
2. Pembuatan quotation, verifikasi kesiapan komersial, dan persetujuan pembuatan Project (`BP-02`).
3. Perencanaan proyek inspeksi: pendaftaran Asset, Inspection Plan, required Inspection Points, serta penerbitan Work Order (`BP-03`).
4. Eksekusi inspeksi lapangan offline-first di AIVIS Field, perekaman Result/Exception, pengambilan Original Evidence immutable, dan sinkronisasi idempoten ke Backend (`BP-04`).
5. Manajemen Finding, Preliminary Visual Screening berbantuan AI, Technical Review formal, dan revisi berizin atas hasil inspeksi (`BP-05`).
6. Penyusunan satu main final Inspection Report per Project, versi revisi laporan, dan pengiriman terkendali melalui Client Portal (`BP-06`).
7. Pengelolaan Invoice (deposit, milestone, atau final billing terms), verifikasi pembayaran, serta proses Follow-up dan Reinspection melalui `Reinspection Request` (`BP-07`).
8. Pengelolaan akun Staff dan Client secara terkontrol (tanpa registrasi publik bebas), Notification informasional (`BR-113`), dan Audit Trail terlindungi (`BR-114`).

---

## 4. Batasan Tegas Di Luar Ruang Lingkup (Out-of-Scope) `[Confirmed]`

AIVIS Sentinel **secara eksplisit tidak mencakup**:
- **NDT** (Non-Destructive Testing)
- **Ultrasonic Testing (UT)**
- **Radiography (RT)**
- **Structural Engineering Calculation** (perhitungan rekayasa struktur)
- **Pressure Testing**
- **Maintenance Execution** (pelaksanaan pekerjaan perbaikan/pemeliharaan fisik aset)
- **ERP atau Accounting Replacement** (pengganti sistem ERP/akuntansi perusahaan)
- **Real-time IoT Sensor Monitoring**

### Kebijakan Drone `[Confirmed]`
- **Drone** hanya merupakan sumber akuisisi citra visual **opsional** (`source_type`), bukan kapabilitas inti yang wajib ada dalam alur dasar.

---

## 5. Pagar Otoritas AI & Immutability Bukti `[Confirmed]`

1. **AI Hanya Bersifat Bantuan Analisis Awal (*Advisory Only*):**
   - AI **tidak boleh** mengonfirmasi Finding.
   - AI **tidak boleh** menentukan severity resmi Finding.
   - AI **tidak boleh** menyatakan asset fitness (kelayakan operasi aset).
   - AI **tidak boleh** menggantikan otoritas Technical Reviewer.
2. **Pemisahan Skor vs. Severity:** `AI confidence score` **bukan** `Finding severity`.
3. **Otoritas Keputusan Teknis:** Technical Reviewer tetap menjadi satu-satunya otoritas keputusan teknis resmi.
4. **Immutability Bukti:** Original Evidence bersifat **immutable**; Annotation disimpan sebagai objek terpisah yang mereferensikan Original Evidence.

---

## 6. Referensi Terkait

- [GLOSSARY.md](./GLOSSARY.md)
- [PRD.md](../01-product/PRD.md)
- [BUSINESS-PROCESSES.md](../01-product/BUSINESS-PROCESSES.md)
- [BUSINESS-RULES.md](../01-product/BUSINESS-RULES.md)
- [VISUAL-INTELLIGENCE.md](../02-architecture/VISUAL-INTELLIGENCE.md)

# Product Requirements Document (PRD) — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Spesifikasi produk tingkat eksekutif, pemisahan portal/aplikasi, perjalanan pengguna utama, serta batas cakupan rilis MVP (`[Proposed]`) vs. rilis penuh.
> **Sumber:** Master Plan Revision 1.2 Final Candidate v2 `[Confirmed]` / `[Proposed]`.

---

## 1. Tujuan Produk `[Confirmed]`

AIVIS Sentinel menyediakan satu platform terintegrasi bagi perusahaan representatif penyedia jasa inspeksi visual aset industri untuk:
1. Menertibkan alur komersial hingga operasional mulai dari permintaan inspeksi hingga persetujuan proyek yang patuh pada gerbang `Quotation = Accepted` dan `Commercial Readiness = Verified`.
2. Mendukung eksekusi inspeksi lapangan secara **offline-first** melalui **AIVIS Field** tanpa kehilangan data atau bukti visual di lokasi industri dengan konektivitas terbatas.
3. Menjaga integritas teknis melalui Original Evidence immutable, Annotation terpisah, revisi hasil berizin (`BR-112`), dan otoritas eksklusif Technical Reviewer.
4. Menyediakan **Visual Intelligence** sebagai alat bantu preliminary visual screening (indikasi awal korosi) dengan pagar ketat agar AI tidak pernah mengambil alih keputusan formal manusia.
5. Memberikan transparansi terkendali kepada Client melalui **Client Portal** (laporan resmi berversi, status terkait miliknya) dengan isolasi data antar organisasi Client yang ketat.

---

## 2. Pemisahan Permukaan Produk (Product Surfaces) `[Confirmed]`

| Permukaan Produk | Pengguna Utama | Fungsi Inti | Pembatasan Akses |
| :--- | :--- | :--- | :--- |
| **AIVIS Web — Staff Portal** (`aivis-web/`) | Staff internal (operasional, komersial, keuangan, Technical Reviewer, admin — rincian role menunggu `OQ-07`) | Mengelola Client, Request, Quotation, Project, Asset, Inspection Plan, Work Order, review Result/Evidence, AI screening advisory, Finding, Technical Review, Inspection Report, Invoice/Payment, Reinspection Request, Audit Trail. | Akun dibuat melalui controlled provisioning; akses dibatasi RBAC Policy dan kebijakan 2FA per role (`BD-04`). |
| **AIVIS Web — Client Portal** (`aivis-web/`) | Akun Client terotorisasi | Akses terbatas terhadap informasi proyek, laporan inspeksi yang dikirimkan, tagihan terkait, dan permintaan terkait miliknya sendiri *(rincian fitur Client Portal lengkap menunggu katalog UC/FR `BD-02`)*. | Isolasi tenant ketat berdasarkan `client_id`; nol akses lintas organisasi Client; tanpa registrasi publik bebas. |
| **AIVIS Field** (`aivis_mobile/`) | Field Inspector | Menerima Work Order, menjalankan Inspection Session secara offline, mencatat Result/Exception (`BR-111`), menangkap Original Evidence immutable, dan melakukan sinkronisasi ke Backend hingga mendapat acknowledgment resmi *(mekanisme teknis idempotent outbox, `Idempotency-Key`, dan `/finalize` adalah `[Recommended] / [Pending Decision]` pada `TD-11`)*. | Autentikasi API terikat perangkat (`TD-02` `[Recommended] / [Pending Decision]`); hanya melihat Work Order yang ditugaskan kepadanya. |
| **Visual Intelligence** (Backend Async) | Evaluasi internal / screening terisolasi *(belum disetujui untuk Original Evidence klien — `ADR-001`)* | Preliminary visual screening (*advisory-only*) untuk mendeteksi indikasi visual awal korosi hanya pada dataset/fixture uji terisolasi yang lolos `Privacy Gate` fail-closed ([VISUAL-INTELLIGENCE.md](../02-architecture/VISUAL-INTELLIGENCE.md)). Status `Synced` pada Evidence klien **bukan** pemicu maupun izin pengiriman ke AI. | *Advisory-only*; dilarang keras menerima Original Evidence klien atau data rahasia industri (`ADR-001`); nol otoritas mengonfirmasi Finding, menetapkan severity, atau menyatakan asset fitness. |

---

## 3. Alur Perjalanan Produk End-to-End (`BP-01` s.d. `BP-07`) `[Confirmed]`

1. **Akuisisi & Kualifikasi (`BP-01`):** Client masuk ke sistem lewat pengelolaan akun terkontrol; Inspection Request dinilai hingga `Qualified` (hanya berarti layak untuk quotation).
2. **Penawaran & Persetujuan Proyek (`BP-02`):** Quotation diajukan hingga `Accepted` dan `Commercial Readiness` diverifikasi (`Verified`) sebagai syarat mutlak pembuatan Project.
3. **Perencanaan Operasional (`BP-03`):** Staff mendaftarkan Asset, menyusun Inspection Plan berisi required Inspection Points, lalu membuat dan merilis Work Order ke Field Inspector.
4. **Inspeksi Lapangan & Bukti (`BP-04`):** Field Inspector bekerja offline di AIVIS Field, memenuhi `BR-111`, menyimpan Original Evidence immutable, lalu melakukan sinkronisasi ke Backend sampai Backend menerbitkan status `Synced`.
5. **Temuan, Screening AI & Technical Review (`BP-05`):** Evaluasi screening AI untuk indikasi korosi berjalan terisolasi hanya pada dataset/fixture uji yang lolos `Privacy Gate` (Original Evidence klien dilarang dikirim ke provider/model AI mana pun sesuai `ADR-001`, sehingga penggunaan AI atas Evidence klien di produksi belum disetujui); Technical Reviewer menelaah Result/Original Evidence/manual Annotation klien, mengonfirmasi Finding, dan menetapkan severity resmi; koreksi pasca-submit mengikuti `BR-112`.
6. **Pelaporan & Pengiriman (`BP-06`):** Disusun tepat satu main final report per Project; revisi menghasilkan Report Version baru; laporan resmi dikirimkan melalui Client Portal.
7. **Penagihan & Reinspection (`BP-07`):** Invoice diterbitkan sesuai termin deposit, milestone, atau final billing terms dan diverifikasi pembayarannya; bila diperlukan inspeksi ulang, dibuat objek `Reinspection Request` yang setelah disetujui menghasilkan Work Order dan Inspection Session baru tanpa menimpa Original Finding.

---

## 4. Cakupan MVP (`Vertical Slice 1` `[Proposed]`) vs. Rilis Penuh

- **Vertical Slice 1 (`[Proposed]` — Phase 3):** Fokus membuktikan loop operasional penuh **Web ↔ Backend ↔ Offline Mobile ↔ Backend ↔ Web** dalam 12 langkah (Project dengan fixture komersial sah → Asset → Inspection Plan → Work Order → AIVIS Field offline Session & immutable Evidence → Partial Sync & Backend Ack via rancangan `/finalize` `[Recommended]/[Pending Decision]` `TD-11` → Staff Review di AIVIS Web). **UI penuh Inspection Request & Quotation bukan bagian dari Vertical Slice 1** dan dijadwalkan di Phase 6. *(Seluruh mekanisme penyimpanan & sync `TD-07`..`TD-11` tetap `[Recommended] / [Pending Decision]` hingga `BD-03` disetujui.)*
- **Rilis Penuh (Phase 4 s.d. Phase 7):** Finding & Technical Review + Visual Intelligence (`BP-05`), Reporting & Client Portal (`BP-06`), Commercial UI penuh + Invoice/Payment + `Reinspection Request` (`BP-01`, `BP-02`, `BP-07`), serta Dashboard, Notification (`BR-113`), Audit Trail viewer (`BR-114`), dan kesiapan produksi.

Lihat rincian peta jalan pada [IMPLEMENTATION-ROADMAP.md](../06-delivery/IMPLEMENTATION-ROADMAP.md) dan daftar fitur prioritas pada [BUSINESS-PROCESSES.md](./BUSINESS-PROCESSES.md).

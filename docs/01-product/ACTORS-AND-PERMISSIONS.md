# Actors & Permissions — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Daftar aktor terkonfirmasi, prinsip kontrol akses (RBAC), otoritas eksklusif Technical Reviewer, isolasi tenant Client, serta pemisahan konfigurasi Fortify (`TD-03`) dari kebijakan kewajiban 2FA per role (`BD-04`).
> **Catatan Sumber:** Tidak mengekstrak daftar aktor tambahan dari 30 diagram lama yang tidak lengkap. Rincian sub-role internal yang belum dikonfirmasi ditandai `[Pending Source Input]`.

---

## 1. Model Akun & Provisioning Terkontrol `[Confirmed]`

1. **Tanpa Pendaftaran Publik Bebas:** Public Registration dinonaktifkan pada Laravel Fortify (`TD-03` `[Approved]/[Verified]`).
2. **Controlled Account Provisioning:** Seluruh akun Staff dan Client dikelola melalui mekanisme provisioning terkontrol (rekomendasi default: **Controlled Account Invitation** dengan tautan undangan bertanda tangan & berbatas waktu — `TD-05` `[Recommended]/[Pending Decision]`).
3. **Pemisahan Tipe Akun:** Setiap pengguna diklasifikasikan tegas pada tingkat domain sebagai akun **Staff** (internal perusahaan representatif) atau akun **Client** (terikat pada satu organisasi Client melalui `client_id`).

---

## 2. Daftar Aktor & Tanggung Jawab Terkonfirmasi

| Aktor / Kelompok Aktor | Tipe Akun | Klasifikasi | Tanggung Jawab Terkonfirmasi (dari Master Plan Rev 1.2) | Batasan Otoritas |
| :--- | :--- | :--- | :--- | :--- |
| **Staff (Operasional / Komersial / Keuangan / Admin)** | `staff` | `[Confirmed]` *(rincian sub-role spesifik `[Pending Source Input]` — `OQ-07`)* | Mengelola akun terkontrol, Inspection Request, Quotation, Commercial Readiness verification, Project, Asset, Inspection Plan, Work Order release, review Inspection Results & Evidence, penyusunan Report, Invoice/Payment, dan pemrosesan Reinspection Request. | Pembagian izin granuler antar sub-role internal menunggu pemasokan katalog aktor resmi (`BD-02`) dan keputusan RBAC (`TD-04` / `BD-03`). |
| **Field Inspector** | `staff` | `[Confirmed]` | Mengakses Work Order yang ditugaskan kepadanya pada AIVIS Field, menjalankan Inspection Session offline, mencatat Result/Exception (`BR-111`), menangkap Original Evidence immutable, dan melakukan sinkronisasi ke Backend. | Hanya dapat mengakses Work Order milik/ditugaskan kepadanya; tidak boleh menimpa Inspection Session yang memiliki Business Status `Submitted`, maupun data yang telah memperoleh server aggregate `Synchronization Status = Synced`, secara diam-diam (`BR-112`); tidak menggantikan otoritas Technical Reviewer. |
| **Technical Reviewer** | `staff` | `[Confirmed]` | Otoritas teknis resmi untuk menelaah Inspection Results, Evidence, Annotation, dan hasil AI Preliminary Analysis; mengonfirmasi Finding secara formal; menetapkan **Finding severity resmi**; menyetujui keputusan teknis terkait laporan & revisi. | Satu-satunya otoritas keputusan teknis formal — **tidak dapat digantikan oleh AI**. |
| **Client** | `client` | `[Confirmed]` | Mengakses Client Portal untuk melihat informasi proyek, laporan inspeksi yang dikirimkan, serta pengajuan permintaan/reinspection terkait organisasinya *(cakupan detail menunggu `BD-02`)*. | **Isolasi Tenant Mutlak:** hanya dapat mengakses record dengan `client_id` miliknya sendiri; dilarang keras mengakses data internal Staff maupun organisasi Client lain; tidak dapat mengubah/menghapus Audit Trail (`BR-114`). |
| **Sistem Visual Intelligence (Bukan Aktor Pengambil Keputusan)** | *Automated Service* | `[Confirmed]` | Menjalankan Preliminary Visual Screening asinkron pada Evidence berstatus `Synced` dan menulis indikasi awal ke tabel terpisah. | **Nol hak** mengonfirmasi Finding, menetapkan severity resmi, menyatakan asset fitness, atau memodifikasi Original Evidence. |

---

## 3. Matriks Kontrol Akses Tingkat Tinggi `[Confirmed]` / `[Proposed]`

| Kapabilitas Kritis | Staff (Per Role — `[Pending Source Input]`) | Field Inspector | Technical Reviewer | Client | Visual Intelligence (AI) |
| :--- | :---: | :---: | :---: | :---: | :---: |
| Buat Project (wajib `Quotation = Accepted` & `Commercial Readiness = Verified`) | Ya *(role berizin)* | Tidak | Tidak *(kecuali diberi role terpisah)* | Tidak | Tidak |
| Rilis Work Order | Ya *(role berizin)* | Tidak | Tidak | Tidak | Tidak |
| Eksekusi Inspection Session & Tangkap Evidence (AIVIS Field) | Tidak | **Ya (hanya WO miliknya)** | Tidak | Tidak | Tidak |
| Koreksi Hasil Pasca-Submit (`BR-112` — Authorized Revision) | Sesuai otorisasi (`[Pending Source Input]`) | Tidak secara langsung / tanpa otorisasi | Ya *(sesuai workflow revisi)* | Tidak | Tidak |
| Tulis AI Preliminary Analysis (Advisory) | Tidak | Tidak | Tidak | Tidak | **Ya (tabel terpisah)** |
| **Konfirmasi Formal Finding & Tetapkan Severity Resmi** | **Tidak** | **Tidak** | **YA (Eksklusif)** | **Tidak** | **DILARANG** |
| Buat / Revisi Main Final Inspection Report | Ya *(draft/terotorisasi)* | Tidak | Approval teknis | Baca hasil terkirim (hanya `client_id` miliknya) | Tidak |
| Terbitkan Invoice & Verifikasi Pembayaran | Ya *(role keuangan — `[Pending Source Input]`)* | Tidak | Tidak | Lihat tagihan miliknya | Tidak |
| Edit atau Hapus Audit Trail (`BR-114`) | **DILARANG** | **DILARANG** | **DILARANG** | **DILARANG** | **DILARANG** |
| Baca Audit Trail | Ya *(hanya role audit/admin berwenang)* | Tidak | Sesuai kebijakan (`[Pending Decision]`) | Tidak | Tidak |

---

## 4. Pemisahan Konfigurasi Fortify (`TD-03`) vs. Kebijakan Kewajiban 2FA per Role (`BD-04`)

1. **Konfigurasi Fortify Terverifikasi (`TD-03` — `[Approved]` / `[Verified]`):**
   - Email Verification = **Aktif**
   - Fitur Two-Factor Authentication = **Tersedia / Aktif** *(tidak dinonaktifkan)*
   - Password Confirmation = **Aktif**
   - Public Registration = **Nonaktif**
   - Passkeys = **Nonaktif**
2. **Kebijakan Kewajiban 2FA per Role (`BD-04` — `[Pending Decision]`):**
   - Ketersediaan fitur 2FA di Fortify **tidak otomatis berarti seluruh pengguna wajib mengaktifkannya**.
   - Penetapan daftar **role yang wajib mengaktifkan 2FA**, **role yang opsional menggunakan 2FA**, serta **kondisi enforcement dan middleware per role** masih berstatus `[Pending Decision]` (`OQ-10`) dan wajib diputuskan sebelum implementasi autentikasi Phase 3.

---

## 5. Arsitektur Implementasi Otorisasi `[Recommended]` / `[Pending Decision]`

- **Default Rekomendasi (`TD-04`):** Backed `Role` Enum + Laravel Policies + tenant scoping `client_id` wajib di setiap query Client Portal. Keputusan final menunggu `BD-03`.
- Detail teknis autentikasi dan otorisasi dijabarkan di [AUTHENTICATION-AUTHORIZATION.md](../02-architecture/AUTHENTICATION-AUTHORIZATION.md).

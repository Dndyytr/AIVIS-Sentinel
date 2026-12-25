# Actors & Permissions — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Daftar aktor terkonfirmasi, prinsip kontrol akses (RBAC), otoritas eksklusif Technical Reviewer, isolasi tenant Client, serta pemisahan konfigurasi Fortify (`TD-03`) dari kebijakan kewajiban 2FA per role (`BD-04`).
> **Catatan Sumber:** Daftar `8` `RoleSlug`, `5` pemetaan fungsi/permission workflow, larangan role campuran, serta `5` aturan Segregation of Duties diformalkan berdasarkan ratifikasi pengguna `Stage A3` (`2026-12-21`, `D:\Temp\AIVIS-BD02-USER-DECISION-RATIFICATION-v1.30.md`). Sinkronisasi `2026-12-24` menambahkan keputusan ratifikasi pengguna untuk **Manual Annotation Web Phase 4** (`ADR-010 §3.7`), **Administrative Recovery `ES-039`** (`device_audit_recovery.*` terbatas pada individu `system_administrator` yang ditunjuk), dan **Default-Deny Granular RBAC**. Matriks permission endpoint non-workflow lainnya tetap terbuka (`OQ-07` / `ES-OPEN-10` `OPEN / PARTIAL`). `Implementation Authorization: NOT AUTHORIZED`; `Runtime Verification: NOT PERFORMED`.

---

## 1. Model Akun & Provisioning Terkontrol `[Confirmed]`

1. **Tanpa Pendaftaran Publik Bebas:** Public Registration dinonaktifkan pada Laravel Fortify (`TD-03` `[Approved]/[Verified]`).
2. **Controlled Account Provisioning:** Seluruh akun Staff dan Client dikelola melalui mekanisme provisioning terkontrol (**Controlled Account Invitation** dengan tautan undangan bertanda tangan, terikat email penerima, TTL `72` jam, single-use — `TD-05` / [ADR-008](../07-decisions/ADR-008-auth-token-invitation-and-api-envelope-policy.md) **`Approved`**; `Implementation Not Authorized`).
3. **Pemisahan Tipe Akun:** Setiap pengguna diklasifikasikan tegas pada tingkat domain sebagai akun **Staff** (internal perusahaan representatif) atau akun **Client** (terikat pada satu organisasi Client melalui `client_id`).

---

## 2. Daftar `8` `RoleSlug` Forward Baseline & Pemetaan Fungsi (`Stage A3 Group A1, B, C` — `2026-12-21`)

> **Pembedaan Role, Fungsi Workflow, & Permission:**
> - **Role Enum (`8` slug verbatim — tidak ada penambahan slug baru):** dilarang menambahkan `commercial_officer`, `report_preparer`, `report_reviewer`, atau `authorized_report_operator`. Permission CRUD dari repositori legacy **tidak** diadopsi secara otomatis.
> - **Fungsi workflow** direalisasikan lewat **permission khusus** dan dikendalikan **Laravel Policies** sesuai kebutuhan proses bisnis baseline aktif.

### 2.1 Delapan `RoleSlug` Verbatim

| # | Exact `RoleSlug` | Klasifikasi Akun | Tanggung Jawab Inti / Batasan Otoritas |
| :---: | :--- | :---: | :--- |
| 1 | `system_administrator` | `internal` (`staff`) | Role internal administrasi sistem; **tidak** otomatis menerima `report.issue`. |
| 2 | `sales_account_officer` | `internal` (`staff`) | Role internal komersial; pemegang yang ditunjuk dapat diberi `commercial_readiness.verify` (tunduk pada `SoD #2`, termasuk perluasan `DP-07b` untuk pembuat awal maupun editor/perevisi `Quotation` yang sama — `§5`). |
| 3 | `project_coordinator` | `internal` (`staff`) | Role internal koordinasi proyek; memegang `report.prepare` (tunduk pada SoD #3 & #4). |
| 4 | `field_inspector` | `internal` (`staff`) | Eksekusi Work Order yang ditugaskan di AIVIS Field, catatan Result/Exception (`BR-111`), Original Evidence immutable, & sync. Tidak menimpa sesi `Submitted` atau server `Synced` (`BR-112`); tidak menggantikan `Technical Reviewer`. |
| 5 | `technical_reviewer` | `internal` (`staff`) | Otoritas teknis eksklusif untuk konfirmasi formal `Finding` & penetapan **`formal_severity`** (`Low`, `Medium`, `High`, `Critical` — AI dilarang). Memegang `report.review` (tunduk pada SoD #3, #4, #5). |
| 6 | `quality_approver` | `internal` (`staff`) | Role internal persetujuan mutu; memegang `report.approve` (tunduk pada SoD #1 & #5). **Tidak** otomatis menerima `report.issue`. |
| 7 | `finance_officer` | `internal` (`staff`) | Role internal keuangan (penagihan Invoice & verifikasi Payment). |
| 8 | `client_representative` | `external` (`client`) | Akses Client Portal terisolasi ketat pada tenant **`client_id`** terautentikasi secara *fail-closed* (`Rule #20`: `null`/tak terverifikasi → akses ditolak atau hasil kosong). **Dilarang** digabung dengan role #1–#7. |

### 2.2 Pemetaan Fungsi Workflow & Permission Khusus (`Group B`)

| Fungsi Workflow *(Bukan Role Enum Baru)* | Role Pemegang Tanggung Jawab | Permission Khusus | Batas Penunjukan |
| :--- | :--- | :--- | :--- |
| Commercial Readiness Verification | `sales_account_officer` yang ditunjuk | `commercial_readiness.verify` | Wajib tunduk pada `SoD #2` diperluas `DP-07b` (pembuat awal maupun editor/perevisi `Quotation` yang sama dilarang memverifikasi; cek identitas server-side — `§5`). |
| Report Preparer | `project_coordinator` | `report.prepare` | Wajib tunduk pada SoD #4 (`Report Preparer ≠ Report Reviewer`). |
| Report Reviewer | `technical_reviewer` | `report.review` | Wajib tunduk pada SoD #4 & #5. |
| Authorized Approver | `quality_approver` | `report.approve` | Wajib tunduk pada SoD #1 & #5. |
| Authorized Report Operator | Penunjukan terpisah | `report.issue` | **Tidak** otomatis diberikan kepada `quality_approver` atau `system_administrator`. |

### 2.3 Eksklusivitas Akun Internal vs. Eksternal (`Group C`)
- Satu user **tidak boleh** memiliki kombinasi `client_representative` dan salah satu dari `7` role internal.
- Berlaku di **seluruh jalur** pemberian dan perubahan role dengan validasi **server-side** (bukan hanya UI).
- Multi-role internal **diperbolehkan** bila diperlukan operasional, namun **tidak** menghapus kewajiban Segregation of Duties (§5 — *5 Aturan Segregation of Duties*).

### 2.4 Non-Aktor Otomatis (`Visual Intelligence / AI`)
- Menjalankan Preliminary Visual Screening (*advisory-only*) hanya pada dataset/fixture uji terisolasi yang lolos `Privacy Gate` fail-closed (`ADR-001`). **Nol hak** mengakses Original Evidence klien/turunannya, mengonfirmasi Finding, atau menetapkan/mengubah `formal_severity`.

---

## 3. Matriks Kontrol Akses Tingkat Tinggi `[Confirmed]` / `[Proposed]`

> **Hubungan dengan §2.1–§2.2:** §2.1–§2.2 menetapkan `8` `RoleSlug` resmi dan `5` fungsi workflow/permission yang telah disetujui (`commercial_readiness.verify`, `report.prepare`, `report.review`, `report.approve`, `report.issue` — di mana `report.issue` memerlukan penunjukan terpisah). Matriks di bawah merangkum kontrol akses tingkat tinggi; **role, fungsi workflow, dan permission bukan konsep yang sama**. Matriks permission granuler seluruh endpoint belum lengkap (`OQ-07`).

| Kapabilitas Kritis | Staff (Per Role — `[Pending Source Input]`) | Field Inspector | Technical Reviewer | Client | Visual Intelligence (AI) |
| :--- | :---: | :---: | :---: | :---: | :---: |
| Buat Project (wajib `Quotation = Accepted` & `Commercial Readiness = Verified`) | Ya *(role berizin; verifikasi kesiapan: `sales_account_officer` yang ditunjuk via `commercial_readiness.verify` — §2.1–§2.2)* | Tidak | Tidak *(kecuali diberi role terpisah)* | Tidak | Tidak |
| Rilis Work Order | Ya *(role berizin)* | Tidak | Tidak | Tidak | Tidak |
| Eksekusi Inspection Session & Tangkap Evidence (AIVIS Field) | Tidak | **Ya (hanya WO miliknya)** | Tidak | Tidak | Tidak |
| Koreksi Hasil Pasca-Submit (`BR-112` — Authorized Revision) | Sesuai otorisasi (`[Pending Source Input]`) | Tidak secara langsung / tanpa otorisasi | Ya *(sesuai workflow revisi)* | Tidak | Tidak |
| Tulis AI Preliminary Analysis (Advisory) | Tidak | Tidak | Tidak | Tidak | **Ya (domain evaluasi uji AI terpisah `[Proposed]`; nol akses ke Original Evidence klien)** |
| **Konfirmasi Formal Finding & Tetapkan Severity Resmi** | **Tidak** | **Tidak** | **YA (Eksklusif)** | **Tidak** | **DILARANG** |
| Buat / Revisi Main Final Inspection Report | Ya *(`report.prepare` `project_coordinator`; `report.approve` `quality_approver`; `report.issue` penunjukan terpisah — §2.1–§2.2)* | Tidak | Approval teknis *(`report.review` — §2.2)* | Baca hasil terkirim (hanya `client_id` miliknya) | Tidak |
| Terbitkan Invoice & Verifikasi Pembayaran | Ya *(`finance_officer` §2.1; izin granuler endpoint `[Pending Source Input]`)* | Tidak | Tidak | Lihat tagihan miliknya | Tidak |
| Edit atau Hapus Audit Trail (`BR-114`) | **DILARANG** | **DILARANG** | **DILARANG** | **DILARANG** | **DILARANG** |
| Baca Audit Trail (`GET /api/v1/audit-logs`, `GAP-07`) | `system_administrator` (global); `project_coordinator` (audit konflik job berwenang); role lain ditolak | Tidak | Ya *(audit konflik dalam cakupan job berwenang)* | Tidak *(ditolak)* | Tidak |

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

## 5. Arsitektur Implementasi Otorisasi & Segregation of Duties

- **Default Baseline (`TD-04`):** Backed `Role` Enum (`8` `RoleSlug` verbatim §2.1) + Laravel Policies + tenant isolation **`client_id`** *fail-closed* (`Rule #20`) wajib di setiap query dan akses resource Client Portal (`null`/tak terverifikasi → tolak atau hasil kosong). Matriks permission seluruh endpoint non-workflow masih terbuka (`OQ-07`).
- **5 Aturan Segregation of Duties (`Stage A3 Group F` — `2026-12-21`):** diperiksa berdasarkan **identitas pengguna** (bukan sekadar perbedaan Role Enum) pada transaksi atau `Report` yang sama; user multi-role internal tetap tunduk penuh:
  1. `Sales / Quotation Preparer` tidak boleh menjadi `Authorized Approver` untuk `Quotation` yang sama.
  2. `Quotation Creator` tidak boleh menjadi `Commercial Readiness Verifier` untuk `Quotation` yang sama. *(Perluasan cakupan `DP-07b`, `2026-12-22` — bukan aturan SoD ke-6: untuk `Quotation` yang sama, **baik pembuat awal maupun setiap pengguna yang mengedit/merevisi `Quotation` tersebut** tidak boleh bertindak sebagai Commercial Readiness Verifier; wajib diperiksa berdasarkan identitas user pada sisi server di seluruh route verifikasi relevan, tetap berlaku bagi multi-role internal, dan tidak menghalangi pekerjaan pada `Quotation` lain.)*
  3. `Project Coordinator` tidak boleh menjadi `Technical Reviewer` pada pekerjaan yang sama.
  4. `Report Preparer` tidak boleh menjadi `Report Reviewer` untuk `Report` yang sama.
  5. `Report Reviewer` tidak boleh menjadi `Authorized Approver` untuk `Report` yang sama.
- **Manual Annotation Web Phase 4 (`ADR-007 §2.4` + `ADR-010 §3.7` — `RATIFIED BY USER 2026-12-24`; `Implementation Not Authorized`):**
  - Hanya pengguna dengan `RoleSlug` **`technical_reviewer`** yang boleh membuat, menyimpan, dan membaca langsung objek `evidence_annotations`, dibatasi pada konteks pekerjaan/inspeksi dalam kewenangannya.
  - `system_administrator` **tidak** otomatis memperoleh hak baca maupun buat hanya karena role admin; `field_inspector` mencatat hasil pada domain Inspection/Inspection Session terpisah dan tidak otomatis mengakses `evidence_annotations`; `client_representative` **tidak** memiliki akses langsung ke Annotation internal.
  - Nilai konseptual/provenance **`author_type`** khusus Manual Annotation Web Phase 4 adalah **`technical_reviewer`** *(bukan keputusan physical database enum, column type, migration, constraint, atau schema; jenis anotasi masa depan belum ditetapkan)*.
  - Annotation tersimpan **immutable** (koreksi via Annotation baru; draft belum disimpan boleh diedit/dibatalkan). Mobile Annotation Controls tetap **ditunda Post-VS1**. Tidak mengubah Original Evidence, binary, SHA-256, maupun AI Privacy Firewall.
- **Administrative Recovery (`ADR-010 §3.6` / `ES-039` — `RATIFIED BY USER 2026-12-24`; `Implementation Not Authorized`):**
  - Dua permission terpisah: `device_audit_recovery.create` dan `device_audit_recovery.approve`.
  - Hanya individu dengan `RoleSlug` **`system_administrator`** yang dapat dipertimbangkan menerima penunjukan individual (`system_administrator` saja **tidak** otomatis memberikan kedua permission).
  - Creator dan Approver wajib dua user berbeda; bila tidak tersedia Approver berbeda, catatan tetap berstatus **`PENDING_REVIEW`**.
  - Status `ACCEPTED_AS_ADMINISTRATIVE_RECORD` hanya menyatakan kelengkapan catatan administratif, bukan kebenaran event perangkat asli; status `REJECTED` dipertahankan sesuai `ES-039`.
  - Mekanisme teknis pemberian/pencabutan permission, physical schema, tabel assignment, enum, endpoint, Policy, middleware, identitas individu admin, delegasi, dan workflow tambahan **tidak** ditetapkan di sini (`ES-OPEN-11` tetap `OPEN`).
- **Default-Deny Granular RBAC (`RATIFIED BY USER 2026-12-24` — Design Decision Approved; `Implementation Not Authorized`; `Runtime Enforcement Not Implemented/Verified`):**
  1. **Default deny.**
  2. Setiap operasi wajib memiliki permission eksplisit.
  3. Hak `read` **tidak** otomatis memberikan `create`, `update`, `delete`, `archive`, `approve`, `issue`, `download`, maupun `export`.
  4. Pemeriksaan wajib mencakup: `authenticated identity`, `RoleSlug`/permission, `object scope`, `business relationship`, `assignment scope`, dan `tenant scope`/`client_id` bila relevan.
  5. Isolasi tenant `client_representative` (`client_id`) wajib **fail-closed**.
  6. `RoleSlug` tidak otomatis memperoleh permission CRUD; permission CRUD repositori legacy **tidak** diadopsi otomatis.
  7. Endpoint baru tidak otomatis terbuka hanya karena user sudah login atau email verified.
  8. Tetap menggunakan tepat `8` `RoleSlug` resmi (§2.1); **tanpa penambahan `RoleSlug`** dan **tanpa mengisi matriks CRUD non-workflow yang belum diputuskan** (`OQ-07` / `ES-OPEN-10` tetap `OPEN / PARTIAL`). *(Catatan: default deny belum diterapkan di source code.)*
- **Otoritas Rekonsiliasi Konflik (`ADR-006` & `GAP-01` — `Approved`, `Implementation Not Authorized`):** Memerlukan **permission khusus** berbasis RBAC/Laravel Policies (**tanpa `RoleSlug` baru**; `system_administrator` tidak otomatis menerima permission konflik). Field Inspector **tidak** dapat menyelesaikan konflik server sepihak; AI **dilarang** melakukan rekonsiliasi. Pemetaan disetujui: `RETAIN_LOCAL_QUARANTINE` → `project_coordinator` (`conflict.retain_quarantine`); `AUTHORIZE_REVISION` → `technical_reviewer` (`conflict.authorize_revision`, `BR-112`); `REJECT_LOCAL_SUBMISSION` → `project_coordinator` (`conflict.reject_submission`); tinjauan teknis pra-penolakan → `technical_reviewer` (`conflict.review_technical`, Event 1 `CONFLICT_TECHNICAL_REVIEW_RECORDED`, identitas berbeda sesuai SoD). Bila Technical Reviewer tidak tersedia, rekonsiliasi ditahan (konflik tetap unresolved).
- Detail teknis autentikasi dan otorisasi dijabarkan di [AUTHENTICATION-AUTHORIZATION.md](../02-architecture/AUTHENTICATION-AUTHORIZATION.md).

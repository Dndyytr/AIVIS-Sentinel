# Authentication & Authorization — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Arsitektur autentikasi Web (Fortify), autentikasi Mobile API (Sanctum PAT), provisioning akun terkontrol, RBAC & isolasi tenant Client Portal, kebijakan 2FA per role (`BD-04`), dan evaluasi kebijakan deaktivasi akun.

---

## 1. Autentikasi Web — Laravel Fortify (`TD-03` — `[Approved]` / `[Verified]`)

Verifikasi langsung pada `aivis-web/config/fortify.php`, `aivis-web/app/Providers/FortifyServiceProvider.php`, dan `aivis-web/app/Models/User.php` mengonfirmasi konfigurasi awal berikut:

| Fitur Fortify (`v1.45.0`) | Status Aktual `[Verified]` | Bukti Repository |
| :--- | :--- | :--- |
| **Email Verification** | **Aktif** | `Features::emailVerification()` & `User implements MustVerifyEmail` |
| **Two-Factor Authentication** | **Tersedia / Aktif** *(tidak dinonaktifkan)* | `Features::twoFactorAuthentication(['confirm' => true, 'confirmPassword' => true])` & trait `TwoFactorAuthenticatable` |
| **Password Confirmation** | **Aktif** | `confirmPassword => true`, `Fortify::confirmPasswordView(...)`, middleware `RequirePassword` |
| **Password Reset** | **Aktif** | `Features::resetPasswords()` & `ResetUserPassword` |
| **Public Registration** | **Nonaktif** | Tidak ada `Features::registration()`, tidak ada `CreateNewUser`, tidak ada halaman `auth/register.tsx` |
| **Passkeys** | **Nonaktif** | Tidak ada package/migration/trait passkey |

### Pemisahan Tegas dengan `BD-04` (`[Pending Decision]`)
- Status `[Approved] / [Verified]` pada **`TD-03` hanya berlaku bagi konfigurasi Fortify di atas**.
- Penetapan **role yang wajib mengaktifkan 2FA**, **role yang opsional menggunakan 2FA**, serta **kondisi enforcement & middleware per role** tetap berstatus **`[Pending Decision]`** pada **`BD-04`** dan harus diputuskan sebelum implementasi middleware autentikasi Phase 3.

---

## 2. Controlled Account Provisioning & Account Deactivation Policy

### 2.1 Provisioning Akun (`TD-05` / [ADR-008](../07-decisions/ADR-008-auth-token-invitation-and-api-envelope-policy.md) — `Approved`; `Implementation Not Authorized`)
- Tidak ada pendaftaran publik bebas (`TD-03`).
- **Keputusan Disetujui (`ADR-008`, `2026-12-21`):** **Controlled Account Invitation** — admin berwenang membuat akun Staff atau Client (terikat `client_id`) dan mengirim tautan undangan bertanda tangan (*signed URL*) **terikat email penerima**, **TTL `72` jam**, dan **single-use**. Undangan kedaluwarsa wajib diterbitkan ulang melalui proses resmi. Pengguna mengaktifkan akun, memverifikasi email, menetapkan password kuat sendiri, dan mengikuti onboarding 2FA bila diwajibkan oleh kebijakan `BD-04`.

### 2.2 Evaluasi Route Starter `DELETE /settings/profile` (`OQ-11` / [ADR-004](../07-decisions/ADR-004-account-deactivation-and-restrictive-fk.md) — Arah Kebijakan `Approved`; Detail Terbuka; `Implementation Not Authorized`)
- Audit repository memverifikasi bahwa `aivis-web/routes/settings.php` masih mengekspos `DELETE /settings/profile` (`profile.destroy`) dari Laravel React Starter Kit (`ProfileController::destroy()` saat ini mengeksekusi `$user->delete()`).
- **Pemisahan Isu:** Kebijakan deactivation ini terpisah secara konseptual dari Audit Trail immutability (`BR-114`) dan dari retensi/anonimisasi (`DD-06` `[Pending Decision]`).
- **Keputusan Arah Kebijakan (`ADR-004`, `2026-12-20`):**
  1. Hard-delete melalui `DELETE /settings/profile` **tidak** menjadi mekanisme penghapusan akun yang berlaku untuk AIVIS.
  2. Akun menggunakan mekanisme **deactivation** dengan penanda seperti **`deactivated_at`**.
  3. Deactivation harus mencakup **pencabutan seluruh sesi dan token yang relevan** (bukan hanya perangkat/sesi aktif).
  4. Relasi historis yang memerlukan identitas pengguna dilindungi dengan arah **`ON DELETE RESTRICT`** atau **`NO ACTION`**, bukan `CASCADE DELETE`.
- **Keputusan Tambahan (`v1.35`/`v1.36`/`v1.36.1`):** deaktivasi (`ACCOUNT_DEACTIVATED`) dan reaktivasi (`ACCOUNT_REACTIVATED`) eksklusif **`system_administrator`**, tanpa workflow pengajuan in-app di VS1, mencabut seluruh PAT & sesi web, reaktivasi tidak memulihkan token lama, tidak mengubah status perusahaan klien, serta mempertahankan WO/Session/pending review (reassignment eksplisit + permission + SoD). `audit_logs.target_user_id` (`FK -> users.id ON DELETE RESTRICT`) melindungi atribusi historis. **Detail yang Tetap Terbuka (`OQ-11`):** detail teknis pencabutan seluruh sesi/token, kontrak JSON Schema keluarga payload `OQ-11`, serta retensi/privasi/anonimisasi (`DD-06` / `GAP-08`). Route, controller, model, migration, dan FK **belum diubah** (`Implementation Not Authorized`).

---

## 3. Autentikasi Mobile API (`TD-02` / [ADR-008](../07-decisions/ADR-008-auth-token-invitation-and-api-envelope-policy.md) — `Approved`; `Implementation Partially Authorized` sejak `2026-12-22`)

- **Keputusan Disetujui (`ADR-008`, `2026-12-21`):** **Laravel Sanctum Personal Access Tokens (PAT)** *(package `laravel/sanctum` versi `4.5.0` sudah terpasang dan tercatat pada dependency; route API scaffold tersedia. Implementasi dan verifikasi alur autentikasi tetap belum selesai)*.
- **Kontrol Keamanan Token:**
  1. Setiap login (`POST /api/v1/auth/login`) wajib menyertakan `device_id` dan `device_name` agar **1 PAT terikat per perangkat**.
  2. Hanya akun `staff` yang memiliki RoleSlug `field_inspector` dan tidak memiliki RoleSlug `client_representative` yang boleh menerbitkan PAT AIVIS Field; multi-role internal diperbolehkan.
  3. **TTL absolut `90` hari** sejak diterbitkan (**tidak** diperpanjang otomatis karena aktivitas sinkronisasi); token kedaluwarsa wajib re-auth.
  4. **Maksimum `3` perangkat aktif per akun**; login perangkat ke-4 ditolak sampai token perangkat lama dicabut.
  5. `POST /api/v1/auth/logout` mencabut hanya token perangkat aktif (`data.revoked = true`); **account deactivation (`ADR-004`) mencabut seluruh token relevan**.
  6. Di sisi AIVIS Field, token wajib disimpan pada **`flutter_secure_storage`** (`TD-08`), **tidak** dicatat ke application logs, dan tidak pernah disimpan di `GetStorage` atau SQLite plaintext.

- **Batas Otorisasi Implementasi (diperluas `2026-12-23`):** Otorisasi parsial VS1 mencakup `POST /auth/login`, `POST /auth/two-factor-challenge`, `POST /auth/logout`, `GET /auth/me`, fondasi Sanctum PAT, penyimpanan/pembacaan role khusus autentikasi, `users.deactivated_at` beserta pemeriksaan status, `mobile_auth_challenges`, API rate limiter, middleware PAT/eligibility `field:mobile`, dan satu event `auth.logout` pada unified `audit_logs`. Otorisasi ini tetap terbatas pada autentikasi mobile; **source-code execution ditahan sampai rekonsiliasi dokumentasi ini lulus independent review**.
- **Tidak Diotorisasi:** Controlled Account Invitation (`TD-05`), Work Orders, sync, Evidence, full RBAC/permission matrix, UI administrasi role, workflow admin deactivation/reactivation, pencabutan seluruh PAT/sesi web, general Audit Log module/viewer, dan endpoint lain.
- **Open Questions tetap terbuka:** `OQ-07` untuk matriks permission lengkap (keputusan ini hanya mobile eligibility VS1); `BD-04`/`OQ-10` untuk kewajiban 2FA universal/per-role (akun `field_inspector` tanpa 2FA tetap dapat login; bila 2FA sudah enabled+confirmed, challenge wajib); `OQ-11` untuk workflow deaktivasi dan pencabutan semua sesi/token; `DD-06`/`GAP-08` untuk retensi/privasi; detail fisik/schema keluarga event unified `audit_logs` yang belum diputuskan.

---

### 3.1 Kebijakan Autentikasi Mobile VS1 yang Diratifikasi (`2026-12-23`)

**Identitas dan kelayakan akun**
- Delapan nilai `RoleSlug` tetap verbatim: `system_administrator`, `sales_account_officer`, `project_coordinator`, `field_inspector`, `technical_reviewer`, `quality_approver`, `finance_officer`, `client_representative`.
- Persistensi role menggunakan pivot `user_roles` dengan unique `(user_id, role_slug)` dan PHP Backed Enum sebagai sumber nilai. Tidak ada `roles` table dinamis yang diwajibkan oleh keputusan ini.
- `account_type` merupakan klasifikasi hasil role: `staff` untuk role internal dan `client` untuk `client_representative`; bukan sumber otoritas yang dapat dikirim client.
- Kombinasi role internal dan `client_representative` ditolak fail-closed. Multi-role internal tetap boleh. AIVIS Field hanya untuk akun `staff` dengan `field_inspector`; role tambahan tidak memberi permission tambahan di mobile.
- Email wajib terverifikasi (`email_verified_at` terisi) sebelum challenge 2FA atau PAT dapat diterbitkan. `users.deactivated_at` nullable menjadi penanda status; nilai terisi membuat akun tidak aktif untuk autentikasi mobile.

**2FA dan challenge**
- Jika 2FA telah diaktifkan dan dikonfirmasi, faktor kedua wajib diselesaikan sebelum PAT. Jika belum diaktifkan, keputusan ini tidak mewajibkan aktivasi 2FA bagi semua `field_inspector`.
- Challenge database-backed menyimpan `challenge_hash` SHA-256, `user_id`, `device_id`, `device_name`, `failed_attempts`, `expires_at`, `consumed_at`, dan `created_at`. Tidak menyimpan nilai challenge mentah, password, TOTP secret/code, recovery code, atau PAT.
- Challenge terikat pada identitas perangkat dari login pertama, berlaku `5` menit, sekali pakai, maksimal `5` kegagalan, dan diverifikasi secara atomik dengan row lock. Recovery code single-use.

**PAT dan perangkat**
- Target setiap PAT Field memiliki tepat satu ability: `field:mobile`; wildcard `*` dilarang. **Status kode terverifikasi:** `aivis-web/app/Services/MobilePersonalAccessTokenIssuer.php:80` sudah menetapkan `'abilities' => ['field:mobile']` (catatan lama tentang wildcard `*` telah dikoreksi).
- PAT TTL absolut `90` hari dari penerbitan; tidak ada refresh token atau auto-extension pada VS1.
- Maksimum `3` perangkat aktif per akun dengan dua pemeriksaan: pre-check sebelum `202` challenge (dan sebelum direct PAT path) menolak perangkat baru keempat tanpa challenge; final re-check dilakukan atomik dengan row lock tepat sebelum PAT. Same-device rotation mengecualikan current PAT perangkat yang sama dari hitungan, dan tidak mencabut PAT perangkat lain. `device_id` UUID v4 dihasilkan pada instalasi pertama dan disimpan dalam `flutter_secure_storage`; `device_name` wajib, trimmed 1–255 karakter.
- PAT hanya disimpan di `flutter_secure_storage`; jangan simpan di GetStorage, SQLite plaintext, atau application log.

**Rate limiting dan pemeriksaan ulang**
- Login API: `5` request/menit, kunci email ternormalisasi + IP. Challenge API: `5` request/menit, kunci `user_id` yang di-resolve server dari record challenge + IP; challenge invalid/unresolvable memakai fallback bucket berbasis IP. Jangan gunakan raw `challenge_id` sebagai identitas pengguna. Batas percobaan gagal challenge `5` tetap terpisah dan tidak reset mengikuti jendela rate limit.
- Tepat sebelum penerbitan PAT, backend memeriksa ulang email verified, akun aktif, eligibility role/account_type, larangan role campuran, status 2FA enabled+confirmed untuk challenge path, dan kecocokan perangkat.
- Pada setiap endpoint mobile terlindungi **selain logout**, backend memeriksa ulang status akun/email, role eligibility, dan ability `field:mobile`. Akun nonaktif/tidak verified atau token invalid: `401`; role tidak eligible atau ability hilang: `403`. `POST /auth/logout` dikecualikan hanya dari dynamic eligibility checks, tetapi tetap wajib `auth:sanctum` + ability `field:mobile`.

**Audit logout terbatas (`2026-12-24` Ratified Foundation)**
- Logout mencabut PAT saat ini dan mencatat `auth.logout` ke unified `audit_logs` dalam satu transaksi atomik. Fondasi skema fisik (`actor_type VARCHAR(32) NOT NULL`, `action VARCHAR(64) NOT NULL`, `entity_type VARCHAR(64) NOT NULL`, `client_id BIGINT UNSIGNED NULL` tanpa FK sementara, `correlation_id=NULL`, `target_user_id=NULL` FK `RESTRICT`, `ip_address VARCHAR(45) NULL`, `user_agent TEXT NULL`, `context_json={"schema_version": 1, "channel": "mobile_api"}`, tanpa `updated_at`/`deleted_at`) dan parameter opsional `?string $requestId = null` pada `MobileApiResponse::success()` telah diratifikasi `2026-12-24` sehingga `audit_logs.request_id` identik dengan `meta.request_id`. Larangan pencatatan secret tetap mutlak; event ini bukan otorisasi general Audit Log module, reader endpoint, `OQ-07`/`ES-OPEN-10`, `ES-OPEN-11`, `OQ-11`, `BD-04`, maupun `DD-06`/`GAP-08`.

### 3.2 Keputusan Tambahan Autentikasi Mobile — DP-AUTH-17 dan DP-AUTH-18 (`2026-12-23`)

- **DP-AUTH-17 — Logout eligibility exception:** `POST /api/v1/auth/logout` tetap menggunakan `auth:sanctum` dan wajib memeriksa ability `field:mobile`, tetapi tidak menjalankan dynamic eligibility guard untuk status aktif, email terverifikasi, atau role `field_inspector`. Pengecualian hanya berlaku pada logout current PAT; seluruh endpoint mobile lain tetap mengikuti DP-AUTH-16. Logout tetap menulis `auth.logout` dan mencabut current PAT dalam satu transaksi.
- **DP-AUTH-18 — Two-stage device cap:** periksa batas `3` perangkat aktif sebelum menerbitkan 2FA challenge; perangkat baru keempat ditolak `400 DEVICE_LIMIT_REACHED` tanpa challenge. Periksa ulang secara atomik dengan row lock tepat sebelum PAT issuance. Same-device rotation boleh mengganti PAT aktif milik perangkat yang sama, tanpa mencabut token perangkat lain; jika kapasitas berubah setelah challenge diterbitkan dan batas tidak tersedia pada pemeriksaan final, kembalikan `400 DEVICE_LIMIT_REACHED`, invalidasi challenge, dan jangan terbitkan PAT.

## 4. Alur Autentikasi & Isolasi Portal `[Proposed]`

```mermaid
sequenceDiagram
    participant User as Staff / Client / Field Inspector
    participant Web as AIVIS Web (Fortify + Session)
    participant API as AIVIS API /api/v1 (Sanctum PAT)
    participant Policy as RBAC Policy + Tenant Scope

    alt AIVIS Web (Staff / Client)
        User->>Web: POST /login (Email + Password)
        Web->>Web: Cek akun aktif, Email Verified, & 2FA Challenge (sesuai BD-04)
        Web->>Policy: Verifikasi account_type (staff vs client) & Role Enum
        Policy-->>User: Redirect ke /staff/* atau /client/* (terisolasi per client_id)
    else AIVIS Field (Mobile)
        User->>API: POST /api/v1/auth/login (email, password, device_id, device_name)
        API->>Policy: Cek email verified, akun aktif, dan role field_inspector
        alt 2FA enabled dan confirmed
            API-->>User: 202 challenge_id (tanpa PAT)
            User->>API: POST /api/v1/auth/two-factor-challenge (challenge_id, method, code)
            API->>Policy: Recheck email, status, role, 2FA, dan device binding
            API-->>User: 200 PAT dengan ability field:mobile
        else 2FA tidak aktif
            API-->>User: 200 PAT dengan ability field:mobile
        end
        User->>API: Protected Mobile API request (Authorization: Bearer ...)
        API->>Policy: Check status akun, email, role eligibility, dan ability field:mobile
        Policy-->>User: Respons hanya untuk akses yang masih eligible
    end
```

---

## 5. Arsitektur Otorisasi (RBAC, Exclusivity, SoD & Isolasi Tenant) (`TD-04` — Forward Baseline `Stage A3`, `2026-12-21`; `Implementation Not Authorized`)

> *Catatan Rancangan (`[Proposed Implementation Design]`):* Nama class Policy dan method di bawah (`ProjectPolicy`, `FindingPolicy::confirm`, `FindingPolicy::assignSeverity`, dll.) merupakan **contoh rancangan implementasi** untuk Phase 3+ dan **belum ada** di repository saat ini.

1. **Delapan `RoleSlug` Verbatim & Klasifikasi Akun (`Stage A3 Group A1`):**
   - **Internal (`7`):** `system_administrator`, `sales_account_officer`, `project_coordinator`, `field_inspector`, `technical_reviewer`, `quality_approver`, `finance_officer`.
   - **Eksternal / Client (`1`):** `client_representative`.
   - **Tanpa penambahan slug baru** (`commercial_officer`, `report_preparer`, `report_reviewer`, `authorized_report_operator` dilarang). Permission CRUD legacy **tidak** diadopsi otomatis.
2. **Permission Workflow Disetujui (`Stage A3 Group B`):** `commercial_readiness.verify` (`sales_account_officer` yang ditunjuk), `report.prepare` (`project_coordinator`), `report.review` (`technical_reviewer`), `report.approve` (`quality_approver`), dan `report.issue` (penunjukan terpisah; **tidak** otomatis diberikan kepada `quality_approver` atau `system_administrator`). Seluruh hak akses efektif dikendalikan via **Laravel Policies** dan permission yang sesuai.
3. **Eksklusivitas Akun Internal vs. Eksternal (`Stage A3 Group C`):** satu user **tidak boleh** memiliki kombinasi `client_representative` dengan salah satu dari `7` role internal. Berlaku di seluruh jalur pemberian dan perubahan role; validasi **wajib server-side** (bukan hanya UI). Multi-role internal diperbolehkan tetapi tetap tunduk pada SoD. *(Belum diimplementasikan.)*
4. **Segregation of Duties (`Stage A3 Group F`):** tepat `5` aturan SoD wajib diperiksa berdasarkan **identitas pengguna** (bukan hanya perbedaan Role Enum) pada transaksi atau `Report` yang sama (lihat daftar lengkap di [ACTORS-AND-PERMISSIONS.md](../01-product/ACTORS-AND-PERMISSIONS.md) `§5`).
5. **Isolasi Tenant Client Portal — `client_id` Fail-Closed (`Stage A3 Group A3`, `Rule #20`):** tenant key aktif tetap **`client_id`** (bukan `client_company_id`). Seluruh query dan akses resource Client Portal wajib dibatasi pada `client_id` milik user terautentikasi **dan** diverifikasi ganda di Policy; `client_id` `null`, tidak diketahui, atau tidak dapat diverifikasi wajib menghasilkan akses ditolak (`403`/`404`) atau hasil kosong.
6. **Otoritas Eksklusif Technical Reviewer:** aturan bisnis `[Confirmed]` — hanya `technical_reviewer` yang berwenang mengonfirmasi `Finding` dan menetapkan `formal_severity` resmi (`Low`, `Medium`, `High`, `Critical`); AI dilarang menetapkan/mengubahnya.
7. **Rate Limiting:** mempertahankan throttle Fortify (`5/menit` login & two-factor) dan menerapkan rate limiting terpisah untuk endpoint `/api/v1/auth/login` serta `/api/v1/sync/*`.
8. **Boundary Evidence & Administrative Recovery (`ADR-010`, `ES-003`, `ES-015`, `ES-039`, `2026-12-24` Ratified):** Authenticated Backend Streaming Evidence memeriksa sesi Web atau Bearer PAT, domain-specific Laravel Policy, permission eksplisit, relasi parent business-record, dan tenant `client_id` *fail-closed*. Administrative Recovery memakai dua permission terpisah (`device_audit_recovery.create` dan `device_audit_recovery.approve`); **hanya individu `system_administrator` yang ditunjuk secara individual** dapat dipertimbangkan menerimanya (`system_administrator` saja tidak otomatis memberikan kedua permission; creator ≠ approver; tanpa approver berbeda status tetap `PENDING_REVIEW`; `ACCEPTED_AS_ADMINISTRATIVE_RECORD` hanya mengonfirmasi kelengkapan catatan administratif; `REJECTED` dipertahankan). Mekanisme teknis grant/revoke, physical schema, tabel assignment, enum, endpoint, Policy, middleware, delegasi, dan workflow tambahan belum ditetapkan (`ES-OPEN-11` tetap `OPEN`).
9. **Default-Deny Granular RBAC & Manual Annotation Web Phase 4 (`2026-12-24` Ratified Design Decision; `Implementation Not Authorized`; `Runtime Enforcement Not Implemented/Verified`):** Seluruh otorisasi mengikuti prinsip **default deny**: permission eksplisit per operasi; `read` tidak otomatis menyiratkan `create`/`update`/`delete`/`archive`/`approve`/`issue`/`download`/`export`; pemeriksaan mencakup authenticated identity, `RoleSlug`/permission, object scope, business relationship, assignment scope, dan tenant `client_id` (*fail-closed* untuk Client); `RoleSlug` tidak otomatis menerima CRUD dan permission legacy tidak diadopsi otomatis; endpoint baru tidak otomatis terbuka karena user login/verified; hanya `8` `RoleSlug` resmi. Khusus **Manual Annotation Web Phase 4** ([ADR-010 §3.7](../07-decisions/ADR-010-local-evidence-storage-domain-separation-and-device-audit-recovery.md)): hanya `technical_reviewer` yang boleh membuat/menyimpan/membaca langsung `evidence_annotations` dalam cakupan pekerjaannya (`system_administrator` tidak otomatis, `field_inspector` domain terpisah, `client_representative` tanpa akses langsung); `author_type` konseptual = `technical_reviewer` *(bukan keputusan physical DB enum/schema)*; immutable pasca simpan; Mobile Post-VS1. *(Keputusan desain ini belum diimplementasikan di source code.)*
10. **Ketentuan yang Tetap Terbuka:** kebijakan 2FA per role (`BD-04`/`OQ-10`, terpisah dari `TD-03` Fortify), detail teknis pencabutan sesi/token (`OQ-11`) & `DD-06` (`GAP-08`), representasi fisik `author_type` & jenis anotasi masa depan, `ES-OPEN-11` (physical schema & detail bukti/review Administrative Recovery), serta matriks permission endpoint non-workflow lainnya (`OQ-07` / `ES-OPEN-10` `OPEN / PARTIAL`). *(Permission rekonsiliasi/review konflik `ADR-006` / `GAP-01`, otoritas `OQ-11`, serta mapping Manual Annotation Web Phase 4, Administrative Recovery designated `system_administrator`, dan default-deny RBAC telah diputuskan.)*

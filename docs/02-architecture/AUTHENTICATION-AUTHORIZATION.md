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

### 2.1 Provisioning Akun (`TD-05` — `[Recommended]` / `[Pending Decision]`)
- Tidak ada pendaftaran publik bebas.
- **Default Rekomendasi:** **Controlled Account Invitation** — admin berwenang membuat catatan akun Staff atau Client (terikat pada `client_id`) lalu sistem mengirim tautan undangan bertanda tangan (*signed URL*) berbatas waktu. Melalui tautan tersebut pengguna mengaktifkan akun, memverifikasi email, menetapkan password kuat sendiri (admin tidak pernah melihat password plaintext), dan mengikuti onboarding 2FA jika diwajibkan oleh kebijakan `BD-04`.

### 2.2 Evaluasi Route Starter `DELETE /settings/profile` (`BD-03` — `[Pending Decision]`)
- Audit repository memverifikasi bahwa `aivis-web/routes/settings.php` masih mengekspos `DELETE /settings/profile` (`profile.destroy`) dari Laravel React Starter Kit.
- **Pemisahan Isu:** Penonaktifan route self-deletion ini merupakan bagian dari **Account Deletion / Deactivation Policy** di bawah controlled account provisioning (**dipisahkan secara konseptual dari Audit Trail immutability `BR-114`**).
- **Rekomendasi Phase 3 (`BD-03`):** Nonaktifkan self-delete profil pengguna, ganti dengan mekanisme **admin-controlled deactivation** (`deactivated_at` + pencabutan sesi Web & token Sanctum aktif), serta audit seluruh relasi FK ke `users` (`RESTRICT` / `NO ACTION`, bukan `CASCADE DELETE`) sebelum migration final.

---

## 3. Autentikasi Mobile API (`TD-02` — `[Recommended]` / `[Pending Decision]`)

- **Default Rekomendasi:** **Laravel Sanctum Personal Access Tokens (PAT)** *(belum terpasang di `composer.json`; instalasi menunggu persetujuan `BD-03`)*.
- **Kontrol Keamanan Token:**
  1. Setiap login (`POST /api/v1/auth/login`) wajib menyertakan `device_id` dan `device_name` agar token terikat perangkat.
  2. Hanya akun dengan role `Field Inspector` (atau role mobile berizin sesuai `ACTORS-AND-PERMISSIONS.md`) yang diizinkan menerbitkan token AIVIS Field.
  3. Token memiliki masa berlaku/kebijakan rotasi jelas serta dicabut instan saat `POST /api/v1/auth/logout` atau saat akun dinonaktifkan.
  4. Di sisi AIVIS Field, token wajib disimpan pada **`flutter_secure_storage`** (`TD-08`), tidak pernah pada `GetStorage` atau SQLite plaintext.

---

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
        User->>API: POST /api/v1/auth/login (email, password, device_id)
        API->>Policy: Verifikasi akun aktif & izin akses AIVIS Field
        API-->>User: 200 Bearer Token (disimpan di flutter_secure_storage)
        User->>API: GET /api/v1/work-orders (Authorization: Bearer ...)
        API->>Policy: Scope ketat hanya Work Order milik inspector terautentikasi
        Policy-->>User: 200 Daftar Work Order miliknya
    end
```

---

## 5. Arsitektur Otorisasi (RBAC & Isolasi Tenant) (`TD-04` — `[Recommended]` / `[Pending Decision]`)

> *Catatan Rancangan (`[Proposed Implementation Design]`):* Nama class Policy dan method di bawah (`ProjectPolicy`, `FindingPolicy::confirm`, `FindingPolicy::assignSeverity`, dll.) merupakan **contoh rancangan implementasi** untuk Phase 3+ dan **belum ada** di repository saat ini.

1. **Backed `Role` Enum + Laravel Policies (Contoh Rancangan):** Setiap aksi pada model (contoh rancangan: `ProjectPolicy`, `WorkOrderPolicy`, `InspectionSessionPolicy`, `FindingPolicy`, `InspectionReportPolicy`, `InvoicePolicy`, `ReinspectionRequestPolicy`, `AuditLogPolicy`) diperiksa secara eksplisit lewat `$this->authorize(...)` / `Gate`.
2. **Otoritas Eksklusif Technical Reviewer:** Aturan bisnis `[Confirmed]` — hanya role `Technical Reviewer` yang berwenang mengonfirmasi Finding dan menetapkan severity resmi (contoh rancangan policy: `FindingPolicy::confirm` dan `FindingPolicy::assignSeverity`), menolak seluruh role lain dan nol akses untuk service AI.
3. **Isolasi Tenant Client Portal:** Seluruh controller dan query di bawah `/client/*` wajib melakukan scoping eksplisit berdasarkan `$request->user()->client_id` **dan** diverifikasi ganda pada Policy sehingga akses lintas `client_id` selalu mengembalikan `403`/`404`.
4. **Rate Limiting:** Mempertahankan throttle Fortify (`5/menit` login & two-factor) dan menerapkan rate limiting terpisah untuk endpoint `/api/v1/auth/login` serta `/api/v1/sync/*`.

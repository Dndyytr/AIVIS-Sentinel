# Security & Privacy Policy — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Kebijakan keamanan aplikasi, privasi data terhadap model AI gratis, pertahanan berlapis Audit Trail (`BR-114`), keamanan kredensial Kilo Code/OpenRouter BYOK, serta kontrol keamanan repository Git.

---

## 1. Keamanan Autentikasi, Akun & Isolasi Data

1. **Web Authentication (`TD-03` `[Approved]/[Verified]` vs. `BD-04` `[Pending Decision]`):**
   - Public Registration dan Passkeys tetap nonaktif; Email Verification, fitur 2FA, Password Confirmation, dan Password Reset aktif.
   - Kewajiban 2FA per role (role wajib vs opsional + middleware enforcement) diterapkan setelah keputusan `BD-04`.
2. **Account Deletion / Deactivation Policy (`BD-03` `[Pending Decision]`):**
   - Route starter `DELETE /settings/profile` dievaluasi untuk dinonaktifkan dan diganti dengan **admin-controlled deactivation** yang mencabut seluruh sesi Web & token Sanctum aktif.
   - Seluruh relasi FK ke `users` wajib memakai `ON DELETE RESTRICT` / `NO ACTION` sebelum migration final.
3. **Tenant Isolation Client Portal:** Seluruh akses Client wajib disaring berdasarkan `client_id` milik user pada level query **dan** Policy.
4. **Keamanan Mobile & Evidence (`TD-08`..`TD-10` — `[Recommended]` / `[Pending Decision]`):**
   - Token Sanctum PAT (`TD-02`) direkomendasikan disimpan terenkripsi pada `flutter_secure_storage` (`TD-08`, belum terpasang di `pubspec.yaml`), bukan `GetStorage` plaintext (`TD-09` direkomendasikan khusus preferensi ringan non-sensitif).
   - Original Evidence immutable sejak ditangkap di perangkat dan saat diverifikasi di server; direkomendasikan disimpan pada penyimpanan privat (`TD-10`: `storage/app/private` lokal / S3 privat produksi), diverifikasi integritasnya dengan SHA-256, dan diakses hanya lewat otorisasi/signed URL jangka pendek.

---

## 2. Pertahanan Berlapis Audit Trail (`BR-114`) `[Confirmed]` / `[Proposed]`

Database RDBMS (termasuk PostgreSQL) tidak otomatis membuat tabel bersifat append-only, dan guard Eloquent Model saja tidak memadai. AIVIS Sentinel menerapkan **pertahanan berlapis (*defense-in-depth*)**:
1. **API & Web Layer:** Tidak ada route/controller untuk mengedit (`PUT`/`PATCH`) atau menghapus (`DELETE`) `audit_logs`; hanya endpoint baca (`GET`) terotorisasi.
2. **Application Layer:** Model `AuditLog` dan `AuditService` menolak setiap pemanggilan `update`, `delete`, dan `forceDelete`.
3. **Database Privilege Layer:** Database runtime user aplikasi hanya diberi hak **`INSERT`** dan **`SELECT`** pada `audit_logs` — **tanpa privilege `UPDATE` maupun `DELETE`**.
4. **Role Separation (Staging/Produksi):** Memisahkan kredensial DB **migration owner** (hanya untuk DDL/deploy) dari **application runtime user**.
5. **Authorized Read Access:** Audit event tetap dapat dibaca (`SELECT`) oleh peran berwenang sesuai `BR-114`.

---

## 3. Kebijakan Privasi Penggunaan Model AI Gratis `[Confirmed]`

> [!CAUTION]
> **Harga gratis tidak berarti pemrosesan data otomatis bersifat privat.** Provider gratis dapat mencatat, meninjau, atau memproses prompt/media sesuai ketentuan layanan masing-masing.

Aturan wajib yang berlaku untuk seluruh pengembang, agent (Antigravity, Kilo Code, Codex), dan modul Visual Intelligence:
1. **Dilarang keras** mengirim file `.env`, secrets, atau credentials ke provider/model AI mana pun.
2. **Dilarang keras** mengirim API Key atau token autentikasi.
3. **Dilarang keras** mengirim dump database produksi.
4. **Dilarang keras** mengirim data pribadi (PII) Client maupun Staff.
5. **Dilarang keras** mengirim **Original Evidence milik klien** kepada provider gratis tanpa penilaian privasi formal dan izin yang sesuai.
6. **Wajib** menggunakan data ilustratif dan gambar uji non-sensitif selama fase development dan pengujian.
7. **Wajib** mencatat batasan privasi dan kebijakan retensi data setiap provider/model yang digunakan sebelum diaktifkan.

---

## 4. Keamanan Kredensial & Kontrol Biaya Kilo Code (OpenRouter BYOK) `[Confirmed]` / `[Proposed]`

*(Status verifikasi runtime/operasional: **`[Pending]`** hingga checkpoint Wave 4 `BD-05` — tidak diklaim sudah aktif.)*

1. **Pemisahan OpenRouter BYOK vs. Kilo Gateway:** Provider utama wajib OpenRouter BYOK (bukan Kilo Gateway / `Auto Free` / `kilo-auto/free` / `kilo-auto/small`).
2. **Audit Precedence 5 Level & Seluruh 10 Jalur Inference (`A–J`):**
   - Precedence resmi: `1. Session Override -> 2. Last Picked per Agent -> 3. Per-Agent Model Config -> 4. Global Model Config -> 5. Auto Free [DILARANG]`.
   - Logout dari Kilo Gateway dilakukan sebagai langkah verifikasi, namun **bukan pengganti pemeriksaan model efektif pada setiap sesi**.
   - Jalur yang wajib diaudit pada Wave 4 (`BD-05`): Main/Agentic & Session Override, `small_model`, `subagent_model`, `memory_model`, `agent.compaction.model`, Per-Agent override, Per-Task/Subagent/Workflow override, Autocomplete (dinonaktifkan dahulu), **Speech-to-Text (`experimental.speech_to_text_model`, `experimental.speech_to_text_base_url`, autentikasi — nonaktifkan bila tidak terverifikasi USD 0 via OpenRouter BYOK)**, serta Provider vs. Model Fallback & Rate Limit (hentikan eksekusi pada HTTP `429` dan laporkan).
   - **Prinsip Fail-Closed:** Jika model efektif sesi atau jalur billing tidak dapat diverifikasi USD 0 melalui OpenRouter BYOK, hentikan sesi atau nonaktifkan fitur/fallback terkait.
3. **Penyimpanan Kredensial:** Prioritaskan konfigurasi global di luar repository (Windows: `C:\Users\<Username>\.config\kilo\kilo.jsonc`) atau environment variable (bila didukung); **dilarang keras** menyimpan API Key pada file proyek (`kilo.jsonc`, `.kilo/kilo.jsonc`, `.env` ter-commit), mencetaknya ke terminal/log, atau memasukkannya ke prompt/PRD.

---

## 5. Keamanan Repository Git & Hygiene

- Root [.gitignore](../../.gitignore) (di-commit lokal pada `6b77e58`, belum di-push) melindungi `.env`, `.env.*` (kecuali `.env.example`), `*.sqlite*`, `*.db`, `*.pem`, `*.key`, `*.p12`, `*.pfx`, `*.jks`, `*.keystore`, `key.properties`, `*credentials*.json`, `vendor/`, `node_modules/`, build output Laravel/Flutter termasuk `/aivis_mobile/android/build/`, `storage/app/private/*`, dan `*.log`.
- Dilarang melakukan history rewrite, force push, atau menghapus commit pondasi styling `827c9cc` (`aivis-web/resources/css/app.css`).
- Sebelum Phase 3, pertimbangkan mengaktifkan GitHub Secret Scanning atau scanner entropi (`gitleaks`) dengan persetujuan terpisah (`R-01`).

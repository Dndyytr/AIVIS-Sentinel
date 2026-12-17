# Test Strategy — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Strategi pengujian otomatis, piramida test lintas `aivis-web/` dan `aivis_mobile/`, skenario pengujian wajib untuk Vertical Slice 1 dan Business Rules (`BR-111`..`BR-114`), serta pengujian performa.

---

## 1. Toolchain Pengujian Terverifikasi `[Verified]`

| Aplikasi | Test Runner & Static Gates | Perintah Standar |
| :--- | :--- | :--- |
| **`aivis-web/` (Backend & Web)** | PHPUnit `12.5.48` (`phpunit.xml`), Larastan `v3.16.0` (PHPStan Level 7), Laravel Pint `v1.33.0`, Vite Plus (`vp check` dengan `denyWarnings: true`), TypeScript (`tsc --noEmit`) | `composer ci:check` *(atau terfokus: `php artisan test --compact --filter=...`)* |
| **`aivis_mobile/` (Flutter)** | `flutter_test`, `flutter_lints ^6.0.0` (`analysis_options.yaml`), integration test | `flutter analyze` & `flutter test` |

---

## 2. Piramida & Cakupan Pengujian Wajib `[Proposed]`

### 2.1 Backend & Web (`aivis-web/` — PHPUnit Feature & Unit Tests)
1. **Commercial Readiness Gate (Positif & Negatif — `INV-01`, `INV-02`):**
   - Test fixture / seed data sah menyediakan `Quotation = Accepted` AND `Commercial Readiness = Verified`; pembuatan Project lulus melalui validasi bisnis sesungguhnya (tanpa bypass flag, skip validation, maupun mock approval).
   - **Uji negatif wajib:** pembuatan Project ditolak (`422`) bila hanya `Inspection Request = Qualified`, atau `Quotation != Accepted`, atau `Commercial Readiness != Verified`.
2. **Authentication, RBAC & Tenant Isolation (`TD-03`, `BD-04`):**
   - Verifikasi public registration tetap nonaktif; controlled invitation bekerja; enforcement 2FA per role sesuai keputusan `BD-04`.
   - Isolasi tenant Client Portal: Client A mengakses resource Client B wajib `403`/`404`.
   - Field Inspector mengakses Work Order milik inspector lain wajib `403`.
3. **Sync, Partial Upload, Timeout Idempotency & `/finalize` (`BR-111`, `BR-112`, `INV-03`, `INV-04`):**
   - Penolakan `422` bila ada required Inspection Point kosong tanpa exception+alasan (`BR-111`).
   - Partial sync: metadata + results diterima namun 1+ file Evidence belum terunggah → **field respons API** `server_sync_status` tetap `Pending` (belum ada record pada `sync_receipts`, sehingga agregat `Synchronization Status` Session belum `Synced`) dan `/finalize` menolak `422` dengan daftar `missing_evidence_uuids`.
   - Verifikasi checksum SHA-256: mismatch ditolak `422` & tercatat di `evidence_upload_attempts`.
   - **Idempotent retry pasca timeout:** pengiriman ulang dengan `Idempotency-Key` sama tidak menciptakan duplikasi record maupun file dan mengembalikan ack konsisten.
   - **Conflict (`409`):** percobaan menimpa Inspection Session ketika agregat `Synchronization Status` Session di Backend sudah `Synced` ditolak dengan `409 Conflict` (sementara `Inspection Session Business Status = Submitted` juga tidak pernah dikembalikan atau ditimpa diam-diam); koreksi hanya berhasil melalui alur authorized revision (`result_revisions` — `BR-112`).
4. **AI Governance Firewall (Phase 4 — `[Proposed Implementation Design]`):**
   - Menggunakan fake/mock `laravel/ai` (tanpa panggilan API eksternal pada CI).
   - Membuktikan job AI hanya menulis ke tabel advisory usulan `ai_preliminary_analyses` (dan opsional anotasi dengan contoh `author_type = "ai_advisory"` — `[Proposed Example — Not Official Enum]`), tidak pernah membuat Finding terkonfirmasi atau mengisi `formal_severity`.
5. **Reporting, Billing, Reinspection & Audit Trail (`INV-05`..`INV-11`, `BR-113`, `BR-114`):**
   - Maksimal 1 main final report per Project (`INV-07`); revisi menghasilkan versi baru (`INV-08`).
   - Invoice deposit/milestone terbit tanpa menunggu final report (`INV-09`).
   - `Reinspection Request` disetujui menciptakan WO & Session baru tanpa menimpa Original Finding (`INV-05`, `INV-06`).
   - Percobaan `UPDATE`/`DELETE` pada `audit_logs` ditolak di level API, Model/Service, dan privilege DB runtime user (`BR-114`).

### 2.2 Mobile (`aivis_mobile/` — Flutter Unit, Widget & Sync Tests)
1. Validasi `BR-111` lokal menolak submit bila ada required point kosong tanpa exception+alasan.
2. Ketahanan offline (Drift/SQLite): setelah submit saat offline + restart state, `business_status = Submitted` dan `local_sync_status = Pending` (bukan `Synced`).
3. Simulasi `Timeout / 503` di tengah upload 3 Evidence:
   - `business_status` tetap `Submitted` (tidak kembali ke `In Progress`);
   - Mobile tidak menyimpulkan status Server dari timeout;
   - Rekonsiliasi via `GET /api/v1/sync/sessions/{clientUuid}/status` atau retry selektif dengan `Idempotency-Key` sama berjalan tanpa duplikasi;
   - Agregat lokal berubah ke `Synced` hanya setelah respons resmi `/finalize`.
4. Skenario `401` (stop loop, minta re-auth), `422` (tampilkan detail validasi), dan `409 Conflict` (tampilkan status `Conflict` tanpa menimpa data).
5. Verifikasi keamanan token: Sanctum PAT hanya dibaca/ditulis melalui `flutter_secure_storage`, tidak pernah ke `GetStorage` atau log.

---

## 3. Pengujian Performa `[Pending Source Input]`

Target kuantitatif latensi endpoint API, ukuran maksimum file Evidence, serta waktu rendering PDF Report akan diselaraskan dengan katalog NFR resmi setelah dipasok pada gate `BD-02` (lihat [SYSTEM-AND-NFR-REQUIREMENTS.md](../01-product/SYSTEM-AND-NFR-REQUIREMENTS.md)).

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
   - Penolakan `422` bila ada required Inspection Point gagal `BR-111` / aturan kondisional `result_outcome` (Verbatim Title Case: `Normal`/`Finding` wajib `result_value`; `Not Accessible`/`Not Applicable` wajib `exception_status` + `exception_reason`).
   - Session create mengembalikan `201 Created` + `Location` (baru), `200 OK` (replay identik), dan `409 SESSION_CLIENT_UUID_PAYLOAD_MISMATCH` (UUID sama beda payload).
   - Partial sync, direct multipart private staging upload & Authenticated Backend Streaming (`ADR-010`, JPEG/PNG maks. `25 MB` [byte `MB`/`MiB` `OPEN` `ES-OPEN-02`], ekstensi/MIME/magic bytes + SHA-256, immutable canonical, header `Cache-Control: private, no-store`, `X-Content-Type-Options: nosniff`, `Content-Disposition: attachment`, binary access audit, canonical auto-delete disabled): `/finalize` (tanpa body, UUID-v4) menolak `422 SESSION_FINALIZATION_NOT_READY` (non-terminal; dievaluasi ulang dengan key sama) tanpa membuat `sync_receipts`; sukses mengembalikan `sync_receipt_id`, strict `1:1` `sync_receipts`, & maks. `1` draft `preliminary_finding` per `result_outcome = Finding` (replay bebas duplikat). Domain Payment Proof/Completion Evidence (PDF parser + AV *fail-closed*, `ES-OPEN-03`/`04`) diuji terpisah tanpa `/finalize`/`sync_receipts`.
   - **Idempotent retry pasca timeout:** `UNIQUE (client_id, endpoint, idempotency_key)` (retensi `90` hari terminal); key sama beda payload → `409 IDEMPOTENCY_KEY_PAYLOAD_MISMATCH`.
   - **Conflict (`409`):** mapping 5 kode (`meta.reconciliation_required`) + payload identik pada server `Synced` = successful reconciliation (bukan `409`); koreksi pasca-submit lewat `BR-112`.
4. **AI Governance Firewall (Phase 4 — `[Proposed Implementation Design]`):**
   - Menggunakan fake/mock `laravel/ai` (tanpa panggilan API eksternal pada CI).
   - **Uji negatif `Privacy Gate` fail-closed (`ADR-001`):** percobaan mengirim Original Evidence klien, data rahasia industri, atau input yang tidak lolos klasifikasi kebijakan training provider (`mayTrainOnYourPrompts = true` hanya data sintetis/publik; kebijakan unknown = blokir) wajib ditolak sebelum panggilan provider (nol request AI keluar).
   - Membuktikan job AI pada dataset/fixture uji yang diizinkan hanya menulis ke domain evaluasi AI terisolasi (`ai_preliminary_analyses` `[Proposed]` dengan `test_fixture_id`/`test_input_sha256` serta anotasi evaluasi uji terpisah), tidak pernah merujuk `evidence_id` Original Evidence klien, tidak pernah ditampilkan sebagai overlay pada Client Evidence Viewer, serta tidak pernah membuat `Finding` terkonfirmasi atau mengisi `formal_severity`.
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
4. Skenario `401` (stop loop, minta re-auth), `422` biasa vs `SESSION_FINALIZATION_NOT_READY` (non-terminal retry key sama), `429` (`Retry-After`), backoff `2s` → `5m` (maks. `10` attempt/siklus), dan `409 Conflict` (stop retry, Local Conflict Quarantine non-destruktif; payload identik `Synced` = `Resolved / Server Acknowledged` lokal).
5. Verifikasi keamanan token: Sanctum PAT hanya dibaca/ditulis melalui `flutter_secure_storage`, tidak pernah ke `GetStorage` atau log.

---

## 3. Pengujian Performa `[Pending Source Input]`

Target kuantitatif latensi endpoint API, ukuran maksimum file Evidence, serta waktu rendering PDF Report akan diselaraskan dengan katalog NFR resmi setelah dipasok pada gate `BD-02` (lihat [SYSTEM-AND-NFR-REQUIREMENTS.md](../01-product/SYSTEM-AND-NFR-REQUIREMENTS.md)).

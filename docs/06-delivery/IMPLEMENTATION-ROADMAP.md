# Implementation Roadmap — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Peta jalan implementasi bertahap berbasis Vertical Slice (`[Proposed]`), urutan Phase Gate linear (`BD-06` → `BD-01` → `BD-02`/`BD-05` → `BD-03`/`BD-04`), epik backlog, dependensi paralel Antigravity ↔ Kilo Code, serta strategi rilis & CI/CD.

---

## 1. Urutan Phase Gate Linear (Tanpa Circular Dependency)

| Tahap | Gate ID | Status Aktual | Makna & Syarat Lulus |
| :--- | :--- | :--- | :--- |
| **Sebelum Phase 2** | **`BD-06`** | **`[Approved by User]`** | Master Plan Revision 1.2 Final Candidate v2 dibekukan sebagai baseline; Phase 2 diotorisasi bertahap. |
| **Preflight Awal Phase 2** | **`BD-01`** | **`[Approved with Conditions]`** | Preflight audit read-only Git existing selesai; tindak lanjut berdiri sendiri **Repository Hygiene — Root `.gitignore` & untrack Gradle report** telah di-commit lokal pada `6b77e58` (tanpa push). |
| **Selama Phase 2 — Wave 1** | **`BD-02`** | **`[Pending Source Input]` / `[Pending Decision]`** | Hanya memblokir penguncian katalog tertulis `UC` (*approximately 42 historical baseline Use Cases; exact inventory pending source input*)/`FR`/`SR`/`NFR`/`BR-001..110`/`Verbatim Status` di Wave 1 (bukan seluruh Phase 2). Penanganan arsip 30 gambar UML lama (`Generated Draft / Incomplete — Non-authoritative`) telah diputuskan pengguna (dipertahankan di lokasi asal, tidak disalin/dipakai sebagai sumber resmi); pemodelan ulang diagram di masa mendatang adalah pekerjaan terpisah. |
| **Selama Phase 2 — Wave 4** | **`BD-05`** | **`[Pending Decision]`** | Checkpoint operasional Agent Engineering Setup (Wave 4): uji koneksi live workspace MCP Antigravity, audit aktual Kilo Code (precedence 5 level, 10 jalur inference `A–J`, OpenRouter BYOK USD 0, nol API Key di repo, fail-closed), dan opsi `.codex/config.toml` root. Verifikasi runtime/operasional belum dilakukan (`[Pending]`). |
| **Sebelum Phase 3 / VS1** | **`BD-03`** | **`[Pending Decision]`** | Persetujuan Grup A (`TD-01` DB PostgreSQL, `TD-02` Sanctum, `TD-04`..`TD-12`), evaluasi `DELETE /settings/profile` + FK, model penyimpanan `Commercial Readiness`, & state transien `Syncing` server sebelum instalasi dependency, perubahan DB lokal, dan migration final Phase 3. |
| **Sebelum Phase 3 / VS1** | **`BD-04`** | **`[Pending Decision]`** | Penetapan kebijakan kewajiban 2FA per role (role wajib, role opsional, kondisi enforcement & middleware) — terpisah dari konfigurasi Fortify `TD-03` (`[Approved]/[Verified]`). |

---

## 2. Peta Jalan Fase Implementasi (Phase 1 s.d. Phase 7)

| Fase | Milestone | Deliverable Utama | Pemilik Utama | Gate Verifikasi & Review |
| :--- | :--- | :--- | :--- | :--- |
| **Phase 1** | **Master Plan Revision 1.2** *(Selesai)* | Master Plan Revision 1.2 Final Candidate v2 disetujui pengguna (`BD-06`). | Antigravity | Selesai (`BD-06 APPROVED`). |
| **Phase 2** | **Dokumentasi & Agent Engineering Setup** *(Berjalan Bertahap)* | **(1) Preflight (`BD-01`) & Repository Hygiene:** Audit read-only + root `.gitignore` & untrack Gradle report (`6b77e58` lokal, tanpa push). **(2) Wave 0–3 (`32 File Markdown E.1` — tahap saat ini):** Seluruh dokumentasi kontrol, overview, product, architecture, engineering, quality, dan delivery (`BD-02` mengunci katalog requirement saat sumber tertulis tiba). **(3) Wave 4 (`4 File Markdown E.2` + `3 Kelompok Config Root` + `BD-05` — menunggu otorisasi terpisah):** `docs/05-agent-operations/*`, root `AGENTS.md`, `.agents/`, `.kilo/` (1 custom agent awal `Flutter Mobile Engineer`), dan verifikasi runtime `BD-05` dengan prinsip fail-closed. | Antigravity *(review mobile: Kilo Code)* | `BD-01` selesai lokal; Wave 0–3 siap review; Wave 4 & `BD-05` menunggu otorisasi terpisah. |
| **Phase 3** | **Fondasi & Vertical Slice 1 (`[Proposed]`)** | **Gate Masuk: `BD-03` & `BD-04` disetujui** (+ `BD-05` sebelum Kilo aktif di `aivis_mobile/`). **Database foundation & migration sesuai keputusan `TD-01` yang disetujui pengguna** (default rekomendasi PostgreSQL; DB lokal tidak diubah sebelum disetujui); RBAC Policies; enforcement 2FA per role (`BD-04`); controlled invitation (`TD-05`); evaluasi/nonaktifkan `profile.destroy` + cek FK; Sanctum PAT (`TD-02`); pertahanan berlapis Audit Trail `BR-114`; serta 12 langkah Vertical Slice 1 menggunakan fixture sah (UI komersial penuh tetap di Phase 6). | Antigravity (`aivis-web/`) + Kilo Code (`aivis_mobile/`) | Rutin: `composer ci:check` + `flutter analyze` & `flutter test`. **Trigger Kritis Codex:** Auth/RBAC, Migrations, Sync/Evidence/Audit Trail. |
| **Phase 4** | **Finding, Visual Intelligence & Technical Review (`BP-05`)** | Finding management, Annotation terpisah, integrasi `laravel/ai` v1.6.0 (setelah `DD-01`..`DD-03` diputuskan + privacy gate), Technical Reviewer confirmation & formal severity (`INV-06`), authorized revision (`BR-112`). | Antigravity *(+ Kilo Code bila relevan)* | Rutin: automated tests. **Trigger Kritis Codex:** AI Governance Firewall & integritas revisi `BR-112`. |
| **Phase 5** | **Inspection Report, Revisi & Client Portal (`BP-06`)** | 1 main final report per Project (`INV-07`), Report Version baru tiap revisi (`INV-08`), PDF generation (pasca `DD-04`), pengiriman aman pada Client Portal terisolasi. | Antigravity | Rutin: automated tests. **Trigger Kritis Codex:** Isolasi tenant Client Portal & immutability versi report. |
| **Phase 6** | **Commercial Penuh, Billing & Reinspection (`BP-01`, `BP-02`, `BP-07`)** | UI penuh Inspection Request (`INV-01`) & Quotation (`INV-02`), Invoice deposit/milestone/final (`INV-09`) & Payment Verification, entitas `Reinspection Request` → Work Order & Inspection Session baru (`INV-05`) menjaga Original Finding utuh (`INV-06`). | Antigravity *(+ Kilo Code untuk WO Reinspection)* | Rutin: automated tests. **Trigger Kritis Codex:** Integritas alur finansial & lineage `Reinspection Request`. |
| **Phase 7** | **Dashboard, Notification, Audit Hardening & Release** | Dashboard operasional & Client, Notification informasional (`BR-113`, pilihan channel teknis menunggu `DD-05` `[Pending Decision]`), Audit Trail viewer & kebijakan retensi (`BR-114`, `DD-06`), konsolidasi CI root `.github/workflows/`, penyelarasan PHP CI, evaluasi cleanup residual (`.github/modernize/`, `chisel.php`), signing Android/iOS & final `applicationId` (`DD-07`). | Antigravity + Kilo Code | Rutin: full CI/E2E. **Trigger Kritis Codex:** Final Security, Privacy & Release Audit. |

---

## 3. Rencana Vertical Slice 1 (`[Proposed]` — 12 Langkah Demonstrasi)

Vertical Slice 1 adalah **strategi implementasi yang diusulkan (`[Proposed]`)**, bukan requirement bisnis resmi. **UI penuh Inspection Request & Quotation tetap dijadwalkan pada Phase 6**; Phase 3 menyediakan prasyarat komersial sah lewat test fixture / seed data (`Quotation = Accepted AND Commercial Readiness = Verified`) tanpa bypass flag, disertai uji penolakan negatif. Seluruh mekanisme penyimpanan & sync pada langkah 5–11 (`Drift/SQLite`, `flutter_secure_storage`, `GetStorage`, `Idempotency-Key`, `/finalize`, `evidence_upload_states`, `sync_receipts`) tetap mengikuti klasifikasi **`[Recommended] / [Pending Decision]`** (`TD-07`..`TD-11`) sampai `BD-03` disetujui.

1. Staff membuat Inspection Project (lewat validasi bisnis sesungguhnya menggunakan fixture komersial sah).
2. Staff mendaftarkan Asset dan menautkannya ke Project.
3. Staff membuat Inspection Plan beserta daftar required Inspection Points.
4. Staff membuat dan merilis Work Order kepada Field Inspector.
5. Field Inspector menerima Work Order pada AIVIS Field (tersimpan di Drift/SQLite Local State Authority).
6. Inspector menjalankan Inspection Session (`In Progress`).
7. Inspector merekam Result/Exception (`BR-111`) dan Original Evidence immutable ber-SHA-256 (`Submitted` + `Pending`).
8. Mobile mempertahankan seluruh data & Evidence secara offline melintasi mode pesawat & restart.
9. Mobile menyinkronkan data via outbox idempoten (`Idempotency-Key`), termasuk partial evidence upload, penanganan timeout aman tanpa asumsi Server state, dan retry selektif tanpa mengembalikan Session ke `In Progress`.
10. Backend memvalidasi otorisasi, `BR-111`, SHA-256 per file, idempotency replay, dan `409 Conflict`, serta memperbarui Server SSOT `evidence_upload_states`.
11. Backend memberikan acknowledgment resmi `Synced` melalui `POST /api/v1/sync/sessions/{clientUuid}/finalize` dan menulis Audit Trail (`BR-114`).
12. Staff meninjau Inspection Results dan Original Evidence di AIVIS Web Staff Portal dengan isolasi tenant Client Portal terjaga.

### Graf Dependensi & Paralelisme Vertical Slice 1 `[Proposed]`

```mermaid
flowchart LR
    VS0["VS1-0: Gate BD-03/BD-04 + DB Foundation + Auth/RBAC + Commercial Gate (Antigravity + Codex Trigger)"]
    VS1["VS1-1: Freeze API-CONTRACT.md v1 + JSON Fixtures (Antigravity + Kilo Review)"]
    W1["VS1-W1: Commercial Fixture, Project, Asset, Plan, WO Backend & Staff UI (Antigravity)"]
    W2["VS1-W2: Idempotent Sync, Partial Upload, /finalize & Staff Review UI (Antigravity)"]
    M1["VS1-M1: Flutter Scaffold, GetX, Drift/SQLite, Secure Storage, Auth (Kilo Code)"]
    M2["VS1-M2: Offline WO, Session Form (BR-111), Immutable Evidence Vault (Kilo Code)"]
    M3["VS1-M3: Outbox Worker, Partial Upload Retry, Timeout Reconciler & /finalize (Kilo Code)"]
    V1["VS1-E2E: Integrasi Online/Offline + Automated Tests + Codex Critical Audit"]

    VS0 --> VS1
    VS1 --> W1
    VS1 --> M1
    W1 --> W2
    M1 --> M2
    M2 --> M3
    W2 --> V1
    M3 --> V1
```

---

## 4. Strategi Rilis & CI/CD (`DD-07` — `[Pending Decision]`)

- **Branching & Worktree:** Pekerjaan paralel `aivis-web/` (Antigravity) dan `aivis_mobile/` (Kilo Code) berjalan pada branch/worktree terpisah setelah `API-CONTRACT.md` dibekukan pada `VS1-1`.
- **Konsolidasi CI:** Memindahkan/menyatukan pipeline dari `aivis-web/.github/workflows/tests.yml` (saat ini PHP `8.3`) ke root `.github/workflows/` dengan job paralel Web/Backend (`composer ci:check`) dan Mobile (`flutter analyze` & `flutter test`), serta menyelaraskan versi PHP target (`8.4` vs `8.3`).
- **Rilis Mobile:** Mengganti placeholder `applicationId = "com.example.aivis_mobile"` pada `aivis_mobile/android/app/build.gradle.kts` dan menyiapkan signing config rilis terpisah di luar repository (`key.properties` & `*.keystore`/`*.jks` sudah diabaikan oleh root `.gitignore` dan `aivis_mobile/android/.gitignore`).

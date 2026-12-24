# Implementation Roadmap — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Peta jalan implementasi bertahap berbasis Vertical Slice (`[Proposed]`), urutan Phase Gate linear (`BD-06` → `BD-01` → `BD-02`/`BD-05` → `BD-03`/`BD-04`), epik backlog, dependensi paralel Antigravity ↔ Kilo Code, serta strategi rilis & CI/CD.

---

## 1. Urutan Phase Gate Linear (Tanpa Circular Dependency)

| Tahap | Gate ID | Status Aktual | Makna & Syarat Lulus |
| :--- | :--- | :--- | :--- |
| **Sebelum Phase 2** | **`BD-06`** | **`[Approved by User]`** | Master Plan Revision 1.2 Final Candidate v2 dibekukan sebagai baseline; Phase 2 diotorisasi bertahap. |
| **Preflight Awal Phase 2** | **`BD-01`** | **`[Approved with Conditions]`** | Preflight audit read-only Git existing selesai; **Repository Hygiene — Root `.gitignore` & untrack Gradle report** telah di-commit pada `6b77e58` dan di-push hingga `6961261` (`origin/main`). **Tindak lanjut terbuka (`G-03`, audit refresh `2026-12-20`):** scanner entropi (`gitleaks`/`trufflehog`) belum terpasang, `45` file binary/lockfile belum dipindai isinya, GitHub Secret Scanning / Push Protection belum terverifikasi, dan `aivis-web/.github/workflows/tests.yml` aman namun berada di luar root `.github/`. |
| **Selama Phase 2 — Wave 1** | **`BD-02`** | **Forward Baseline: `Approved for Forward Baseline`**<br>**Sumber Historis: `Pending Source Input`**<br>**Implementasi: `Implementation Not Authorized`** | **Dua kondisi berlaku bersamaan:** (1) Controlled forward baseline telah diterima pengguna (`UDQ-01`, `UDQ-02`, `UDQ-03`, `UDQ-04A`, `UDQ-04B`, `UDQ-04C`; lihat [ADR-INDEX.md](../07-decisions/ADR-INDEX.md) §1.1 — tidak diminta ulang). (2) Katalog tertulis historis lengkap (`FR`, `SR/NFR`, `BR-001..110`, `UC-01..04`, `UC-42`; `6/45` JPG `SOURCE_IMAGE_UNREADABLE`) tetap **`Pending Source Input`** tanpa mengarang ID historis atau merekonstruksi 6 diagram tak terbaca. Jalur AI historis `UC-23`, `UC-24`, `UC-27` (`CR-001`) ditetapkan `Not Applicable` / Dilarang. Penerimaan baseline **≠** persetujuan seluruh requirement historis dan **≠** izin implementasi kode. |
| **Selama Phase 2 — Wave 4** | **`BD-05`** | **`[Pending Decision]`** | Checkpoint operasional Agent Engineering Setup (Wave 4) sesuai **[ADR-001](../07-decisions/ADR-001-kilo-gateway-free-router-policy.md)** (`Accepted — User Approved`: `kilo/openrouter/free` + opsi OpenRouter BYOK USD 0 terverifikasi; larangan `kilo-auto/*` & paid fallback; NVIDIA NIM opsional bukan fallback otomatis; bukan `BYOK-only`). Audit statis `BD-05`/`BD-05B` (`2026-12-20`) memverifikasi `kilocode.kilo-code@7.10.0` aktif (`Autocomplete` dihapus `7.8.43` PR `#16698`), dan `BD-05C` mengisolasi sementara 3 MCP lokal (`"enabled": false`). **Inspeksi live UI tetap `NOT VERIFIED`**, verifikasi runtime USD 0 & uji live MCP Antigravity belum selesai. |
| **Sebelum Phase 3 / VS1** | **`BD-03`** | **Formal Architecture Decisions Disetujui: `ADR-003`–`ADR-010` (`ADR-009` MySQL `8.4` LTS menggantikan `ADR-002`; `ADR-010` *partially supersedes* `ADR-007` coursework scope; `ES-OPEN-01`–`15` tetap `OPEN`) + unified `audit_logs` (`GAP-01`–`GAP-07`) + `D3` rules (`UDQ-04A`/`04B`/`04C`) + `Stage A3 Group A–F`**<br>**Masih Terbuka: formalisasi `TD-04`/`TD-07`–`TD-09` (`Recommended / Pending Decision`), detail lanjutan `OQ-09`/`OQ-11`/env & CI MySQL `8.4`/`clients.id` type/collation/JSON Schema per keluarga event/retry cycle-reset/UI rekonsiliasi/`DD-06` (`GAP-08`)/`DD-07`, & `GAP-09`**<br>**Implementasi: `Implementation Not Authorized`** | **`BD-03` tetap `PARTIAL` / belum ditutup menyeluruh.** Seluruh keputusan desain (`ADR-003`–`ADR-010`) tidak memberi izin implementasi. Mobile `evidence_annotations` ditunda pasca-VS1 (`ADR-007`). |
| **Sebelum Phase 3 / VS1** | **`BD-04`** | **`Recommended / Pending Decision`** / **`Implementation Not Authorized`** | Penetapan kebijakan kewajiban 2FA per role (role wajib, role opsional, kondisi enforcement & middleware) — terpisah dari konfigurasi Fortify `TD-03` (`Approved / Verified`). |

---

## 2. Peta Jalan Fase Implementasi (Phase 1 s.d. Phase 7)

| Fase | Milestone | Deliverable Utama | Pemilik Utama | Gate Verifikasi & Review |
| :--- | :--- | :--- | :--- | :--- |
| **Phase 1** | **Master Plan Revision 1.2** *(Selesai)* | Master Plan Revision 1.2 Final Candidate v2 disetujui pengguna (`BD-06`). | Antigravity | Selesai (`BD-06 APPROVED`). |
| **Phase 2** | **Dokumentasi & Agent Engineering Setup** *(Berjalan Bertahap)* | **(1) Preflight (`BD-01`) & Repository Hygiene:** Audit read-only + root `.gitignore` & untrack Gradle report (`6b77e58`, di-push hingga `6961261`; `G-03` masih terbuka). **(2) Wave 0–3 & Wave 4A (`6961261`):** Seluruh dokumentasi kontrol, overview, product, architecture, engineering, quality, delivery, dan `docs/05-agent-operations/*` sudah ada; `BD-02` menggunakan **forward baseline terkontrol** (baseline ≠ izin implementasi). **(3) Kebijakan QA Aktif (`2026-12-20`):** Root [AGENTS.md](../../AGENTS.md) dan [TEST-AUTOMATION-AND-REGRESSION-POLICY.md](../04-quality/TEST-AUTOMATION-AND-REGRESSION-POLICY.md) (batas tunggal Google Sheets `14RAbLDYTew7GsxF7M1aJ2MTvcNzQE2k-SUIPYEDToco`) sudah dibuat. **(4) Sisa Wave 4B / `BD-05`:** Konfigurasi root `.agents/`, `.kilo/`, `.codex/config.toml` serta inspeksi live UI Kilo `7.10.0` masih menunggu. | Antigravity *(review mobile: Kilo Code)* | `BD-01` (`G-03` terbuka); Wave 0–3 & 4A ter-commit; `BD-05` live UI `NOT VERIFIED`. |
| **Phase 3** | **Fondasi & Vertical Slice 1 (`[Proposed]` — `Implementation Not Authorized`)** | **Gate Masuk Wajib:** penyelesaian item tersisa **`BD-03`** (kesiapan lokal/CI `TD-01` `ADR-009` [MySQL `8.4` LTS, menggantikan `ADR-002`], detail teknis & sumber terbuka `OQ-09` `ADR-003` [`DP-01`–`DP-09` diratifikasi `2026-12-22`] / `OQ-11` `ADR-004` / `OQ-12` `ADR-005`–`ADR-006`, serta formalisasi teknis tersisa `TD-04` [parsial] & `TD-07`–`TD-09` [`Recommended / Pending Decision`]; `TD-02`/`TD-05`/`TD-06`/`TD-10`–`TD-12` sudah `Approved` via `ADR-006`–`ADR-008` & `ADR-010` (`TD-10` coursework scope; `ADR-007` *partially superseded*; `ES-OPEN-01`–`15` tetap `OPEN`), seluruhnya tetap `Implementation Not Authorized`), **`BD-04`** (2FA per role), **`BD-05`** (sebelum Kilo aktif di `aivis_mobile/`), serta **izin implementasi eksplisit pengguna**. **Database foundation & migration MySQL 8.4 LTS InnoDB (`ADR-009`, menggantikan `ADR-002`)** (setelah blocker lokal XAMPP MariaDB vs Laragon MySQL `8.4.3` & CI diselesaikan; DB lokal SQLite tidak diubah sebelum izin); RBAC Policies; enforcement 2FA per role (`BD-04`); controlled invitation (`TD-05`); deaktivasi akun & FK `RESTRICT`/`NO ACTION` (`ADR-004`); Sanctum PAT (`TD-02`); pertahanan berlapis Audit Trail `BR-114`; serta 12 langkah Vertical Slice 1 menggunakan fixture sah (UI komersial penuh tetap di Phase 6). | Antigravity (`aivis-web/`) + Kilo Code (`aivis_mobile/`) | Rutin: `composer ci:check` + `flutter analyze` & `flutter test`. **Trigger Kritis Codex:** Auth/RBAC, Migrations, Sync/Evidence/Audit Trail. |
| **Phase 4** | **Finding, Visual Intelligence & Technical Review (`BP-05`)** | Finding management, manual Annotation terpisah pada Evidence klien, integrasi `laravel/ai` v1.6.0 hanya pada **Isolated AI Evaluation Domain** (dataset sintetis, publik sesuai terms, atau dataset terisolasi yang disetujui eksplisit tanpa relasi ke `evidence_id` klien) dengan `Privacy Gate` fail-closed (setelah `DD-01`..`DD-03` diputuskan — `ADR-001` tidak menyetujui runtime provider Visual Intelligence; **Original Evidence klien dan seluruh turunannya** (`thumbnail`, `preview`, `compression`, `redaction`, `crop`, `transformed image`, salinan traceable) **dilarang dikirim ke provider AI mana pun — gratis maupun berbayar — untuk eksperimen, debugging, evaluasi, maupun inferensi produksi, tanpa pengecualian**), Technical Reviewer confirmation & formal severity (`INV-06`), authorized revision (`BR-112`). | Antigravity *(+ Kilo Code bila relevan)* | Rutin: automated tests. **Trigger Kritis Codex:** AI Governance Firewall & integritas revisi `BR-112`. |
| **Phase 5** | **Inspection Report, Revisi & Client Portal (`BP-06`)** | 1 main final report per Project (`INV-07`), Report Version baru tiap revisi (`INV-08`), PDF generation (pasca `DD-04`), pengiriman aman pada Client Portal terisolasi. | Antigravity | Rutin: automated tests. **Trigger Kritis Codex:** Isolasi tenant Client Portal & immutability versi report. |
| **Phase 6** | **Commercial Penuh, Billing & Reinspection (`BP-01`, `BP-02`, `BP-07`)** | UI penuh Inspection Request (`INV-01`) & Quotation (`INV-02`), Invoice deposit/milestone/final (`INV-09`) & Payment Verification, entitas `Reinspection Request` → Work Order & Inspection Session baru (`INV-05`) menjaga Original Finding utuh (`INV-06`). | Antigravity *(+ Kilo Code untuk WO Reinspection)* | Rutin: automated tests. **Trigger Kritis Codex:** Integritas alur finansial & lineage `Reinspection Request`. |
| **Phase 7** | **Dashboard, Notification, Audit Hardening & Release** | Dashboard operasional & Client, Notification informasional (`BR-113`, pilihan channel teknis menunggu `DD-05` `[Pending Decision]`), Audit Trail viewer & kebijakan retensi (`BR-114`, `DD-06`), konsolidasi CI root `.github/workflows/`, penyelarasan PHP CI, evaluasi cleanup residual (`.github/modernize/`, `chisel.php`), signing Android/iOS & final `applicationId` (`DD-07`). | Antigravity + Kilo Code | Rutin: full CI/E2E. **Trigger Kritis Codex:** Final Security, Privacy & Release Audit. |

---

## 3. Rencana Vertical Slice 1 (`[Proposed]` — 12 Langkah Demonstrasi)

Vertical Slice 1 adalah **strategi implementasi yang diusulkan (`[Proposed]`)**, bukan requirement bisnis resmi. **UI penuh Inspection Request & Quotation tetap dijadwalkan pada Phase 6**; Phase 3 menyediakan prasyarat komersial sah lewat test fixture / seed data (`Quotation = Accepted AND Commercial Readiness = Verified`) tanpa bypass flag, disertai uji penolakan negatif. Mekanisme penyimpanan & sync pada langkah 5–11 (`Drift/SQLite`, `flutter_secure_storage`, `GetStorage`, `Idempotency-Key`, `/finalize`, `evidence_upload_states`, `sync_receipts` — `TD-07`..`TD-11`) sudah **`Approved for Forward Baseline`**, sementara **Formal Technical Decision** tetap **`Recommended / Pending Decision`** dan **`Implementation Not Authorized`** sampai gate `BD-03` dan otorisasi implementasi diselesaikan.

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

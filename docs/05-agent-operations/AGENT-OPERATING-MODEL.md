# Agent Operating Model — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Model operasi multi-agent, pembagian peran, tanggung jawab, batasan direktori, matriks RACI, aturan kerja paralel Web ↔ Mobile, serta pemisahan tegas Kilo Code vs. AWS Kiro untuk seluruh fase pengembangan AIVIS Sentinel.
> **Status Konfigurasi Root:** Dokumen ini bersifat tata kelola rancangan (`Wave 4A`). Root [AGENTS.md](../../AGENTS.md) dan kebijakan pengujian [TEST-AUTOMATION-AND-REGRESSION-POLICY.md](../04-quality/TEST-AUTOMATION-AND-REGRESSION-POLICY.md) (termasuk batas tunggal Google Sheets `14RAbLDYTew7GsxF7M1aJ2MTvcNzQE2k-SUIPYEDToco`) **sudah tersedia (`2026-12-20`)**. Pembuatan konfigurasi root lainnya (`.agents/`, `.kilo/`, `kilo.jsonc`, `.codex/config.toml`) serta pengujian live UI tetap merupakan lingkup **Wave 4B** dan checkpoint **`BD-05`** (`[Pending Decision]`).
> **Pemisahan Cakupan Kebijakan:** Model/provider agent pengembang (Antigravity, Kilo Code sesuai [ADR-001](../07-decisions/ADR-001-kilo-gateway-free-router-policy.md)) **terpisah tegas** dari modul **Visual Intelligence aplikasi** (`laravel/ai`, `DD-01`–`DD-03` `[Pending Decision]`).

---

## 1. Profil Agent, Tanggung Jawab & Batasan Direktori

| Agent | Lingkungan Aktual | Batas Direktori Kepemilikan | Peran & Tanggung Jawab Utama | Batasan & Disiplin Wajib |
| :--- | :--- | :--- | :--- | :--- |
| **Antigravity** | IDE / Agent Utama (Workspace Root) | `aivis-web/`, `docs/`, tata kelola root *(root config hanya pada Wave 4B pasca otorisasi)* | - Master Planning & koordinasi integrasi lintas stack.<br>- Pemeliharaan SSOT dokumentasi (`docs/`).<br>- Implementasi Laravel 13 Backend, API `/api/v1/*`, Queue/Jobs, Visual Intelligence (`laravel/ai` v1.6.0), serta Staff & Client Portal (React 19, Inertia v3, Tailwind v4, shadcn/ui).<br>- Review rutin API contract & eskalasi trigger kritis ke Codex. | - **Dilarang** mengedit `aivis_mobile/` bersamaan dengan Kilo Code.<br>- **Dilarang** menginisiasi atau memutasikan Git (`commit`/`push`) tanpa izin eksplisit pengguna.<br>- **Dilarang** mengubah output instalasi Laravel Boost di `aivis-web/` tanpa persetujuan.<br>- Wajib merujuk **5 kategori trigger kritis** ke Codex. |
| **Kilo Code** | **VS Code Extension** (`kilocode.kilo-code@7.10.0` aktif `[Verified]` `2026-12-20`; folder residu `7.9.0` masih ada; observasi audit awal `2026-12-17`: `7.9.0`; jalur resmi [ADR-001](../07-decisions/ADR-001-kilo-gateway-free-router-policy.md) — `BD-05C` isolasi 3 MCP lokal `"enabled": false`, live UI `NOT VERIFIED`, `BD-05` `[Pending Decision]`) | `aivis_mobile/` | - Arsitektur & implementasi AIVIS Field Mobile (Flutter `3.50.2`, Dart `^3.13.4`).<br>- Implementasi offline-first storage (`TD-07`..`TD-09` pasca `BD-03`), validasi `BR-111` lokal, immutable local Evidence vault + SHA-256, outbox idempoten, rekonsiliasi timeout, dan handling `409 Conflict`.<br>- Review keselarasan [API-CONTRACT.md](../02-architecture/API-CONTRACT.md) dari sisi klien mobile.<br>- Pengujian mobile (`flutter analyze` & `flutter test`). | - **Bukan AWS Kiro.**<br>- Tunduk pada [ADR-001](../07-decisions/ADR-001-kilo-gateway-free-router-policy.md) (menggantikan kebijakan BYOK-only Master Plan Rev 1.2): **`kilo/openrouter/free`** hanya untuk tugas umum dengan informasi publik/sintetis; source code privat AIVIS hanya lewat provider/model yang terbukti memiliki kebijakan training/retensi yang dapat diterima; **tidak disetujui** `kilo-auto/free`, `kilo-auto/small` (terlepas dari resolusi harga underlying-nya), Kilo Auto Efficient/Frontier, & paid fallback; OpenRouter BYOK hanya setelah harga/fallback/kapabilitas/data policy diverifikasi.<br>- **NVIDIA NIM** (`moonshotai/kimi-k3.1-pro` Free Endpoint trial) bersifat opsional, bukan fallback otomatis, dan dilarang menerima data pribadi/rahasia.<br>- Wajib audit 10 jalur inference (`A–J`), precedence 5 tingkat, privasi `mayTrainOnYourPrompts = true` (*free ≠ private*; larangan mutlak tanpa pengecualian untuk Original Evidence klien beserta seluruh turunannya & data rahasia industri), & **fail-closed** bila model/jalur inferensi efektif tidak terverifikasi.<br>- **Dilarang** mengubah file di `aivis-web/` atau `docs/` SSOT secara sepihak (perubahan kontrak diajukan lewat handoff ke Antigravity). |
| **Codex** | **VS Code Extension** (`chatgpt.*` / `~/.codex/config.toml`) | Audit read/review selektif lintas repo | - Auditor independen pada **5 kategori checkpoint kritis**: Security & Authorization, Database Migration & Data Integrity, Offline Sync & Evidence Integrity, AI Governance Firewall, serta Critical Debugging.<br>- Verifikasi kepatuhan terhadap `BR-111`..`BR-114`, `INV-01`..`INV-11`, dan isolasi tenant. | - **Cadangan audit kritis (keterbatasan kredit).**<br>- **Tidak diwajibkan** pada setiap task.<br>- **Dilarang** dipakai untuk CRUD standar, perubahan UI kecil, atau penyesuaian format Markdown.<br>- Tidak bertindak sebagai implementer fitur utama tanpa penugasan eksplisit. |
| **ChatGPT** | Antarmuka Konsultasi (Non-commit) | Non-workspace (tidak memiliki akses langsung commit ke repo) | - Product Architect & Solution Architect.<br>- Requirement Analyst (konsolidasi sumber tertulis pada `BD-02`).<br>- Prompt Engineer untuk penyusunan brief & prompt delegasi terstruktur.<br>- Independent Plan Reviewer, Quality Gate Reviewer, dan Cross-agent Decision Coordinator. | - **Tidak** melakukan pengeditan kode atau operasi Git secara langsung.<br>- Setiap keputusan arsitektur/bisnis yang dihasilkan bersama pengguna wajib dituangkan ke ADR ([ADR-INDEX.md](../07-decisions/ADR-INDEX.md)) atau dokumen SSOT terkait sebelum dieksekusi oleh agent implementer. |

---

## 2. Prinsip Single Implementation Owner & Anti-Konflik File `[Confirmed]`

1. **Satu Task = Satu Implementation Owner:** Setiap task implementasi hanya boleh memiliki **satu** agent pemilik eksekusi (Antigravity untuk `aivis-web/`/`docs/`, **atau** Kilo Code untuk `aivis_mobile/`).
2. **Larangan Edit Bersamaan:** Dilarang keras dua agent mengedit file yang sama secara bersamaan; dilarang keras tiga agent mengerjakan fitur yang sama secara paralel.
3. **Batas Direktori Kaku:**
   - Pekerjaan di `aivis-web/` dan `docs/` dimiliki oleh **Antigravity**.
   - Pekerjaan di `aivis_mobile/` dimiliki oleh **Kilo Code** *(dengan catatan selama `BD-05` belum lulus pada Wave 4B, Kilo Code tidak dijalankan untuk implementasi produksi `aivis_mobile/`)*.
   - Jika suatu fitur membutuhkan perubahan kontrak bersama (mis. payload API baru), perubahan `docs/02-architecture/API-CONTRACT.md` diselesaikan terlebih dahulu dan **dibekukan** sebelum masing-masing owner bekerja di direktorinya.

---

## 3. Matriks RACI Lintas Aktivitas `[Confirmed]` / `[Proposed]`

*Legenda:* **R** = Responsible (Pelaksana), **A** = Accountable (Persetujuan Akhir / Pengambil Keputusan), **C** = Consulted (Tinjauan / Input Teknis), **I** = Informed (Penerima Handoff / Informasi), **G** = Gate Auditor Selektif / Quality Gate.

| Aktivitas / Deliverable | Pengguna (Project Owner) | Antigravity | Kilo Code (`aivis_mobile/`) | Codex (Audit Selektif) | ChatGPT (Review & Prompt) |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Keputusan Gate (`BD-01`..`BD-06`, `TD-*`, `DD-*`)** | **A** | C | C | I | C |
| **Pemeliharaan Dokumentasi SSOT (`docs/`)** | A | **R** | C *(sisi mobile/API)* | I | **G** *(Independent Review)* |
| **Katalog Kebutuhan Tertulis (`BD-02`)** | **A** | **R** *(integrasi ke `docs/`)* | I | I | **C / R** *(konsolidasi sumber)* |
| **Setup & Audit Operasional Agent (`Wave 4B` / `BD-05`)** | **A** | **R** *(Workspace Antigravity + Audit)* | **C / Verifikasi UI Kilo** | I | **G** |
| **Desain & Freeze [API-CONTRACT.md](../02-architecture/API-CONTRACT.md)** | A | **R** | **C** *(review klien)* | I | **G** |
| **Backend Laravel 13, Auth/RBAC, Queue, AI Adapter (`aivis-web/`)** | A | **R** | I | **G** *(bila kena 5 trigger kritis)* | C |
| **Staff Portal & Client Portal (`aivis-web/resources/js/`)** | A | **R** | I | **G** *(hanya isu AuthZ/Tenant)* | C |
| **AIVIS Field Mobile (`aivis_mobile/`)** | A | I | **R** | **G** *(sync/vault/timeout/409)* | C |
| **Gate Rutin CI (`composer ci:check`, `flutter test`)** | A | **R** *(web/backend)* | **R** *(mobile)* | I | I |
| **Audit 5 Trigger Kritis (Security, DB, Sync/Evidence, AI, Debug)** | A | C *(perbaiki temuan Web)* | C *(perbaiki temuan Mobile)* | **R / G** | C |
| **Operasi Git (`git add`, `commit`, `push`, branch/PR merge)** | **A** *(wajib izin)* | **R** *(hanya jika diinstruksikan)* | **Tidak** *(tanpa izin)* | **Tidak** | **Tidak** |

---

## 4. Aturan Kerja Paralel Web ↔ Mobile `[Confirmed]` / `[Proposed]`

Pekerjaan paralel antara **Antigravity** (`aivis-web/`) dan **Kilo Code** (`aivis_mobile/`) pada Phase 3+ hanya sah apabila seluruh prasyarat berikut terpenuhi:

1. **Prasyarat Gate (Berlaku Sesuai Fase & Ruang Lingkup Task):**
   - `BD-05` disetujui sebagai checkpoint operasional Agent Engineering Setup (Wave 4) sebelum **Kilo Code** dijalankan untuk implementasi mobile produksi (`aivis_mobile/`).
   - `BD-03` (persetujuan `TD-*`, skema DB, dan dependensi) serta `BD-04` (kebijakan kewajiban 2FA per role) menjadi gate masuk sebelum implementasi kode produksi **Phase 3 / Vertical Slice 1** dimulai.
   - Gate `BD-02` (`[Pending Source Input]`) dan keputusan `TD-*`/`DD-*` lainnya **hanya** memblokir task yang bergantung langsung padanya, bukan aktivitas non-terkait atau review kontrak sebelum fase eksekusi.
2. **Kontrak Beku Terlebih Dahulu (`VS1-1`):** [API-CONTRACT.md](../02-architecture/API-CONTRACT.md) beserta contoh JSON request/response (`200`, `401`, `403`, `409`, `422`) telah dibekukan dan di-review oleh Antigravity dan Kilo Code.
3. **Isolasi Branch / Worktree:** Pekerjaan paralel dijalankan di branch atau worktree terpisah sesuai persetujuan tata kelola Git `BD-01` (`[Approved with Conditions]`), dengan seluruh riwayat baseline `5fb22aa` (initial commit) → `827c9cc` (CSS foundation) → `6b77e58` (root `.gitignore` & untrack Gradle report) → `b6ed9b6` (dokumentasi Wave 0–3) → `6961261` (dokumentasi Wave 4A, `docs: add Phase 2 Wave 4 agent operations`; `origin/main` sudah diperbarui hingga `6961261`, bukti `b6ed9b6..6961261 main -> main`) wajib tetap utuh.
4. **Batas Direktori Ketat:** Antigravity hanya mengubah file di `aivis-web/` (dan `docs/` bila diperlukan via sinkronisasi kontrak); Kilo Code hanya mengubah file di `aivis_mobile/`.
5. **Larangan Bypass & Mock Permanen:** Pengujian kontrak dapat memakai fixture/mock sementara sesuai `API-CONTRACT.md`, namun integrasi akhir wajib diuji end-to-end dengan validasi backend sesungguhnya (`BR-111`, `BR-112`, `INV-01`..`INV-04`).

---

## 5. Pemisahan Tegas: Kilo Code ≠ AWS Kiro `[Confirmed]` / `[Verified]`

| Aspek | **AWS Kiro** | **Kilo Code VS Code Extension** |
| :--- | :--- | :--- |
| **Asal di Repository** | Dihasilkan otomatis oleh installer Laravel Boost pada `aivis-web/` (`boost.json` mencantumkan `"kiro"`) `[Verified]`. | Ekstensi VS Code independen yang dikonfigurasi khusus untuk pengembangan `aivis_mobile/` (`[Proposed]` — belum diaktifkan). |
| **Lokasi File di Repo** | `aivis-web/.kiro/settings/mcp.json` dan `aivis-web/.kiro/skills/*` `[Verified]`. | Root `./kilo.jsonc` atau `./.kilo/kilo.jsonc`, serta `.kilo/rules/`, `.kilo/agents/`, `.kilo/skills/`, `.kilo/commands/` *(Wave 4B)*. |
| **Lokasi Global Windows** | Konfigurasi internal AWS Kiro *(tidak digunakan proyek ini)*. | `C:\Users\<Username>\.config\kilo\kilo.jsonc` (`~/.config/kilo/kilo.jsonc`) `[Verified]`. |
| **Aturan Penanganan** | **Biarkan utuh** di `aivis-web/.kiro/`; jangan dihapus dan **jangan** dianggap konfigurasi Kilo Code. | Wajib diaudit pada `BD-05` sesuai [ADR-001](../07-decisions/ADR-001-kilo-gateway-free-router-policy.md) (`kilo/openrouter/free` atau opsi OpenRouter BYOK USD 0; menolak `kilo-auto/*` & paid fallback; NVIDIA NIM `moonshotai/kimi-k3.1-pro` trial endpoint tetap opsional bukan fallback otomatis; privasi `mayTrainOnYourPrompts = true`), terpisah mutlak dari `aivis-web/.kiro/`. |

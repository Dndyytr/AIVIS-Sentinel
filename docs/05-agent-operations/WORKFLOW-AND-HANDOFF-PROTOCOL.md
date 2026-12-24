# Workflow & Handoff Protocol — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Siklus eksekusi tugas dari task brief hingga acceptance, mekanisme penunjukan single owner, protokol handoff antar-agent, freeze kontrak API sebelum kerja paralel, aturan branch/worktree (`BD-01`), pemanggilan selektif Codex pada 5 trigger kritis, serta larangan operasi Git sepihak.

---

## 1. Siklus Kerja End-to-End (Task Brief → Acceptance) `[Proposed]`

```mermaid
flowchart TD
    W1["1. Task Brief (Pengguna + ChatGPT / Antigravity)"] --> W2["2. Tetapkan 1 Owner (Antigravity ATAU Kilo Code)"]
    W2 --> W3{"3. Mengubah API Contract?"}
    W3 -->|"Ya"| W4["Freeze API-CONTRACT.md + Review Lintas Agent"]
    W3 -->|"Tidak"| W5["4. Branch / Worktree Terpisah (Sesuai Otorisasi Git BD-01)"]
    W4 --> W5
    W5 --> W6["5. Implementasi Dalam Batas Kepemilikan"]
    W6 --> W7["6. Verifikasi Rutin (composer ci:check / flutter analyze & test)"]
    W7 --> W8{"7. Memenuhi Trigger Kritis Codex?"}
    W8 -->|"Ya (5 Kategori Trigger Kritis)"| W9["8. Codex VS Code Extension: Audit Independen Selektif"]
    W8 -->|"Tidak (CRUD Rutin, UI Kecil, Format Docs)"| W10["9. Handoff Report & Menunggu Persetujuan Pengguna"]
    W9 -->|"Ada Temuan"| W6
    W9 -->|"Lolos"| W10
```

### Penjelasan Tahapan Siklus
1. **Task Brief & Gate Applicability Check:** Pengguna (didampingi ChatGPT atau Antigravity bila diperlukan) menerbitkan task brief yang merujuk dokumen SSOT `docs/`, target fase/slice, serta memeriksa **hanya gate yang relevan dengan fase, aktivitas, dan risiko task** sesuai pembagian berikut:
   - **`BD-06` (`[Approved by User]`):** Gate persetujuan baseline Master Plan sebelum Phase 2 dimulai.
   - **`BD-01` (`[Approved with Conditions]`):** Preflight keamanan repository existing dan tata kelola penggunaan Git (termasuk branch/worktree workflow) oleh agent.
   - **`BD-02` (`[Pending Source Input]` / `[Pending Decision]`):** Gate penguncian katalog requirement, ID resmi (`FR`/`SR`/`NFR`/`UC`/`BR-001..110`), status verbatim di Wave 1, serta keputusan terpisah untuk salinan UML. **Kekosongan `BD-02` tidak menghentikan pekerjaan Phase 2+ yang tidak bergantung pada katalog requirement tersebut.**
   - **`BD-05` (`[Pending Decision]`):** Checkpoint operasional Agent Engineering Setup di Wave 4 (audit MCP Antigravity, audit 10 jalur inference `A–J` & kepatuhan [ADR-001](../07-decisions/ADR-001-kilo-gateway-free-router-policy.md), fail-closed) serta syarat operasional sebelum Kilo Code diaktifkan untuk implementasi mobile produksi.
   - **`BD-03` & `BD-04` (`[Pending Decision]`):** Gate masuk sebelum implementasi **Phase 3 / Vertical Slice 1** dimulai (`BD-03` untuk teknis/skema/dependensi; `BD-04` untuk kebijakan kewajiban 2FA per role).
   - **Keputusan `TD-*` dan `DD-*`:** Hanya memblokir task yang memang bergantung pada keputusan teknis atau desain terkait.
2. **Task Assignment & Single Ownership:** Sebelum pekerjaan dimulai, tepat **satu** agent ditunjuk sebagai implementation owner (`Antigravity` untuk `aivis-web/` / `docs/`, **atau** `Kilo Code` untuk `aivis_mobile/`).
3. **Evaluasi & Freeze Kontrak API:** Bila task menyentuh endpoint, payload, header (`Idempotency-Key`), field manifest (`sha256_checksum`), atau semantik sync/multipart upload & Authenticated Backend Streaming (`ADR-010`), perubahan wajib diselesaikan dan dibekukan di [API-CONTRACT.md](../02-architecture/API-CONTRACT.md) sebelum kerja paralel dimulai.
4. **Isolasi Branch / Worktree:** Pekerjaan implementasi lintas fase dijalankan pada branch atau worktree terpisah sesuai ketentuan `BD-01` (lihat Bagian 5).
5. **Implementasi Terbatas:** Owner bekerja ketat di dalam direktori miliknya, mematuhi [SECURITY-AND-PRIVACY.md](../04-quality/SECURITY-AND-PRIVACY.md) dan invariant `BR-111`..`BR-114` / `INV-01`..`INV-11`.
6. **Gate Verifikasi Rutin:** Owner menjalankan seluruh pemeriksaan statis dan automated tests sesuai [DEFINITION-OF-DONE.md](../04-quality/DEFINITION-OF-DONE.md) (`composer ci:check` untuk `aivis-web/`, `flutter analyze` & `flutter test` untuk `aivis_mobile/`).
7. **Evaluasi Trigger Kritis Codex:** Jika memenuhi 1 dari 5 kategori trigger kritis (Bagian 6), kirim paket audit ke Codex VS Code Extension. Tugas rutin **tidak** dikirim ke Codex.
8. **Handoff & User Acceptance:** Owner menyerahkan Handoff Report standar. Penggabungan (*merge*), `commit`, dan `push` tetap menunggu persetujuan eksplisit pengguna.

---

## 2. Protokol Handoff Antar-Agent `[Confirmed]` / `[Proposed]`

### 2.1 Jalur Handoff Resmi
1. **Antigravity → Kilo Code *(API Freeze / Integrasi Mobile)*:** Terjadi saat kontrak `/api/v1/*` dibekukan atau diperbarui di `docs/02-architecture/API-CONTRACT.md`. Kilo Code melakukan review keterbacaan & kecocokan kontrak dari sisi offline client sebelum implementasi di `aivis_mobile/`.
2. **Kilo Code → Antigravity *(Usulan Perubahan Kontrak / Temuan Backend)*:** Jika selama implementasi `aivis_mobile/` ditemukan kebutuhan revisi kontrak API, Kilo Code **tidak** mengubah `docs/02-architecture/API-CONTRACT.md` maupun `aivis-web/` secara langsung, melainkan mengirimkan handoff berisi payload usulan kepada Antigravity (dengan persetujuan pengguna).
3. **Antigravity / Kilo Code → Codex *(Audit Trigger Kritis)*:** Owner menyiapkan diff/ruang lingkup spesifik, daftar invariant terkait (`BR-111`..`BR-114`, `INV-01`..`INV-11`), dan bukti automated tests sebelum meminta audit Codex.
4. **Agent → ChatGPT / Pengguna *(Quality Gate / Keputusan Gate)*:** Review arsitektur menyeluruh, resolusi konflik desain, dan persetujuan gate (`BD-02`..`BD-05`, `TD-*`, `DD-*`).

---

## 3. Format Handoff Baku (Wajib Lengkap) `[Confirmed]`

Setiap handoff antar-agent atau laporan penyelesaian task wajib memuat **delapan komponen** berikut secara lengkap:

```markdown
## Handoff Report — <Task ID / Judul Singkat>

1. **Tujuan & Task ID:** <ID task / slice / fase dan ringkasan tujuan yang disepakati>
2. **Konteks & Acuan SSOT:** <Dokumen SSOT / ADR / Business Rules yang menjadi dasar>
3. **Ownership & Penerima Handoff:**
   - **Pengirim (Single Owner):** <Antigravity | Kilo Code>
   - **Penerima:** <Kilo Code | Antigravity | Codex | ChatGPT & Pengguna>
   - **Branch / Worktree & Commit Baseline:** <nama branch/worktree & hash commit dasar>
4. **File Terdampak & Batas Perubahan:**
   - **Daftar file diubah/dibuat:** <path relatif lengkap>
   - **Konfirmasi batas direktori:** <konfirmasi tidak mengubah file di luar owner boundary>
   - **Dampak API / Skema:** <Ada/Tidak; tautan ke API-CONTRACT.md / DATABASE-DESIGN.md>
5. **Ringkasan Hasil Implementasi:** <perilaku yang diterapkan, tanpa mengarang simbol/ID>
6. **Bukti Pengujian & Static Gates:** <output aktual composer ci:check / flutter analyze & flutter test; atau alasan bila belum dijalankan>
7. **Risiko Terbuka & Status Operasional:**
   - <risiko teknis, ketergantungan gate Pending Decision, atau catatan rate limit HTTP 429 / audit model efektif & privasi ADR-001 (`kilo/openrouter/free` atau opsi OpenRouter BYOK USD 0, `mayTrainOnYourPrompts`) jika relevan>
8. **Langkah Berikutnya yang Menunggu Persetujuan:** <audit Codex / review kontrak / izin commit pengguna>
```

---

## 4. Ketentuan API Contract Freeze Sebelum Kerja Paralel `[Confirmed]`

Sebelum **Antigravity** (`aivis-web/`) dan **Kilo Code** (`aivis_mobile/`) mengerjakan endpoint sinkronisasi atau Work Order secara paralel:
1. Seluruh path endpoint, metode HTTP, header (`Accept`, `Authorization`, `Idempotency-Key`), field integritas manifest (`sha256_checksum` pada `POST /api/v1/sync/sessions` — upload biner memakai direct multipart domain-specific & Authenticated Backend Streaming, `ADR-010`; route `OPEN` `ES-OPEN-05`), kode status error (`400`, `401`, `403`, `404`, `409`, `413`, `422`, `429`, `5xx`), serta pemetaan field respons (`business_status`, `server_sync_status`, `server_ack_at`, `missing_evidence_uuids`) wajib tertulis lengkap di [API-CONTRACT.md](../02-architecture/API-CONTRACT.md).
2. Contoh payload JSON ilustratif tidak boleh memakai hash palsu file kosong atau menyamarkan contoh enum `[Proposed Example — Not Official Enum]` sebagai enum final.
3. Kedua pihak (Antigravity sebagai penyusun backend & Kilo Code sebagai konsumer mobile) menyetujui freeze kontrak secara eksplisit sebelum cabang paralel dibuka.
4. Perubahan pasca-freeze memicu pembaruan [API-CONTRACT.md](../02-architecture/API-CONTRACT.md) dan re-handoff wajib ke agent pasangan.

---

## 5. Ketentuan Branch / Worktree & Perlindungan Baseline (`BD-01`) `[Confirmed]`

Mengacu pada status repository Git terkini pada branch `main` (HEAD **`6961261`**; `origin/main` sudah diperbarui hingga **`6961261`**; commit message: `docs: add Phase 2 Wave 4 agent operations`; bukti push: `b6ed9b6..6961261 main -> main`) dan hasil audit `BD-01` (`[Approved with Conditions]`):
1. **Aset & Riwayat Commit Baseline Wajib Utuh:**
   - `5fb22aa`: initial commit (*first commit*).
   - `827c9cc`: CSS foundation (`aivis-web/resources/css/app.css`, SHA-256 `074551EF1E3C035F358E6DEC2A6B50FA6DE79A591CC09694149E2ACEAAC7A594`).
   - `6b77e58`: root `.gitignore` dan untrack Gradle build report (`chore: add root gitignore and untrack Gradle build report` — sudah di-commit dan di-push).
   - `b6ed9b6`: dokumentasi Phase 2 Wave 0–3 (`docs: add Phase 2 Wave 0-3 project documentation` — tercatat dalam sejarah commit).
   - `6961261`: dokumentasi Phase 2 Wave 4A (`docs: add Phase 2 Wave 4 agent operations` — HEAD terbaru & tersinkron di `origin/main`).
   - Seluruh commit di atas **wajib dipertahankan utuh** tanpa `amend`, `rebase`, `reset`, atau history rewrite; direktori/file `.github/modernize/`, `aivis-web/chisel.php`, `aivis-web/chisel-paths.php`, instalasi Laravel Boost di `aivis-web/`, dan 30 file gambar UML di lokasi arsip asal tidak boleh dihapus/diubah tanpa keputusan tersendiri.
2. **Aturan Branch & Worktree Kerja Paralel:**
   - Penerapan workflow branch/worktree kolaboratif tunduk pada otorisasi `BD-01`; implementasi Phase 3+ tidak dilakukan bertumpuk tanpa kendali langsung di `main`, dan pekerjaan paralel `aivis-web/` serta `aivis_mobile/` menggunakan branch fitur atau worktree Git terpisah setelah gate fase terkait (`BD-03`, `BD-04`, `BD-05`) terpenuhi.
   - Setiap branch/worktree tetap tunduk pada root [.gitignore](../../.gitignore) dan dilarang keras melacak `.env`, database lokal `*.sqlite*`, build output, maupun kunci rilis (`key.properties`, `*.jks`, `*.keystore`).

---

## 6. Lima Kategori Trigger Audit Kritis Codex `[Confirmed]`

Selaras dengan [DEFINITION-OF-DONE.md](../04-quality/DEFINITION-OF-DONE.md) dan `Master Plan O.2`, Codex VS Code Extension dipanggil **hanya** apabila perubahan menyentuh minimal satu dari lima kategori berikut:

| # | Kategori Trigger Kritis | Contoh Perubahan Pemicu | Fokus Audit Wajib Codex |
| :---: | :--- | :--- | :--- |
| **1** | **Security & Authorization** | Perubahan Fortify, penerapan kebijakan 2FA per role (`BD-04`), Sanctum PAT, RBAC Policy (`Role` Enum), isolasi tenant Client Portal (`client_id`), atau penonaktifan `DELETE /settings/profile` & deaktivasi akun. | Tidak ada kebocoran akses lintas tenant (`client_id`), bypass auth/2FA, public registration terbuka kembali, atau penyimpanan token di tempat tidak aman. |
| **2** | **Database Migration & Data Integrity** | Migration skema inti (`TD-01`/`BD-03`), constraint `Quotation = Accepted AND Commercial Readiness = Verified` (`INV-02`), struktur `reinspection_requests` (`INV-05`/`INV-06`), tabel revisi `result_revisions` (`BR-112`), atau pertahanan berlapis `audit_logs` (`BR-114`). | Integritas FK (`ON DELETE RESTRICT`), ketiadaan bypass validasi komersial, proteksi DB runtime privilege pada `audit_logs`, dan ketiadaan SSOT ganda. |
| **3** | **Offline Sync & Evidence Integrity** | Pemisahan `Inspection Session Status` vs `Synchronization Status`, Local vs Server State Authority, partial sync, idempotency replay (`Idempotency-Key`), `/finalize`, `409 Conflict`, atau verifikasi SHA-256 & immutability Original Evidence. | Timeout tidak menurunkan `Submitted -> In Progress` dan tidak mengasumsikan status Server; retry bebas duplikasi; tidak ada dua sumber acknowledgment (`sync_receipts` tunggal). |
| **4** | **AI Governance Firewall** | Perubahan rancangan adapter AI (`VisualScreeningService` / `laravel/ai` v1.6.0) yang menyentuh batas advisory vs konfirmasi `Finding` / `formal_severity` atau kebijakan privasi data model AI. | Nol jalur tulis dari AI ke tabel konfirmasi `Finding` atau kolom severity resmi; larangan keras tanpa pengecualian mengirim `.env`/API Key/token/secrets/PII/dump DB/Original Evidence klien/data rahasia industri ke provider AI mana pun (`ADR-001` & `SECURITY-AND-PRIVACY.md`). |
| **5** | **Critical Debugging** | Root-cause analysis bug *race condition*, deadlock outbox, atau kerusakan integritas data lintas stack yang tidak terselesaikan lewat alur debugging & test standar. | Pembuktian akar masalah beserta regresi test yang menutup celah secara permanen. |

---

## 7. Prosedur Review & Penyelesaian Temuan `[Confirmed]`

1. **Verifikasi Awal:** Sebelum dikirim ke Codex atau ChatGPT Review Gate, owner wajib memastikan seluruh automated test gate rutin lulus (`composer ci:check` / `flutter analyze` & `flutter test`).
2. **Klasifikasi Temuan:**
   - **Blocker / Critical (`Security`, `Data Integrity`, `Domain Invariant`):** Wajib diperbaiki oleh implementation owner dalam batas direktorinya, ditambahkan automated test regresi, lalu di-recheck sebelum PR dapat diterima.
   - **Architectural / Decision Gap:** Jika temuan membuka celah desain atau butuh perubahan keputusan (`TD-*`, `BD-*`, `DD-*`), eksekusi kode berhenti pada titik tersebut, dicatat di [OPEN-QUESTIONS.md](../99-project-control/OPEN-QUESTIONS.md) atau [ADR-INDEX.md](../07-decisions/ADR-INDEX.md), dan menunggu keputusan pengguna.
   - **Editorial / Non-Blocking:** Diselesaikan langsung oleh owner dokumentasi/kode sebelum handoff final.
3. **Verifikasi Ulang Pasca-Perbaikan:** Setiap perbaikan temuan kritis wajib diikuti eksekusi ulang test suite setelah edit terakhir sebelum status dinyatakan lulus.

---

## 8. Larangan Keras Commit, Push & Operasi Git Sepihak `[Confirmed]`

- Seluruh agent (**Antigravity**, **Kilo Code**, **Codex**, **ChatGPT**) **dilarang keras** menjalankan `git add`, `git commit`, `git push`, `git fetch`, `git pull`, `git reset`, `git checkout`, `git switch`, `git merge`, `git rebase`, `git amend`, `git cherry-pick`, atau `git clean` tanpa **instruksi dan persetujuan eksplisit pengguna** untuk tindakan spesifik tersebut.
- Persetujuan untuk membuat atau mengedit file **bukan** persetujuan otomatis untuk melakukan commit, dan persetujuan commit lokal **bukan** persetujuan untuk melakukan push ke remote `origin`.
- Sebelum meminta persetujuan commit atau PR dari pengguna, owner wajib menyertakan hasil `git status --short --untracked-files=all`, daftar file yang berubah, dan bukti verifikasi test/hash terkait.

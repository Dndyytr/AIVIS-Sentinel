# Tools, MCP & Skills Inventory — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Inventaris faktual instalasi Laravel Boost di `aivis-web/`, rancangan konfigurasi workspace Antigravity, inventaris kebijakan & audit Kilo Code VS Code Extension (OpenRouter BYOK USD 0, precedence 5 tingkat, 10 jalur inference `A–J`, checklist 8 langkah), penggunaan Codex VS Code Extension, serta referensi resmi.
> **Status Aktivasi:** **Tidak ada konfigurasi agent tingkat root yang aktif saat ini.** Pembuatan file root (`.agents/`, `.kilo/`, `AGENTS.md`, `kilo.jsonc`, `.codex/config.toml`) dan verifikasi live merupakan ruang lingkup **Wave 4B** serta checkpoint **`BD-05`** (`[Pending Decision]` / `[Pending]`).

---

## A. Instalasi Laravel Boost Eksisting (`aivis-web/`) `[Verified]`

Berdasarkan pemeriksaan langsung pada [boost.json](../../aivis-web/boost.json), `aivis-web/composer.json` (`laravel/boost v2.11.1`), dan struktur direktori aktual `aivis-web/`:

| Komponen Boost | Nilai / Lokasi Terverifikasi di `aivis-web/` | Status & Aturan Perlindungan |
| :--- | :--- | :--- |
| **Package & Konfigurasi** | `laravel/boost` (`v2.11.1`), `cloud: false`, `guidelines: true`, `mcp: true`, `nightwatch: false`, `sail: false` | `[Verified]` — **Dilarang** menginstal ulang atau mengubah tanpa persetujuan pengguna. |
| **Agents di `boost.json`** | `["antigravity", "codex", "kiro"]` | `[Verified]` — `kiro` adalah **AWS Kiro**, **bukan Kilo Code**. |
| **Pedoman Utama** | `aivis-web/AGENTS.md` | `[Verified]` — Tetap utuh di `aivis-web/`. |
| **Skills Terpasang (7 Skill)** | `aivis-web/.agents/skills/`: `infer-conventions`, `fortify-development`, `laravel-best-practices`, `testing-best-practices`, `wayfinder-development`, `inertia-react-development`, `tailwindcss-development` | `[Verified]` — Tidak boleh diduplikasi secara fisik ke root. |
| **Output MCP Boost** | - `aivis-web/.agents/mcp_config.json` (`laravel-boost`: `php artisan boost:mcp`)<br>- `aivis-web/.codex/config.toml` (`[mcp_servers.laravel-boost]`)<br>- `aivis-web/.kiro/settings/mcp.json` & `aivis-web/.kiro/skills/` *(AWS Kiro)* | `[Verified]` — Seluruh output Boost di `aivis-web/` dibiarkan utuh; `aivis-web/.kiro/` tidak dipakai untuk Kilo Code dan tidak dihapus. |

---

## B. Antigravity — Rancangan Konfigurasi Workspace `[Verified]` / `[Proposed]`

### B.1 Lokasi Mekanisme Resmi Antigravity `[Verified]`
Berdasarkan dokumentasi resmi Antigravity (`antigravity.google` & sistem kustomisasi `agy-customizations`):

| Komponen | Lokasi Resmi | Catatan Teknis Terverifikasi |
| :--- | :--- | :--- |
| **Rules** | `AGENTS.md`, `GEMINI.md`, `.agents/rules/*.md` | Walk-up dari direktori kerja ke root; batas `24 KB/file`, budget agregat `20.000` token `[Verified]`. |
| **Skills & Cross-Folder Link** | `.agents/skills/<nama>/SKILL.md` dan `.agents/skills.json` | `.agents/skills.json` memungkinkan penautan `aivis-web/.agents/skills` tanpa duplikasi file `[Verified]`. |
| **MCP Servers** | - **Global:** `~/.gemini/config/mcp_config.json`<br>- **Workspace:** `<workspace>/.agents/mcp_config.json`<br>- **Plugin:** `plugins/<name>/mcp_config.json` | Dokumentasi terbaru `antigravity.google` mendukung workspace `.agents/mcp_config.json` dengan `command`, `args`, `cwd`, dan `env` *(validasi runtime pada lingkungan lokal wajib diuji pada Wave 4B / `BD-05`)* `[Verified]`. |

### B.2 Rencana Konfigurasi Workspace Antigravity (`Wave 4B` — `[Proposed]` / `[Pending]`)
> [!IMPORTANT]
> **Status Non-Aktif Saat Ini:** Berkas `.agents/mcp_config.json`, `.agents/skills.json`, `.agents/rules/*.md`, dan root `AGENTS.md` **belum dibuat** pada tahap Wave 4A. Koneksi MCP `laravel-boost` masih berstatus **`[Proposed]`** dan **belum diverifikasi secara runtime** sampai checkpoint **`BD-05`**.

1. **Rencana Workspace MCP (`AIVIS Sentinel/.agents/mcp_config.json`) `[Proposed]`:**
   ```json
   {
       "mcpServers": {
           "laravel-boost": {
               "command": "php",
               "args": ["artisan", "boost:mcp"],
               "cwd": "d:/Dekstop/tugas kuliah/Web & Mobile Lanjutan/AIVIS Sentinel/aivis-web"
           }
       }
   }
   ```
2. **Rencana `.agents/skills.json` `[Proposed]`:** Menautkan langsung folder `aivis-web/.agents/skills` agar seluruh 7 Boost Skills terbaca dari root workspace tanpa menyalin atau menduplikasi file skill.
3. **Rencana Root `AGENTS.md` & `.agents/rules/*.md` `[Proposed]`:** Mengarahkan Antigravity ke dokumen SSOT `docs/`, invariant domain (`BR-111`..`BR-114`, `INV-01`..`INV-11`), aturan zero-invention, serta merujuk [aivis-web/AGENTS.md](../../aivis-web/AGENTS.md) saat bekerja di `aivis-web/`.

---

## C. Kilo Code VS Code Extension `[Verified]` / `[Proposed]` / `[Pending]`

### C.1 Lokasi Konfigurasi & Kebijakan Kredensial `[Verified]` / `[Confirmed]`
- **Konfigurasi Global Windows (XDG path `os.homedir() + '/.config'`):**
  `C:\Users\<Username>\.config\kilo\kilo.jsonc` (`~/.config/kilo/kilo.jsonc`) `[Verified]`
- **Konfigurasi Tingkat Proyek (Non-Secret Saja — Rancangan `Wave 4B`):**
  `./kilo.jsonc` atau `./.kilo/kilo.jsonc`, serta `.kilo/rules/*.md`, `.kilo/agents/*.md`, `.kilo/skills/<nama>/SKILL.md`, dan `.kilo/commands/*.md` *(opsional MCP proyek: `.kilocode/mcp.json`)* `[Verified]`.
- **Kebijakan Kredensial Mutlak:**
  - **Dilarang keras** menyimpan API Key OpenRouter atau token di dalam file proyek (`kilo.jsonc`, `.kilo/kilo.jsonc`, `.env` ter-commit), dokumentasi, terminal log, maupun prompt.
  - Prioritaskan penyimpanan kredensial di luar repository (konfigurasi global di `C:\Users\<Username>\.config\kilo\kilo.jsonc` atau environment variable bila didukung oleh versi extension aktual; jangan mengasumsikan penyimpanan Secret Storage VS Code tanpa verifikasi UI Settings aktual).

### C.2 Pemisahan OpenRouter BYOK vs. Kilo Gateway `[Confirmed]`
- **OpenRouter BYOK (Diizinkan — Wajib USD 0):** Menggunakan API Key OpenRouter milik pengguna sendiri dengan harga **prompt = USD 0 dan completion = USD 0** yang diverifikasi langsung di katalog OpenRouter pada saat konfigurasi Wave 4B (`BD-05`). Master Plan & inventaris ini **tidak** mengunci nama model statis karena katalog `:free` bersifat dinamis.
- **Kilo Gateway & `Auto Free` (DILARANG):** Layanan `Kilo Auto Free`, `kilo-auto/free`, dan `kilo-auto/small` adalah jalur **Kilo Gateway**, bukan OpenRouter BYOK. Kilo Gateway **tidak boleh** dipakai sebagai provider utama maupun fallback.

### C.3 Precedence Model Lima Tingkat (`model-selection`) `[Verified]`
Audit pada `BD-05` dan sebelum setiap sesi kerja wajib memeriksa model efektif berdasarkan urutan prioritas resmi dari tertinggi ke terendah:
1. **`Session Override`** *(prioritas #1 — hanya boleh menunjuk model OpenRouter BYOK USD 0 terverifikasi).*
2. **`Last Picked per Agent`** *(prioritas #2 — wajib diperiksa karena Kilo mengingat pilihan manual terakhir per agent).*
3. **`Per-Agent Model Config`** *(prioritas #3 — `agent.<name>.model` / custom agent frontmatter, wajib OpenRouter BYOK USD 0).*
4. **`Global Model Config`** *(prioritas #4 — default pada `C:\Users\<Username>\.config\kilo\kilo.jsonc`, wajib model OpenRouter BYOK USD 0 terverifikasi).*
5. **`Auto Free`** *(prioritas #5 — jalur routing default Kilo yang **DILARANG** dalam kebijakan AIVIS Sentinel).*

> [!CAUTION]
> **Prinsip Fail-Closed & Batas Logout Gateway:**
> - **Jangan menganggap logout Kilo Gateway cukup** untuk menjamin model efektif di setiap sesi (karena `Session Override` atau `Last Picked per Agent` dapat menunjuk jalur berbeda).
> - **Fail-Closed:** Jika model efektif sesi atau biaya USD 0 (prompt & completion) pada salah satu jalur tidak dapat diverifikasi langsung, **hentikan penggunaan sesi tersebut** atau nonaktifkan fitur/jalur terkait sampai diperbaiki.

### C.4 Audit Lengkap Sepuluh Jalur Inference (`A–J`) `[Verified]` / `[Proposed]`

*(Catatan: Dukungan properti konfigurasi spesifik bergantung pada versi Kilo Code VS Code Extension yang terpasang — **versi extension aktual & dukungan tiap properti masih berstatus `[Pending]` / `[Unknown]` hingga diverifikasi langsung pada `BD-05`**; jangan mengarang dukungan properti bila UI/versi terpasang berbeda.)*

| Kategori | Jalur Inference | Mekanisme Resmi Kilo (`[Verified]`) | Kebijakan Wajib AIVIS Sentinel (`[Confirmed]` / `[Proposed]`) |
| :--- | :--- | :--- | :--- |
| **Primary & Session** | **A. Main / Agentic Coding Model & Session Override** | Model coding, chat, reasoning, tool calling mengikuti precedence #1–#5. | Wajib OpenRouter BYOK USD 0 (`prompt = 0`, `completion = 0`) dengan dukungan *tool calling*, context window, dan structured output terverifikasi; dilarang jatuh ke `Auto Free`. |
| | **B. Small / Background Model (`small_model`)** | Menangani judul sesi, commit message, prompt enhancement, pekerjaan latar; fallback bila kosong: small native provider → `kilo-auto/small` (bila login Gateway) → model utama. | **Dilarang** mengarah ke `kilo-auto/small` atau model berbayar; atur eksplisit ke model OpenRouter USD 0 terverifikasi dan uji perilaku fallback bila dikosongkan. |
| **Delegated & Context** | **C. Subagent Model (`subagent_model`)** | Model default subagent dinamis (mewarisi model induk bila kosong). | Pastikan mewarisi model OpenRouter USD 0 yang disetujui atau ditetapkan ke model OpenRouter USD 0 terverifikasi. |
| | **D. Memory Model (`memory_model`)** | Model untuk penyimpanan memory proyek (mewarisi model aktif bila kosong). | Jika memakai model terpisah, wajib OpenRouter BYOK USD 0; bila kosong (pewarisan), verifikasi pewarisan tetap USD 0 dan nonaktifkan jika ragu. |
| | **E. Context Compaction Model (`agent.compaction.model`)** | Model peringkasan konteks saat mendekati batas window (default memakai model utama). | Pastikan peringkasan konteks tidak memanggil model berbayar; pewarisan hanya aman bila model utama terverifikasi USD 0. |
| **Override & Auxiliary** | **F. Per-Agent Model Override (`agent.<name>.model`)** | Override per mode bawaan (`code`, `plan`, `debug`) atau custom mode/agent. | Audit seluruh `agent.<name>.model` dan `Last Picked per Agent`; `Flutter Mobile Engineer` wajib memakai OpenRouter BYOK USD 0 tanpa override berbayar. |
| | **G. Per-Task / Subagent / Workflow Model Override** | Frontmatter `model:` pada custom subagent, delegasi task, atau `.kilo/commands/*.md`. | Override hanya boleh menunjuk model OpenRouter USD 0 terverifikasi; nol override berbayar lewat task atau delegasi. |
| | **H. Autocomplete & Fitur Tambahan Penghasil Inference** | Autocomplete dan fitur pembantu bergantung versi extension. | **Autocomplete dinonaktifkan terlebih dahulu** (baru diaktifkan bila tersedia provider gratis sesuai & teruji); audit setiap fitur tambahan lain penghasil inference. |
| | **I. Speech-to-Text / Voice Transcription (`experimental.speech_to_text_*`)** | Dokumentasi `getting-started/settings` mencatat `experimental.speech_to_text_model`, `experimental.speech_to_text_base_url` (default mengarah ke **Kilo Gateway** bila tidak diatur), serta autentikasi terkait (`experimental.speech_to_text_api_key`). | **Dilarang mengirim audio melalui Kilo Gateway.** Audit `experimental.speech_to_text_model`, `experimental.speech_to_text_base_url`, dan autentikasi terkait; **jika tidak dapat diverifikasi USD 0 via OpenRouter BYOK, nonaktifkan fitur ini**. |
| **Fallback & Rate Limit** | **J. Provider Fallback, Model Fallback & Rate Limit** | Memisahkan **Provider fallback** (`provider.allow_fallbacks`, antar-hosting untuk model sama) vs **Model fallback** (`models` array, antar-model berbeda). | `allow_fallbacks: false` tidak cukup sendiri; seluruh model fallback wajib USD 0; nol model berbayar di daftar fallback; pada HTTP **`429`** / unavailable (umumnya 20 RPM; 50 RPD / 1.000 RPD di OpenRouter) **hentikan eksekusi, laporkan, dan tunggu keputusan pengguna**. |

### C.5 Checklist 8 Langkah Anti-Kilo Gateway & Precedence Model (Wajib pada `BD-05`) `[Confirmed]`
1. Pastikan provider utama adalah **OpenRouter BYOK**.
2. Pastikan **Kilo Gateway** (termasuk **Auto Free**) tidak dipakai sebagai provider utama maupun fallback.
3. Periksa status autentikasi **Kilo Gateway** pada Settings VS Code Extension aktual.
4. **Lakukan logout dari Kilo Gateway** agar default `small_model` maupun `experimental.speech_to_text_*` tidak melewati Gateway *(ingat: logout Gateway bukan pengganti audit model efektif tiap sesi)*.
5. Audit **precedence 5 tingkat** pada sesi aktif (`Session Override` → `Last Picked per Agent` → `Per-Agent Model Config` → `Global Model Config` → larangan `Auto Free`); hentikan sesi jika model efektif tidak terverifikasi USD 0.
6. Periksa `small_model` secara eksplisit agar tidak jatuh ke `kilo-auto/small`.
7. Audit seluruh override (`agent.<name>.model`, subagent, commands), `subagent_model`, `memory_model`, `agent.compaction.model`, Autocomplete (off), serta **Speech-to-Text** (`experimental.speech_to_text_model`, `experimental.speech_to_text_base_url`, autentikasi terkait — nonaktifkan bila belum terverifikasi USD 0 via OpenRouter BYOK).
8. Izinkan pemakaian model utama, sekunder, maupun fallback **hanya** setelah harga **prompt = USD 0 dan completion = USD 0** serta *tool calling*, context window, dan structured output terverifikasi di katalog OpenRouter.

### C.6 Kebijakan Custom Agent Kilo Code `[Proposed]`
- **1 Custom Agent Awal (Wave 4B):** **`Flutter Mobile Engineer`** (`.kilo/agents/flutter-mobile-engineer.md`) untuk seluruh pekerjaan `aivis_mobile/`, tunduk penuh pada OpenRouter BYOK USD 0 & [SECURITY-AND-PRIVACY.md](../04-quality/SECURITY-AND-PRIVACY.md).
- **2 Custom Agent Tambahan (`[Optional / Deferred]`):** `Flutter Testing Engineer` dan `Mobile API Integration Reviewer` **tidak dibuat sekarang**; hanya ditambahkan di kemudian hari bila pola tugas berulang dan memberi manfaat terukur.

---

## D. Codex VS Code Extension `[Verified]` / `[Pending Decision]`

- **Cara Penggunaan (`[Verified]`):** Digunakan melalui **Codex VS Code Extension** (`settings.json` namespace `chatgpt.*`; konfigurasi global `~/.codex/config.toml`), membaca hierarki `AGENTS.md` dari root ke subdirektori serta `.agents/skills/` bersama.
- **Perlindungan Konfigurasi Boost:** Jangan mengubah [aivis-web/.codex/config.toml](../../aivis-web/.codex/config.toml) dan jangan menginstal ulang Codex.
- **Ruang Lingkup Selektif:** Hanya dipanggil pada **5 kategori trigger kritis** ([WORKFLOW-AND-HANDOFF-PROTOCOL.md](./WORKFLOW-AND-HANDOFF-PROTOCOL.md) Bagian 6) untuk menjaga kredit.
- **Konfigurasi Root:** Penambahan `.codex/config.toml` di root workspace tetap berstatus **`[Optional]` / `[Pending Decision]`** pada `BD-05`.

---

## E. Referensi Resmi & Item yang Masih Pending

### E.1 Enam Referensi Dokumentasi Resmi Kilo Code (`kilo.ai/docs`) `[Verified]`
1. **Model Selection** (precedence 5 tingkat, `small_model`, `subagent_model`, `memory_model`, `agent.compaction.model`): https://kilo.ai/docs/code-with-ai/agents/model-selection
2. **Custom Modes / Agents** (`agent.<name>.model`, `.kilo/agents/`): https://kilo.ai/docs/customize/custom-modes
3. **Custom Subagents** (pewarisan model & frontmatter override): https://kilo.ai/docs/customize/custom-subagents
4. **Custom Models & Provider Config** (`kilo.jsonc`, Windows global XDG path): https://kilo.ai/docs/code-with-ai/agents/custom-models
5. **Using Kilo for Free** (pemisahan Kilo Gateway / Auto Free vs OpenRouter BYOK): https://kilo.ai/docs/getting-started/using-kilo-for-free
6. **Settings** (`experimental.speech_to_text_model`, `experimental.speech_to_text_base_url`, autentikasi Speech-to-Text): https://kilo.ai/docs/getting-started/settings

### E.2 Referensi Sumber Pendukung Lain `[Verified]`
- Google Antigravity (`antigravity.google`) & built-in `agy-customizations`.
- OpenRouter (`openrouter.ai/docs`) untuk semantik Provider vs Model fallback & rate limit (`20 RPM`, `50/1.000 RPD`).
- OpenAI Codex (`developers.openai.com/codex`) untuk extension VS Code & `AGENTS.md`.
- Bukti langsung repository (`aivis-web/boost.json`, `aivis-web/.agents/`, `aivis-web/.codex/`, `aivis-web/.kiro/`, `aivis_mobile/pubspec.yaml`).

### E.3 Informasi yang Masih Berstatus `[Pending]` / `[Unknown]` (Wajib Diverifikasi pada Wave 4B / `BD-05`)
1. Versi aktual **Kilo Code VS Code Extension** yang terpasang di mesin pengguna (`[Unknown]` — tidak dikarang).
2. Dukungan aktual tiap properti JSONC (`small_model`, `subagent_model`, `memory_model`, `agent.compaction.model`, `experimental.speech_to_text_*`) pada versi extension terpasang (`[Pending]` — verifikasi pada Settings aktual).
3. Pengujian koneksi live `AIVIS Sentinel/.agents/mcp_config.json` (`command: php`, `args: ["artisan", "boost:mcp"]`, `cwd`) dan `.agents/skills.json` di runtime Antigravity (`[Pending]`).
4. Pemilihan model OpenRouter BYOK `:free` (USD 0) aktual pada katalog saat eksekusi setup `BD-05` beserta kebijakan privasi/retensi data model tersebut (`[Pending]`).
5. Keputusan penggunaan `.codex/config.toml` di root workspace (`[Optional]` / `[Pending Decision]`).

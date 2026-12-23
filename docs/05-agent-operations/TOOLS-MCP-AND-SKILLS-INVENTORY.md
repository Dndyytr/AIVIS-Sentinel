# Tools, MCP & Skills Inventory — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Inventaris faktual instalasi Laravel Boost di `aivis-web/`, rancangan konfigurasi workspace Antigravity, inventaris kebijakan & audit Kilo Code VS Code Extension sesuai [ADR-001](../07-decisions/ADR-001-kilo-gateway-free-router-policy.md) (`kilo/openrouter/free` + opsi OpenRouter BYOK USD 0, precedence 5 tingkat, 10 jalur inference `A–J`, privasi `mayTrainOnYourPrompts = true`), penggunaan Codex VS Code Extension, serta referensi resmi.
> **Status Aktivasi:** Root [AGENTS.md](../../AGENTS.md) dan kebijakan pengujian [TEST-AUTOMATION-AND-REGRESSION-POLICY.md](../04-quality/TEST-AUTOMATION-AND-REGRESSION-POLICY.md) **sudah dibuat (`2026-12-20`)**. Konfigurasi agent root lainnya (`.agents/`, `.kilo/`, `kilo.jsonc`, `.codex/config.toml`) **belum aktif** dan bersama verifikasi live UI merupakan ruang lingkup **Wave 4B** serta checkpoint **`BD-05`** (`[Pending Decision]` / `[Pending]`).
> **Pemisahan Cakupan:** Kebijakan provider/model agent pengembang (Antigravity, Kilo Code sesuai [ADR-001](../07-decisions/ADR-001-kilo-gateway-free-router-policy.md)) **terpisah tegas** dari fitur **Visual Intelligence aplikasi** (`laravel/ai`, `DD-01`–`DD-03` `[Pending Decision]`).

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
> **Status Non-Aktif Saat Ini:** Berkas `.agents/mcp_config.json`, `.agents/skills.json`, dan `.agents/rules/*.md` **belum dibuat** pada tahap saat ini. *(Root [AGENTS.md](../../AGENTS.md) sudah dibuat pada `2026-12-20` untuk kebijakan QA wajib.)* Koneksi MCP `laravel-boost` masih berstatus **`[Proposed]`** dan **belum diverifikasi secara runtime** sampai checkpoint **`BD-05`**.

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

### C.2 Kebijakan Provider & Pemisahan Tiga Identifier Router ([ADR-001](../07-decisions/ADR-001-kilo-gateway-free-router-policy.md)) `[Confirmed]`

> [!NOTE]
> **Pembaruan Kebijakan (`ADR-001` — `Accepted — User Approved`, `2026-12-17`):**
> Keputusan pengguna mengadopsi **Pendekatan B** menggantikan ketentuan *OpenRouter BYOK-only* pada Master Plan Revision 1.2 (Master Plan tetap dipertahankan sebagai baseline historis). Status operasional **`BD-05`** tetap **`[Pending Decision]` / `[Pending]`** sampai audit operasional penuh selesai.

- **Allowed (Diizinkan):**
  1. **`kilo/openrouter/free`** — model `openrouter/free` melalui provider **Kilo Gateway**, yang merutekan ke model gratis OpenRouter.
  2. **OpenRouter BYOK langsung** — koneksi OpenRouter memakai kredensial pengguna sendiri sebagai **opsi tambahan** apabila harga USD 0, routing, dan data policy telah diverifikasi.
- **Not Approved by This Decision (Dilarang):**
  - `kilo-auto/free`, `kilo-auto/small`, **Kilo Auto Efficient**, **Kilo Auto Frontier**, serta seluruh model berbayar atau *paid fallback*.
- **Optional — Bukan Fallback Otomatis (`NVIDIA NIM`):**
  - **Fakta Pemeriksaan Resmi (`2026-12-17` — NVIDIA API Trial Terms):** Model **`moonshotai/kimi-k3.1-pro`** yang tercatat di `~/.config/kilo/kilo.jsonc` tercantum pada NVIDIA sebagai **Free Endpoint** (*endpoint trial*) yang **hanya untuk *internal testing and evaluation*** — **tidak boleh digunakan untuk produksi tanpa subscription yang sesuai dengan ketentuan NVIDIA** (jangan menyimpulkan endpoint trial bebas digunakan untuk implementasi produksi hanya karena harga awalnya USD 0). `User Content` dan `Generated Content` dapat digunakan NVIDIA untuk peningkatan produk, termasuk model AI; penggunaan dapat dicatat untuk keamanan, *fraud*, dan *abuse monitoring*; serta **data pribadi, *confidential information*, dan data sensitif dilarang dikirim** sesuai ketentuan endpoint trial.
  - **Keputusan AIVIS Sentinel:** NVIDIA NIM tetap bersifat **opsional**, **bukan fallback otomatis**, dan **bukan main provider yang otomatis disetujui**; keberadaan entri konfigurasi tidak membuktikan model sudah dipilih atau aktif; wajib verifikasi *terms*, *data handling*, harga, dan persetujuan + audit terpisah sebelum digunakan; **dilarang** dimasukkan ke fallback Kilo atau model utama tanpa persetujuan dan audit terpisah.
- **Perbedaan Eksplisit Tiga Router (Jangan Pernah Disamakan):**
  - `kilo/openrouter/free` = Kilo Gateway → model `openrouter/free` (memilih model gratis OpenRouter).
  - `kilo-auto/free` = router terpisah milik Kilo Auto *(tidak disetujui)*.
  - `openrouter/free` via BYOK langsung = koneksi langsung ke OpenRouter dengan API Key pengguna sendiri *(opsi tambahan)*.
- **Ketentuan Zero-Cost (8 Syarat Wajib) & Dinamisme Katalog:**
  Sebelum model digunakan, wajib memverifikasi: (1) harga prompt = USD 0, (2) harga completion = USD 0, (3) biaya tambahan (request, image, web search, atau modality lain bila ada), (4) dukungan *tool calling* untuk agentic workflow, (5) context window & structured output, (6) provider & underlying model, (7) tidak ada fallback ke model berbayar, serta (8) **fail-closed** (hentikan jalur jika tarif/provider/model efektif tidak dapat diverifikasi). Katalog & underlying route bersifat dinamis — jangan mengunci nama underlying model sebagai konfigurasi permanen.
- **Kebijakan Privasi (`mayTrainOnYourPrompts = true`):**
  Katalog saat pemeriksaan (`2026-12-17`) menampilkan `openrouter/free` berstatus `isFree = true`, `Prompt = 0`, `Completion = 0`, dan **`mayTrainOnYourPrompts = true`**. **Jangan melemahkan kebijakan privasi hanya karena model berharga USD 0.** Dilarang keras (tanpa pengecualian di dalam `ADR-001`) mengirim API Key, token, credentials, `.env`, secrets, PII Client/Staff, dump database produksi, **Original Evidence milik klien**, maupun **data rahasia industri**. Perlakukan **source code privat AIVIS Sentinel sebagai non-public** sampai pengguna secara terpisah menyetujui risiko privasi; gunakan data sintetis/publik untuk pengujian jalur berpotensi training; catat *data policy* & *retention* setiap underlying provider (tidak semua provider OpenRouter memiliki kebijakan data yang sama).

### C.3 Precedence Model Lima Tingkat (`model-selection`) `[Verified]`
Audit pada `BD-05` dan sebelum setiap sesi kerja wajib memeriksa model efektif berdasarkan urutan prioritas resmi dari tertinggi ke terendah:
1. **`Session Override`** *(prioritas #1 — hanya boleh menunjuk `kilo/openrouter/free` atau opsi OpenRouter BYOK USD 0 terverifikasi).*
2. **`Last Picked per Agent`** *(prioritas #2 — wajib diperiksa karena Kilo mengingat pilihan manual terakhir per agent).*
3. **`Per-Agent Model Config`** *(prioritas #3 — `agent.<name>.model` / custom agent frontmatter, hanya jalur yang diizinkan `ADR-001`).*
4. **`Global Model Config`** *(prioritas #4 — default pada `C:\Users\<Username>\.config\kilo\kilo.jsonc`, hanya jalur yang diizinkan `ADR-001`).*
5. **`Auto Free`** *(prioritas #5 — `kilo-auto/free` yang **TIDAK DISETUJUI** dalam [ADR-001](../07-decisions/ADR-001-kilo-gateway-free-router-policy.md)).*

> [!CAUTION]
> **Prinsip Fail-Closed:**
> Jika model efektif sesi, provider, underlying route, biaya USD 0 (termasuk biaya tambahan modality/request), atau status tidak adanya fallback berbayar pada salah satu jalur tidak dapat diverifikasi, **hentikan penggunaan sesi atau jalur tersebut** sampai diperbaiki.

### C.4 Audit Lengkap Sepuluh Jalur Inference (`A–J`) `[Verified]` / `[Proposed]`

*(Catatan Kompatibilitas Extension: Audit awal `2026-12-17` mengamati `kilocode.kilo-code@7.9.0`. Audit **`BD-05` / `BD-05B` (`2026-12-20`)** memverifikasi versi aktif **`kilocode.kilo-code@7.10.0`** dengan folder residu `7.9.0` masih ada di disk: properti `small_model`, `subagent_model`, `memory_model`, `agent.compaction.model`, `experimental.speech_to_text_*`, dan `disabled_providers` terverifikasi hadir di bundle `7.10.0`; `Autocomplete` telah **dihapus** di `7.8.43` PR `#16698`; akses anonim `kilo-auto/free` dipulihkan di `7.9.1` PR `#17203`; dan **`BD-05C` (`2026-12-20`)** menonaktifkan sementara 3 MCP lokal (`context7`, `playwright`, `dbhub`) dengan `"enabled": false`. **Verifikasi live UI tetap `NOT VERIFIED` (`BD-05` `[Pending Decision]`).**)*

| Kategori | Jalur Inference | Mekanisme Resmi Kilo (`[Verified]`) | Kebijakan Wajib AIVIS Sentinel ([ADR-001](../07-decisions/ADR-001-kilo-gateway-free-router-policy.md)) |
| :--- | :--- | :--- | :--- |
| **Primary & Session** | **A. Main / Agentic Coding Model & Session Override** | Model coding, chat, reasoning, tool calling mengikuti precedence #1–#5. | Hanya boleh **`kilo/openrouter/free`** atau **opsi OpenRouter BYOK USD 0 terverifikasi** (memenuhi 8 syarat zero-cost); periksa `Session Override` & `Last Picked per Agent` di tiap sesi; dilarang jatuh ke `kilo-auto/free`. |
| | **B. Small / Background Model (`small_model`)** | Menangani judul sesi, commit message, prompt enhancement, pekerjaan latar. Dokumentasi Kilo saat diperiksa (`2026-12-17`) menunjukkan resolusi model dapat berubah mengikuti akun & saldo Gateway (berbeda antara akun bersaldo berbayar vs akun gratis/tanpa saldo), sehingga tidak setiap resolusi `kilo-auto/small` pasti berbayar. | **Jalur `kilo-auto/small` tetap TIDAK disetujui oleh `ADR-001`**, terlepas dari harga model underlying yang kebetulan digunakan (jangan mengunci nama model underlying tetap). Atur eksplisit atau verifikasi live pada `v7.10.0` agar background task hanya memakai jalur yang diizinkan `ADR-001`. |
| **Delegated & Context** | **C. Subagent Model (`subagent_model`)** | Model default subagent dinamis (mewarisi model induk bila kosong). | Wajib mewarisi atau ditetapkan secara eksplisit ke model yang diizinkan oleh `ADR-001`. |
| | **D. Memory Model (`memory_model`)** | Model untuk penyimpanan memory proyek (mewarisi model aktif bila kosong). | Wajib mewarisi atau memakai model yang diizinkan oleh `ADR-001`; nonaktifkan jika tidak dapat diverifikasi gratis & aman. |
| | **E. Context Compaction Model (`agent.compaction.model`)** | Model peringkasan konteks saat mendekati batas window (default memakai model utama). | Wajib mewarisi atau memakai model yang diizinkan oleh `ADR-001` agar tidak memanggil model berbayar saat konteks penuh. |
| **Override & Auxiliary** | **F. Per-Agent Model Override (`agent.<name>.model`)** | Override per mode bawaan (`code`, `plan`, `debug`) atau custom mode/agent. | Audit seluruh `agent.<name>.model` dan `Last Picked per Agent`; `Flutter Mobile Engineer` wajib mematuhi `ADR-001` tanpa override ke `kilo-auto/*` maupun model berbayar. |
| | **G. Per-Task / Subagent / Workflow Model Override** | Frontmatter `model:` pada custom subagent, delegasi task, atau `.kilo/commands/*.md`. | Override hanya boleh menunjuk jalur yang diizinkan `ADR-001`; dilarang menyisipkan model berbayar atau `kilo-auto/*`. |
| | **H. Autocomplete & Fitur Tambahan Penghasil Inference** | Audit statis `BD-05B` (`2026-12-20`): fitur **Autocomplete telah dihapus** pada Kilo Code **`7.8.43`** (PR `#16698`, `9fc5c19`); tidak ada tab `Autocomplete` maupun setting `kilo-code.new.autocomplete.*` di bundle `7.10.0`. | **`Not Applicable` (telah dihapus pada `7.8.43`)**; tetap verifikasi tidak ada fitur tambahan penghasil inference tersembunyi saat inspeksi live UI `BD-05`. |
| | **I. Speech-to-Text / Voice Transcription (`experimental.speech_to_text_*`)** | Dokumentasi `getting-started/settings` mencatat `experimental.speech_to_text_model`, `experimental.speech_to_text_base_url` (default mengarah ke Kilo Gateway bila kosong), dan autentikasi terkait. | **Tetap nonaktif** sampai jalur biaya (USD 0) dan privasinya lolos verifikasi `BD-05`. |
| **Fallback & Rate Limit** | **J. Provider Fallback, Model Fallback & Rate Limit** | Memisahkan **Provider fallback** (`provider.allow_fallbacks`) vs **Model fallback** (`models` array), serta membedakan batas **Kilo Gateway Free Models** vs **OpenRouter Direct / BYOK** (lihat Bagian E.2). | Tidak boleh ada fallback ke model berbayar maupun `kilo-auto/*`; NVIDIA NIM opsional bukan fallback otomatis; jangan terapkan batas OpenRouter Direct ke Kilo Gateway secara otomatis; pada **HTTP `429`** atau provider unavailable, **hentikan task**, laporkan kondisi, dan tunggu keputusan pengguna (**fail-closed**). |

### C.5 Checklist Verifikasi Operasional Kilo Code (Wajib pada `BD-05` — Selaras `ADR-001`) `[Confirmed]`
*(Menggantikan checklist "wajib logout Kilo Gateway" sebelumnya yang berasal dari kebijakan BYOK-only Master Plan Rev 1.2.)*
1. Verifikasi bahwa provider & model utama hanya menunjuk **`kilo/openrouter/free`** atau **opsi OpenRouter BYOK USD 0 terverifikasi** — **bukan** `kilo-auto/free`, `kilo-auto/small`, Kilo Auto Efficient/Frontier, maupun model berbayar.
2. Verifikasi bahwa **NVIDIA NIM** (`moonshotai/kimi-k3.1-pro` Free Endpoint trial) tetap opsional, bukan fallback otomatis, tidak dimasukkan ke main/fallback Kilo tanpa audit & persetujuan terpisah, serta bebas data pribadi/rahasia.
3. Audit **precedence 5 tingkat** pada sesi aktif (`Session Override` → `Last Picked per Agent` → `Per-Agent Model Config` → `Global Model Config` → larangan `Auto Free`); hentikan sesi jika model efektif tidak sesuai `ADR-001`.
4. Periksa **`small_model`** secara eksplisit pada `v7.10.0` agar tidak menggunakan `kilo-auto/small` (tidak disetujui oleh `ADR-001` terlepas dari resolusi harga underlying-nya berdasarkan akun/saldo Gateway).
5. Audit **`subagent_model`**, **`memory_model`**, **`agent.compaction.model`**, **`agent.<name>.model`**, serta override task/subagent/workflow agar seluruhnya mewarisi atau menunjuk jalur yang diizinkan `ADR-001`.
6. Pastikan **Speech-to-Text (`experimental.speech_to_text_*`)** tetap **nonaktif** sampai jalur biaya dan privasinya lolos audit *(Autocomplete sudah **dihapus** di `7.8.43` PR `#16698` per `BD-05B`)*.
7. Jalankan **8 syarat zero-cost** (prompt = 0, completion = 0, biaya tambahan request/image/web search/modality, tool calling, context window, structured output, provider & underlying model, nol paid fallback) tanpa mengunci nama underlying model secara permanen.
8. Terapkan **pagar privasi `mayTrainOnYourPrompts = true` tanpa pengecualian** (nol API Key/token/credentials/`.env`/secrets/PII/dump DB/Original Evidence klien/data rahasia industri; source code privat non-public sampai pengguna secara terpisah menyetujui risiko privasi; data sintetis/publik untuk uji; catat data policy/retention underlying provider) dan prinsip **fail-closed** pada HTTP `429` atau verifikasi yang gagal.

### C.6 Kebijakan Custom Agent Kilo Code `[Proposed]`
- **1 Custom Agent Awal (Wave 4B):** **`Flutter Mobile Engineer`** (`.kilo/agents/flutter-mobile-engineer.md`) untuk seluruh pekerjaan `aivis_mobile/`, tunduk penuh pada [ADR-001](../07-decisions/ADR-001-kilo-gateway-free-router-policy.md) & [SECURITY-AND-PRIVACY.md](../04-quality/SECURITY-AND-PRIVACY.md).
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

### E.2 Pemisahan Batas Rate Limit & Referensi Provider Tambahan (`[Verified]` per `2026-12-17`)

Batas *rate limit* bergantung pada jalur provider dan **tidak boleh dicampur atau diterapkan otomatis lintas provider** *(angka di bawah merupakan catatan sumber resmi per pemeriksaan **`2026-12-17`**, bukan angka permanen; verifikasi ulang saat setup `BD-05`, dan prinsip **fail-closed** pada HTTP `429` tetap berlaku)*:

| Jalur Provider | Batas Rate Limit Resmi (`2026-12-17`) | Ketentuan Kebijakan & Sumber |
| :--- | :--- | :--- |
| **Kilo Gateway Free Models** *(berlaku saat memakai `kilo/openrouter/free`)* | **`200 requests per hour per IP`** untuk permintaan free models (berlaku bagi pengguna terautentikasi maupun anonim); memicu **HTTP `429`** ketika limit tercapai. | Jangan menerapkan batas OpenRouter Direct ke Kilo Gateway secara otomatis.<br>- https://kilo.ai/docs/gateway/usage-and-billing<br>- https://kilo.ai/docs/gateway/models-and-providers |
| **OpenRouter Direct / BYOK** *(opsi tambahan)* | **Free variants:** **`20 RPM`**; **`50 RPD`** pada tier kredit awal; **`1.000 RPD`** setelah pembelian kredit minimal USD 10. *(Catatan dokumentasi OpenRouter: kenaikan batas yang lebih tinggi dapat mulai muncul pada sekitar **USD 9** karena biaya top-up; kebijakan rate limit dapat berubah dan wajib diverifikasi ulang saat `BD-05`.)* | **Jangan menyamakan batas OpenRouter Direct dengan Kilo Gateway Free Models.**<br>- https://openrouter.ai/collections/free-models<br>- https://openrouter.ai/docs |
| **NVIDIA NIM Trial Endpoint** *(`moonshotai/kimi-k3.1-pro` — Opsional)* | **Free Endpoint** (*endpoint trial* — hanya *internal testing and evaluation*; **bukan untuk produksi tanpa subscription sesuai ketentuan NVIDIA**). `User Content` & `Generated Content` dapat digunakan NVIDIA untuk peningkatan produk (termasuk model AI) dan dicatat untuk keamanan, *fraud*, & *abuse monitoring*. | Dilarang mengirim data pribadi, *confidential information*, & sensitif; bukan fallback otomatis & bukan main provider otomatis disetujui; butuh verifikasi *terms*, *data handling*, harga, & persetujuan terpisah.<br>- https://build.nvidia.com/moonshotai/kimi-k3_1-pro<br>- https://assets.ngc.nvidia.com/products/api-catalog/legal/NVIDIA%20API%20Trial%20Terms%20of%20Service.pdf<br>- https://kilo.ai/docs/gateway/models-and-providers |

- **Referensi Pendukung Lain:**
  - Google Antigravity (`antigravity.google`) & built-in `agy-customizations`.
  - OpenAI Codex (`developers.openai.com/codex`) untuk extension VS Code & `AGENTS.md`.
  - Bukti langsung repository (`aivis-web/boost.json`, `aivis-web/.agents/`, `aivis-web/.codex/`, `aivis-web/.kiro/`, `aivis_mobile/pubspec.yaml`).

### E.3 Informasi yang Masih Berstatus `[Pending]` / `[Unknown]` (Wajib Diverifikasi pada Wave 4B / `BD-05`)
1. Inspeksi **live UI** ekstensi aktif **`kilocode.kilo-code@7.10.0`** (`BD-05B` statis sudah memverifikasi keberadaan properti JSONC `small_model`, `subagent_model`, `memory_model`, `agent.compaction.model`, `experimental.speech_to_text_*`, `disabled_providers` serta penghapusan `Autocomplete` pada `7.8.43`; `BD-05C` sudah mengisolasi sementara `context7`/`playwright`/`dbhub` dengan `"enabled": false`; namun live UI Settings tetap **`NOT VERIFIED`**).
2. Verifikasi operasional jalur `A–J`, indikator model efektif per sesi, status toggle Speech-to-Text, serta pencatatan underlying provider data policy untuk `kilo/openrouter/free` (`[Pending]` — checkpoint `BD-05`).
3. Persetujuan risiko privasi tersendiri sebelum mengirim source code privat AIVIS Sentinel pada jalur dengan `mayTrainOnYourPrompts = true` (`[Pending Decision]`).
4. Pengujian koneksi live `AIVIS Sentinel/.agents/mcp_config.json` (`command: php`, `args: ["artisan", "boost:mcp"]`, `cwd`) dan `.agents/skills.json` di runtime Antigravity (`[Pending]`).
5. Keputusan penggunaan `.codex/config.toml` di root workspace (`[Optional]` / `[Pending Decision]`).

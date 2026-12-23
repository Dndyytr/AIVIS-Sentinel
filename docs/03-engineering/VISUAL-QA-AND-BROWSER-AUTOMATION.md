# Visual QA & Browser Automation Strategy — AIVIS Sentinel

| Field | Nilai |
| :--- | :--- |
| **Title** | Visual QA & Browser Automation Strategy — AIVIS Sentinel |
| **Version** | `v0.1-draft` |
| **Status** | `Draft / Proposed — Stage B: FORMALLY CLOSED — USER APPROVED (2026-12-19); A.1–A.5: PASS; Stage C Public Route (/): PASS; Stage C Tier 1 Guest-only: PASS — 5/5; Tier 2/Tier 3: NOT TESTED / NOT AUTHORIZED; API: NOT IMPLEMENTED` |
| **Date** | `2026-12-19` |
| **Scope** | AIVIS Web (`aivis-web/`) dan browser-based UI validation |
| **Skill Reference** | [.agents/skills/aivis-visual-qa/SKILL.md](../../.agents/skills/aivis-visual-qa/SKILL.md) |

> **Single Source of Truth (SSOT) Operasional (`Draft / Proposed`):** Dokumen ini menetapkan arsitektur, alur kerja standar, cakupan pemeriksaan, format bukti, kendala Windows, serta pagar keamanan/privasi untuk **AIVIS Visual QA** lintas coding agent (**Google Antigravity**, **Kilo Code**, dan **OpenAI Codex**). **Status Stage B (`2026-12-19`):** **Stage B telah ditutup secara formal berdasarkan persetujuan pengguna (`FORMALLY CLOSED — USER APPROVED (2026-12-19)`)**; instalasi dan verifikasi `@playwright/cli@0.1.27` telah selesai, validasi cross-agent skill discovery dan behavioral verification telah lulus (`Codex internal loader provenance: NOT OBSERVABLE`), dan independent review Stage B.1 dinyatakan `PASS`. Penutupan Stage B **bukan** persetujuan otomatis terhadap seluruh usulan arsitektur pada dokumen ini (klasifikasi dokumen tetap `Draft / Proposed`). **Status Stage C (`2026-12-19`):** **A.1–A.5: `PASS`**, **public page smoke test (`GET /`): `PASS`** pada clean run `vqa-20261219-192901-069d3cba` (synthetic suite ref `vqa-redactor-test-20261219-192223-1acc695c` `60/60 PASS` dilaporkan Antigravity; A.4 live CLI integration `PASS`), dan **Stage C Tier 1 guest-only smoke test: `PASS — 5/5`** pada run `vqa-20261219-195028-37f03e26` (`GET /login` `200`, `GET /forgot-password` `200`, `GET /dashboard` `302 → /login`, `GET /settings/profile` `302 → /login`, `GET /two-factor-challenge` `302 → /login`; `125/125` observed requests loopback port `8000`, `0` mutation methods, `0` page errors). Smoke test awal tetap tercatat **`BLOCKED`** secara historis, dan percobaan re-test pertama (`vqa-20261219-192741-3cdd21ff`) dipertahankan sebagai catatan kegagalan startup launcher (`server.php` working directory/path quoting). **Tier 2 authenticated routes dan Tier 3 mutation-sensitive routes tetap `NOT TESTED / NOT AUTHORIZED` (memerlukan persetujuan terpisah); API routes (`/api/*`) berstatus `NOT IMPLEMENTED` (`routes/api.php` tidak ditemukan pada audit statis).**

---

## 1. Purpose and Scope

### 1.1 Masalah yang Diselesaikan oleh Visual QA

Pengembangan UI AIVIS Web (Staff Portal dan Client Portal) membutuhkan pemeriksaan tampilan, layout responsif, tema Dark/Light Mode, interaksi keyboard, dan state sistem yang konsisten. Pendekatan manual atau berbasis *Computer Use* penuh memunculkan tiga masalah operasional:

1. **Ketergantungan Interaksi Manual / Computer Use:** Mengamati dan mengklik browser secara visual berulang kali lambat, rapuh terhadap koordinat piksel, dan sulit diulang secara konsisten antar-sesi maupun antar-agent.
2. **Polusi Context Window:** Mengirim dump DOM penuh, screenshot mentah pada setiap langkah kecil, atau log browser yang tidak tersaring membebani context window coding agent dan menurunkan kualitas analisis.
3. **Ketiadaan Bukti Terstruktur:** Pemeriksaan ad-hoc tanpa format laporan standar menyulitkan penelusuran halaman, viewport, tema, bukti visual, serta error console/network yang mendasari keputusan review.

**AIVIS Visual QA** menyelesaikan masalah tersebut dengan menggabungkan otomasi browser headless berbasis CLI yang ringkas konteks (**Playwright CLI**), alur kerja lintas agent yang seragam (**Shared Agent Skill**), dan format pelaporan berbasis bukti yang dapat ditinjau manusia.

### 1.2 Pembedaan Mode Validasi Browser

| Mode Validasi | Mekanisme Utama | Tujuan & Karakteristik | Peran di AIVIS Sentinel |
| :--- | :--- | :--- | :--- |
| **Manual Browser Interaction / Computer Use** | Navigasi visual oleh manusia atau agent berbasis koordinat layar / browser headed | Eksplorasi visual kompleks, interaksi canvas/zoom khusus, atau investigasi saat otomasi CLI gagal | **Fallback / Review Manusia** — bukan jalur default pemeriksaan UI rutin |
| **Automated Browser Inspection (Visual QA)** | **Playwright CLI** headless berbasis accessibility snapshot, element reference, targeted screenshot, dan inspeksi console/network | Pemeriksaan UI terarah, cepat, hemat konteks, dan dapat diulang oleh coding agent selama pengembangan | **Jalur Utama (Primary)** untuk inspeksi UI Web harian |
| **Visual Regression Testing** | **Playwright Test** (`@playwright/test`, `toHaveScreenshot()`, baseline terkelola) | Pengujian otomatis berulang terhadap perubahan piksel/layout lintas rilis secara deterministik | **Lapisan Masa Depan (Future)** setelah persetujuan dependency terpisah |

### 1.3 Batas Cakupan Web vs Flutter

- **AIVIS Web (`aivis-web/`):** Seluruh rute Staff Portal dan Client Portal yang dirender di browser (Laravel 13 + Inertia v3 + React 19 + Tailwind CSS v4 + `shadcn/ui`) merupakan target resmi Visual QA berbasis browser pada dokumen ini.
- **AIVIS Field Mobile (`aivis_mobile/` — Flutter):** Aplikasi Flutter native **tidak** diuji menggunakan Playwright maupun alur browser automation pada dokumen ini. Validasi UI Mobile wajib menggunakan jalur QA native Flutter (`flutter analyze`, `flutter test`, widget tests responsif `<360dp` / `390×844dp` / `>=600dp`, serta golden tests atau integration tests setelah disetujui) sesuai [FLUTTER-ENGINEERING.md](./FLUTTER-ENGINEERING.md).

### 1.4 Hubungan dengan Dokumen SSOT Lain

| Dokumen SSOT | Peran terhadap Visual QA |
| :--- | :--- |
| [UI-DESIGN-SYSTEM.md](./UI-DESIGN-SYSTEM.md) (`v0.3` / `v0.5`) | Acuan visual mengikat (10 keputusan desain, token warna/tipografi, Dark/Light Mode, `Pure Flat + 1px Hairline`, `Sharp Industrial`, Logo System Addendum). Visual QA memverifikasi kepatuhan terhadap dokumen ini, bukan selera visual agent. |
| [UI-IMPLEMENTATION-PLAN.md](./UI-IMPLEMENTATION-PLAN.md) (`v0.5`) | Acuan matriks 7 viewport Web (Bagian 9.1), matriks 14 state lintas platform (Bagian 5.2), 12 kategori kasus uji (Bagian 9.2), dan fase implementasi Phase 0–7. |
| [WEB-FRONTEND-ENGINEERING.md](./WEB-FRONTEND-ENGINEERING.md) | Acuan standar komponen `shadcn/ui` vs custom (Bagian 4), ikonografi Lucide (Bagian 5), dan integrasi referensi Visual QA (Bagian 7). |
| [FLUTTER-ENGINEERING.md](./FLUTTER-ENGINEERING.md) | Acuan tegas jalur QA native Flutter untuk `aivis_mobile/`. |

> **Batas Tegas:** Visual QA **tidak menggantikan** review desain/estetika oleh manusia maupun pengujian fungsional backend (PHPUnit, Policy/Authorization tests, integrasi API, dan validasi business rules).

---

## 2. Architecture and Tool Selection `[Proposed Architecture]`

### A. Primary — Playwright CLI (`@playwright/cli`)

**Playwright CLI** ditetapkan sebagai antarmuka otomasi browser utama bagi coding agents AIVIS Sentinel.

- **Referensi Resmi:**
  - https://playwright.dev/docs/getting-started-cli
  - https://github.com/microsoft/playwright-cli
- **Karakteristik Utama:**
  - Berjalan dalam mode **headless** sebagai default.
  - Antarmuka interaksi browser berbasis CLI yang hemat token (menghindari pengiriman seluruh DOM atau metadata MCP besar ke context window).
  - **Accessibility snapshot** terstruktur dengan **element references** (mis. `e1`, `e15`) untuk identifikasi elemen yang presisi.
  - Mendukung navigasi dan interaksi standar (`open`, `click`, `fill`, `select`, `hover`, aksi keyboard/`press`).
  - Mendukung **targeted screenshot** (`screenshot`) dan penyesuaian ukuran viewport (`resize`).
  - Mendukung inspeksi **console** (`console`) dan **network request** (`requests` / `network` — verifikasi nama subcommand aktual melalui `playwright-cli --help`).
  - Mendukung **named browser sessions** (`-s=<session-name>`) serta **session reuse** agar browser tidak perlu dibuka ulang pada setiap langkah kecil.
- **Persyaratan Resmi:**
  - **Node.js 20 atau lebih baru**.
  - Paket **`@playwright/cli`** harus tersedia sebagai CLI global atau lokal sebelum digunakan.
- **Pembedaan Kritis (`Playwright CLI` != `Playwright Test`):**
  - `@playwright/cli` adalah alat otomasi browser interaktif berbasis perintah shell untuk inspeksi dan diagnostik agent.
  - Pemasangan `@playwright/cli` **tidak** otomatis menyediakan test runner `@playwright/test`, assertion suite, ataupun framework visual regression (`toHaveScreenshot()`). Kedua paket memiliki tujuan, dependensi, dan jalur persetujuan yang terpisah.

### B. Optional — Chrome DevTools MCP

**Chrome DevTools MCP** diposisikan sebagai alat diagnostik lanjutan bersifat *on-demand*, **bukan** alat utama pemeriksaan UI rutin.

- **Referensi Resmi:**
  - https://github.com/ChromeDevTools/chrome-devtools-mcp
  - https://developer.chrome.com/docs/devtools/agents
- **Kegunaan:**
  - Investigasi mendalam terhadap network request/response yang kompleks.
  - Debugging console, exception, dan eksekusi JavaScript runtime.
  - Pemeriksaan rendering dan performance trace.
  - Investigasi anomali browser yang tidak dapat dijelaskan secara memadai melalui Playwright CLI.
- **Status Saat Ini:** Opsional dan menunggu persetujuan terpisah. **Tidak** diinstal dan **tidak** dikonfigurasi pada tahap dokumentasi ini.

### C. Future — Playwright Test

**Playwright Test** (`@playwright/test`) ditetapkan sebagai lapisan pengujian otomatis jangka menengah/panjang setelah implementasi UI berjalan.

- **Referensi Resmi:**
  - https://playwright.dev/docs/test-snapshots
- **Cakupan Masa Depan:**
  - Repeatable end-to-end dan browser tests.
  - Component/page interaction assertions yang deterministik.
  - Pengelolaan approved screenshot baseline.
  - Visual regression comparison otomatis menggunakan `toHaveScreenshot()`.
  - Responsive regression lintas 7 viewport Web.
- **Gate Persetujuan:** Pemasangan `@playwright/test` memerlukan **persetujuan dependency terpisah** (belum terpasang pada `aivis-web/package.json` dan **tidak** diinstal pada tahap ini).

### D. Manual Computer Use

*Computer Use* diposisikan secara eksplisit sebagai **fallback terkendali**, bukan jalur default pemeriksaan UI rutin.

- **Kapan Diperbolehkan:**
  - Interaksi visual/canvas khusus (misalnya pan/zoom presisi atau overlay anotasi kompleks) yang tidak efektif ditangani lewat perintah CLI.
  - Investigasi visual yang secara nyata membutuhkan pengamatan langsung pada browser headed.
  - Skenario saat otomasi browser CLI gagal atau tidak mampu merepresentasikan perilaku yang sedang diinvestigasi.
- **Batasan:** Agent dilarang beralih secara diam-diam ke Computer Use hanya karena `playwright-cli` belum terpasang; kondisi tersebut wajib dilaporkan sebagai `BLOCKED`.

---

## 3. Cross-Agent Shared Skill Architecture

Seluruh coding agent pada proyek AIVIS Sentinel menggunakan **satu** skill operasional bersama pada tingkat repository:

```text
.agents/skills/aivis-visual-qa/SKILL.md
```

### 3.1 Standar Format & Lokasi

- Mengikuti spesifikasi terbuka **Agent Skills** (`SKILL.md` dengan YAML frontmatter yang memuat minimal `name` dan `description`, serta `compatibility` yang jelas).
- Lokasi `.agents/skills/` dipilih sebagai direktori skill bersama tingkat proyek agar dapat dibaca oleh:
  - **Google Antigravity**
  - **Kilo Code**
  - **OpenAI Codex**
- **Referensi Resmi:**
  - https://antigravity.google/docs/skills/
  - https://kilo.ai/docs/customize/skills
  - https://developers.openai.com/blog/skills-agents-sdk
  - https://agentskills.io/

### 3.2 Aturan Konsistensi Lintas Agent

1. **Single Shared Skill:** Dilarang membuat tiga salinan skill terpisah untuk Antigravity, Kilo Code, dan Codex.
2. **Agent-Agnostic Core:** Dilarang menanamkan konfigurasi eksklusif milik satu agent (seperti nama MCP internal tertentu atau pengaturan UI IDE) ke dalam skill utama kecuali benar-benar diperlukan dan didokumentasikan.
3. **Status Kompatibilitas Runtime:**
   - Antigravity skill discovery/invocation: `PASS`.
   - Kilo Code skill discovery/invocation: `PASS`.
   - Codex skill discovery dan behavioral verification: `PASS`.
   - Codex VS Code Extension UI observation (pengguna): `@aivis-visual-qa` ditemukan melalui mekanisme pemanggilan/pemilihan skill `@` pada lingkungan OpenAI Codex VS Code Extension pengguna *(observasi UI spesifik lingkungan pengguna, bukan klaim sintaks universal untuk seluruh versi Codex CLI maupun IDE Extension; belum diuji oleh Antigravity)*.
   - Codex internal loader provenance: `NOT OBSERVABLE`.
   - Browser execution — public home route (`GET /`): **`PASS`** pada clean run `vqa-20261219-192901-069d3cba` (**A.4 live CLI integration `PASS`**; synthetic suite `vqa-redactor-test-20261219-192223-1acc695c` `60/60 PASS` dilaporkan Antigravity; smoke test awal tetap `BLOCKED` historis).
   - Browser execution — Tier 1 guest-only checks (`5/5` approved GET routes): **`PASS`** pada run `vqa-20261219-195028-37f03e26` *(guest redirect verification only; bukan akses dashboard terautentikasi)*.
   - Tier 2 authenticated routes & Tier 3 mutation-sensitive routes: **`NOT TESTED / NOT AUTHORIZED`**. API routes (`/api/*`): **`NOT IMPLEMENTED`** (`routes/api.php` tidak tersedia).

---

## 4. Standard Browser QA Workflow

Setiap pemeriksaan Visual QA Web wajib mengikuti urutan operasional 10 tahap berikut:

1. **Preflight** — Periksa Git state (`git status`), dokumen SSOT terkait, dan kesiapan `@playwright/cli@0.1.27` (`node --version`, `playwright-cli --version`, `playwright-cli --help`). Sebelum menimpa environment atau menjalankan `open`, audit **ketiga lokasi konfigurasi**: `$HOME\.playwright\cli.config.json`, workspace `.playwright\cli.config.json`, dan path pada `$env:PLAYWRIGHT_MCP_CONFIG` (jika sebelumnya disetel) untuk memastikan format dapat diperiksa secara aman tanpa mencetak nilai sensitif, tidak ada `browser.contextOptions.recordVideo` (video) atau `browser.contextOptions.recordHar` (HAR/network) tanpa izin, dan tandai key schema-only `saveVideo` untuk pemeriksaan manual bila ditemukan (`BLOCKED` bila format/konfigurasi tidak dapat diperiksa aman atau memuat setting recording tanpa izin; catatan: `PLAYWRIGHT_MCP_SAVE_TRACE` dan `PLAYWRIGHT_MCP_SAVE_VIDEO` **tidak** didukung pada `0.1.27`). Buat **Run ID unik** (timestamp + suffix acak/GUID), pastikan direktori eksternal `$QaOutput` belum ada (tanpa `-Force`; `BLOCKED` bila sudah ada), simpan nilai environment sebelumnya, dan gunakan `try/finally` untuk pemulihan env (Bagian 6.2).
2. **Environment Readiness** — Pastikan aplikasi Web tersedia pada local development URL (`localhost` / `127.0.0.1`) dan server lokal siap menerima permintaan dengan data uji sintetis.
3. **Browser Session** — Mulai satu named browser session headless yang **unik per Run ID** (`aivis-vqa-<run-id>`, contoh format `aivis-vqa-vqa-20261219-090938-<hex8>`) dengan `PLAYWRIGHT_MCP_OUTPUT_DIR` dan `PLAYWRIGHT_MCP_CONFIG` aktif — atau `--config="$QaConfig"` khusus pada subcommand `open` (`open` adalah satu-satunya subcommand yang mendukung `--config` pada versi `0.1.27` dan daemon memuat konfigurasi saat `open`): `playwright-cli -s="aivis-vqa-$RunId" open <local-url>`. Satu QA run memakai satu session sendiri dan menggunakannya kembali sepanjang run; run paralel dari agent berbeda tidak boleh berbagi nama session, dan profil browser persisten tidak digunakan sebagai default.
4. **Page Discovery** — Baca **accessibility snapshot** terarah (`playwright-cli -s="aivis-vqa-$RunId" snapshot --filename="$QaOutput\snapshot-discovery.yml"` — gunakan **path absolut** di `$QaOutput` karena `--filename` diselesaikan terhadap CWD, bukan `PLAYWRIGHT_MCP_OUTPUT_DIR`) dan pastikan batas sanitasi snapshot pada Bagian 9 dipatuhi sehingga **hanya** element reference (`e*`), semantic role, accessible name terverifikasi, state relevan, dan struktur minimum yang masuk ke context agent.
5. **Targeted Interaction** — Jalankan interaksi menggunakan element reference (`click`, `fill`, `select`, `hover`, `press`) atau accessible role locator. Hindari koordinat mouse sebagai mekanisme default.
6. **Visual Inspection** — Ambil screenshot (`screenshot`) dan/atau ubah ukuran layar (`resize`) **hanya** untuk halaman, komponen, viewport, atau state yang benar-benar relevan dengan perubahan UI. Apabila memakai `--filename`, wajib gunakan path absolut di `$QaOutput` (tanpa `--filename`, file otomatis mengikuti `PLAYWRIGHT_MCP_OUTPUT_DIR`).
7. **Diagnostic Checks** — Pada `@playwright/cli@0.1.27`, subcommand `console` dan `requests` **tidak** memiliki opsi `--filename` dan mengembalikan teks langsung ke **CLI stdout** (tidak otomatis dialihkan ke `PLAYWRIGHT_MCP_OUTPUT_DIR`). Oleh karena itu, tangkap **stdout dan stderr** dari kedua perintah (`requests` dan `console`) melalui wrapper lokal ke file terpisah di `$QaOutput`, jangan baca raw file sebelum redaksi, jalankan **redaksi lokal** terlebih dahulu, dan hentikan dengan **`BLOCKED`** bila wrapper atau redactor belum tersedia/gagal. Jangan pernah membiarkan raw stdout/stderr `requests`, `request <index>`, `console`, maupun artefak recording masuk ke context agent (Bagian 9).
8. **Evidence Collection** — Pastikan seluruh snapshot, screenshot, dan log hasil tangkapan lokal berada di direktori eksternal `$env:TEMP` per Run ID (Bagian 6.2) tanpa menulis artefak ke repository dan tanpa menimpa bukti lama.
9. **Final Report** — Susun laporan terstruktur dengan status `PASS`, `FAIL`, `BLOCKED`, atau `NOT TESTED` lengkap dengan rute, dimensi viewport aktual (`lebar × tinggi`), tema, dan path bukti aktual yang sudah teredaksi.
10. **Session Closure** — Di dalam blok `finally`, tutup **hanya** named session milik run saat ini (`playwright-cli -s="aivis-vqa-$RunId" close`; subcommand `close` tidak memakai `--config`) apabila sesi sudah dibuka, lalu pulihkan nilai `PLAYWRIGHT_MCP_OUTPUT_DIR` dan `PLAYWRIGHT_MCP_CONFIG` sebelumnya (atau hapus bila sebelumnya tidak disetel). **Dilarang** menjalankan `close-all` atau `kill-all` agar tidak memutus session proyek lain.

### Disiplin Efisiensi Konteks

- Jangan mengulang navigasi halaman atau mengambil seluruh DOM mentah ketika informasi tersebut tidak dibutuhkan.
- Gunakan snapshot terarah (mis. scoping ke selector/element reference atau depth terbatas jika didukung versi CLI aktual) agar accessibility tree tidak memenuhi context window.
- Hindari mengambil screenshot setelah setiap aksi kecil; setiap screenshot wajib memiliki tujuan verifikasi yang eksplisit.

---

## 5. Visual QA Coverage

Seluruh verifikasi visual wajib merujuk pada [UI-DESIGN-SYSTEM.md](./UI-DESIGN-SYSTEM.md) dan [UI-IMPLEMENTATION-PLAN.md](./UI-IMPLEMENTATION-PLAN.md), bukan preferensi subjektif agent.

### A. Layout
- Struktur halaman (sidebar/drawer, header, konten utama, panel split).
- Alignment dan kesejajaran grid/kolom.
- Spacing (Balanced Industrial Spacing).
- Horizontal overflow (`scrollWidth <= clientWidth`, kecuali wrapper tabel yang secara eksplisit memakai `overflow-x-auto`).
- Dimensi width dan height (termasuk target sentuh `>= 44 × 44 px` pada layar kecil Web).
- Perilaku sticky/fixed positioning tanpa menutupi elemen aktif atau fokus keyboard.
- Kepatuhan layout responsif lintas viewport relevan.

### B. Typography
- Font family aktual: `Instrument Sans` (UI utama) dan `JetBrains Mono` (metadata teknis, ID, hash, kode).
- Font weight: `500`, `600`, `700` (tanpa fallback ke `400`/`300` pada teks UI).
- Font size sesuai skala `.t-size1`..`.t-size13`.
- Line height, keterbacaan paragraf, dan text wrapping tanpa clipping/truncation yang menghilangkan informasi penting.
- Pemakaian monospace konsisten untuk metadata teknis (Work Order ID, Client UUID, SHA-256 checksum, timestamp teknis).

### C. Visual Design
- **Dark Mode Default** aktif secara bawaan dan **Light Mode** berfungsi penuh saat dipilih pengguna.
- **Color Semantic Tokens:** Primary accent `Deep Industrial Vermilion` terpisah mutlak dari semantic status error, corrosion, warning, atau severity; kontras teks gelap di atas latar warning amber/ochre.
- **Pure Flat + 1px Hairline:** Nol drop shadow dekoratif (`box-shadow`) pada komponen yang sudah diadaptasi.
- **Sharp Industrial Radius:** Sudut terkontrol (`~4–8px`) tanpa `rounded-xl` berlebihan.
- **Iconography Lucide:** Menggunakan `lucide-react` (`16px` / `20px` / `24px`, `strokeWidth` default `2`, tanpa emoji, tanpa pencampuran library ikon lain) sesuai [WEB-FRONTEND-ENGINEERING.md](./WEB-FRONTEND-ENGINEERING.md) Bagian 5.
- **Logo Asset Usage:** Menggunakan PNG resmi (`aivis-logo-symbol.png` / `aivis-logo-horizontal.png`) dengan kepatuhan aturan latar terang/Dark Mode sesuai [UI-DESIGN-SYSTEM.md](./UI-DESIGN-SYSTEM.md) Bagian 11 (tanpa filter/invert, tanpa distorsi rasio).

### D. Interaction States

Mengacu penuh pada **Matriks 14 Interactive & System States** di [UI-IMPLEMENTATION-PLAN.md](./UI-IMPLEMENTATION-PLAN.md) Bagian 5.2 tanpa menciptakan vocabulary status baru:

1. `Default`
2. `Hover` *(khusus Web)*
3. `Focus-visible` *(khusus Web)*
4. `Pressed / Active`
5. `Disabled`
6. `Loading`
7. `Error`
8. `Success`
9. `Warning`
10. `Empty`
11. `Offline` *(pada matriks resmi merupakan state khusus Mobile; pada Web dicatat sebagai `NOT APPLICABLE` atau `NOT TESTED` kecuali diuji sebagai simulasi konektivitas tertentu)*
12. `Synchronizing` *(label status sinkronisasi verbatim: `Syncing`)*
13. `Sync failed` *(label status sinkronisasi verbatim: `Failed`; timeout/503 tidak diasumsikan gagal di server)*
14. `Conflict` *(label status sinkronisasi verbatim: `Conflict`; `Inspection Session Status` tetap `Submitted`)*

*(Catatan Cakupan: Pada matriks resmi `UI-IMPLEMENTATION-PLAN.md` Bagian 5.2, terdapat **14 state lintas platform** — **13 state** berlaku pada Web dan **12 state** berlaku pada Mobile.)*

### E. Accessibility
- Accessible name yang jelas pada tombol, tautan, dan landmark.
- Keyboard navigation penuh (`Tab`, `Shift+Tab`, `Enter`, `Escape`, panah dropdown/menu).
- Focus visibility: `focus-visible` outline `2px` dengan `outline-offset: 2px` terlihat jelas di Dark dan Light Mode.
- Semantic roles (landmark, heading hierarchy, table headers, dialog/alert roles).
- Form labels dan pesan error yang terasosiasi secara programatis.
- Contrast checks (target WCAG AA `>= 4.5:1` teks normal, `>= 5.2:1` Deep Industrial Vermilion vs putih).
- Icon-only button labeling (`aria-label` wajib; ikon dekoratif wajib memakai `aria-hidden="true"`).

### F. Responsive Validation

Wajib menggunakan **7 viewport Web resmi** dari [UI-IMPLEMENTATION-PLAN.md](./UI-IMPLEMENTATION-PLAN.md) Bagian 9.1 — **jangan** membuat daftar breakpoint pengganti:

| # | Target Viewport Web | Breakpoint Acuan | Fokus Pemeriksaan Ringkas |
| :---: | :---: | :---: | :--- |
| 1 | `360px` | `bp360` | Nol horizontal overflow; `.t-size3`+ terbaca (`>= 12px`); sidebar menjadi Sheet drawer + scrim; tabel scroll dalam `overflow-x-auto`. |
| 2 | `400px` | `bp400` | Penskalaan `.t-size1`..`.t-size13` akurat; filter bar wrap rapi; tombol dan form usable. |
| 3 | `575px` | `bp575` | Transisi bersih menjelang `sm`; dialog dan sheet bermargin aman tanpa clipping. |
| 4 | `768px` | `md` | KPI Cards 2 kolom; Action Queue lebar penuh; Evidence Viewer bertumpuk vertikal. |
| 5 | `1024px` | `lg` | Persistent left sidebar aktif; Evidence Viewer mengaktifkan Asymmetric Split `40/60`; Client Header horizontal utuh. |
| 6 | `1440 × 900` | `xl` | Viewport kerja utama; Action Queue tampil di atas fold Staff Dashboard; Data Table dan Evidence Viewer `40/60` proporsional. |
| 7 | `1536px` | `2xl` | Lebar baca paragraf terkontrol; skala `.t-size*` `2xl` tetap seimbang. |

Pemeriksaan harus memprioritaskan viewport yang terdampak langsung oleh perubahan UI; jalankan seluruh 7 viewport hanya untuk perubahan layout global, shell navigasi, atau validasi fase penuh.

#### Kebijakan Tinggi Viewport & Determinisme Dimensi

- Lebar viewport wajib mengikuti matriks 7 target resmi di atas tanpa mengubah atau menambah daftar breakpoint.
- Untuk viewport pada matriks yang hanya menetapkan lebar (`360px`, `400px`, `575px`, `768px`, `1024px`, `1536px`), **tinggi viewport aktual yang dipakai wajib dicatat** (`lebar × tinggi`, mis. `360 × 800` atau `1024 × 768`) pada setiap laporan Visual QA.
- Gunakan tinggi viewport yang sama persis untuk setiap screenshot yang akan dibandingkan satu sama lain.
- Standardisasi dimensi penuh (`lebar × tinggi`) merupakan prasyarat untuk menetapkan *approved screenshot baseline* dan menjalankan visual regression Stage E.
- Jangan mengklaim hasil perbandingan piksel valid apabila tinggi viewport ataupun kondisi environment berbeda.

---

## 6. Evidence and Reporting Standard

### 6.1 Format Laporan Terstruktur

Setiap sesi Visual QA wajib menghasilkan ringkasan terstruktur dengan seluruh kolom berikut:

| Field | Keterangan |
| :--- | :--- |
| **Run ID** | Identitas unik eksekusi pemeriksaan (mis. `vqa-20261218-001`) |
| **Agent** | `Antigravity` / `Kilo Code` / `Codex` |
| **Page** | Route atau halaman lokal yang diperiksa |
| **Viewport** | Lebar × tinggi piksel (mis. `1440 × 900`, `360 × 800`) |
| **Theme** | `Dark` / `Light` |
| **Scenario** | Skenario pemeriksaan yang dijalankan |
| **Result** | `PASS` / `FAIL` / `BLOCKED` / `NOT TESTED` |
| **Finding** | Ringkasan objektif masalah atau konfirmasi hasil |
| **Evidence** | Path aktual file screenshot atau snapshot yang dihasilkan |
| **Console** | Error/warning console yang relevan (atau `None`) |
| **Network** | Request gagal/relevan (status HTTP, endpoint — tanpa token/secret) |
| **Recommendation** | Tindak lanjut teknis yang disarankan |

### 6.2 Kebijakan Output Isolation & Penyimpanan Bukti (Luar Repository — Terverifikasi `@playwright/cli@0.1.27`)

Secara bawaan pada `@playwright/cli@0.1.27`, apabila `outputDir` / `PLAYWRIGHT_MCP_OUTPUT_DIR` tidak disetel, CLI menulis output otomatis ke direktori `.playwright-cli/` di dalam working directory (`cwd`), dan `--config` secara default mencari `.playwright/cli.config.json`. Kedua perilaku tersebut berpotensi menulis ke repository. Berdasarkan verifikasi langsung sumber paket `@playwright/cli@0.1.27` (`README.md` & `coreBundle.js`), diterapkan standar berikut:

1. **Run ID Unik & Folder Temporary Eksternal:** Setiap QA run wajib memiliki `Run ID` unik dan memakai folder temporary di luar repository di bawah `$env:TEMP` pada Windows (`AIVIS-Visual-QA\<RunId>`).
2. **Perilaku Aktual `PLAYWRIGHT_MCP_OUTPUT_DIR`, `--filename`, serta Stdout (`v0.1.27`):**
   - **`outputMode` TIDAK Didukung di `v0.1.27`:** Key `outputMode` tidak tersedia dalam schema konfigurasi maupun kode `@playwright/cli@0.1.27`. **Dilarang** menambahkan field `outputMode` pada konfigurasi versi `0.1.27`.
   - **`PLAYWRIGHT_MCP_OUTPUT_DIR` / `"outputDir"`:** Didukung resmi oleh `0.1.27` untuk mengarahkan **file output bernama otomatis** (snapshot `<auto>` pasca-`open`/aksi serta `screenshot`/`pdf` tanpa `--filename`) ke `$QaOutput`.
   - **Perilaku `--filename` (`snapshot`, `screenshot`):** Nama file eksplisit diselesaikan terhadap **working directory (`cwd`) perintah**, **bukan** terhadap `PLAYWRIGHT_MCP_OUTPUT_DIR`. Oleh karena itu, setiap pemakaian `--filename` wajib memakai **path absolut di luar repository** di dalam `$QaOutput`.
   - **Perilaku `requests` & `console`:** Pada `0.1.27`, subcommand CLI `requests` dan `console` tidak menyediakan opsi `--filename` dan mengembalikan output sebagai teks ke **CLI stdout** (tidak otomatis masuk ke `PLAYWRIGHT_MCP_OUTPUT_DIR`). Sebelum Stage C berjalan, **wrapper lokal dan redactor terverifikasi** wajib disiapkan untuk menangkap **stdout dan stderr** kedua command ke file terpisah di `$QaOutput`, melarang pembacaan raw file sebelum redaksi, dan hanya mengembalikan ringkasan teredaksi ke context agent (**`BLOCKED`** bila wrapper/redactor belum tersedia atau gagal). Sekadar mengalihkan output ke file **tidak** membuat Stage C siap.
3. **Audit Konfigurasi Pra-Run, Scope `PLAYWRIGHT_MCP_CONFIG`, & Prosedur PowerShell (Tahap Runtime Pasca-Otorisasi Stage C):**
   - **`PLAYWRIGHT_MCP_CONFIG` vs `--config`:** `PLAYWRIGHT_MCP_CONFIG` didukung resmi oleh `0.1.27` dan dibaca saat subcommand **`open`** memulai daemon sesi (`resolveCLIConfigForCLI`: prioritas `--config` pada `open` > `PLAYWRIGHT_MCP_CONFIG` > `.playwright/cli.config.json` > `~/.playwright/cli.config.json`; environment variable menimpa file konfigurasi). Subcommand `snapshot`, `requests`, `console`, `screenshot`, dan `close` terhubung ke daemon yang sudah berjalan dan **tidak** menerima flag `--config`.
   - **Prosedur Audit Ketiga Lokasi Konfigurasi (Wajib Sebelum Menimpa Env atau `open`):**
     1. **Temukan semua lokasi:** global (`$HOME\.playwright\cli.config.json`), workspace (`<repo>\.playwright\cli.config.json`), dan path yang sudah ditunjuk oleh `$env:PLAYWRIGHT_MCP_CONFIG` bila sebelumnya disetel. Jangan hanya memeriksa workspace dan jangan mengasumsikan file global tidak ada.
     2. **Tentukan format konfigurasi:** Pastikan setiap file yang ditemukan adalah JSON object yang dapat dibaca dan diparse dengan aman (jangan menganggap format lain aman).
     3. **Periksa setting recording tanpa menampilkan nilai sensitif:** Periksa keberadaan key `browser.contextOptions.recordVideo` (session video recording) dan `browser.contextOptions.recordHar` (HAR/network recording) tanpa mencetak isi file/secret. Apabila ditemukan key schema-only `saveVideo`, tandai untuk **pemeriksaan manual** (jangan otomatis menyimpulkan perekaman aktif).
     4. **Fail-closed:** Jika path `PLAYWRIGHT_MCP_CONFIG` sebelumnya tidak dapat dibaca/diparse, format tidak dikenali, ditemukan `recordVideo`/`recordHar` tanpa persetujuan eksplisit, atau pemeriksaan otomatis tidak dapat dilakukan dengan aman, **hentikan dengan `BLOCKED`** (wajib pemeriksaan manual) dan jangan memulai browser. Jangan pernah menimpa `$env:PLAYWRIGHT_MCP_CONFIG` sebelum file yang ditunjuknya selesai diperiksa.
   - File konfigurasi eksternal (mis. `$QaConfig = Join-Path $QaOutput "playwright-cli.config.json"` berisi `outputDir` yang mengarah ke `$QaOutput`, tanpa `outputMode` dan tanpa `saveVideo`) hanya boleh dibuat saat runtime di `$QaOutput`, **bukan** di repository. Jangan mengandalkan `PLAYWRIGHT_MCP_SAVE_TRACE` atau `PLAYWRIGHT_MCP_SAVE_VIDEO` karena keduanya **tidak didukung** oleh `0.1.27`.

```powershell
# 1) Simpan environment sebelumnya SEBELUM audit/perubahan apa pun (jangan timpa dulu!)
$PrevOutputDir = $env:PLAYWRIGHT_MCP_OUTPUT_DIR
$PrevConfig = $env:PLAYWRIGHT_MCP_CONFIG

# 2) Audit ketiga lokasi konfigurasi (global, workspace, dan env PLAYWRIGHT_MCP_CONFIG)
$ConfigCandidates = @(
    (Join-Path $HOME ".playwright\cli.config.json"),
    ".playwright\cli.config.json"
)
if (-not [string]::IsNullOrWhiteSpace($PrevConfig)) {
    $ConfigCandidates += $PrevConfig
    if (-not (Test-Path -LiteralPath $PrevConfig -PathType Leaf)) {
        throw "BLOCKED: PLAYWRIGHT_MCP_CONFIG sebelumnya menunjuk path yang tidak dapat diakses/tidak ada; pemeriksaan manual wajib."
    }
}

foreach ($CfgPath in ($ConfigCandidates | Select-Object -Unique)) {
    if (Test-Path -LiteralPath $CfgPath -PathType Leaf) {
        try {
            $Cfg = Get-Content -LiteralPath $CfgPath -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
        } catch {
            throw "BLOCKED: format konfigurasi '$CfgPath' tidak dapat diparse sebagai JSON secara aman; pemeriksaan manual wajib."
        }
        $Ctx = $Cfg.browser.contextOptions
        if ($null -ne $Ctx -and ($Ctx.PSObject.Properties.Name -contains "recordVideo" -or $Ctx.PSObject.Properties.Name -contains "recordHar")) {
            throw "BLOCKED: ditemukan recordVideo atau recordHar pada '$CfgPath' tanpa persetujuan eksplisit."
        }
        if ($Cfg.PSObject.Properties.Name -contains "saveVideo") {
            throw "BLOCKED: ditemukan key schema-only 'saveVideo' pada '$CfgPath'; diperlukan pemeriksaan manual (bukan bukti otomatis recording aktif)."
        }
    }
}

# 3) Buat Run ID unik & cek tabrakan direktori (TANPA -Force; jangan timpa bukti lama!)
$RunId = "vqa-{0}-{1}" -f (Get-Date -Format "yyyyMMdd-HHmmss"), ([guid]::NewGuid().ToString("N").Substring(0, 8))
$QaOutput = Join-Path $env:TEMP "AIVIS-Visual-QA\$RunId"
$QaConfig = Join-Path $QaOutput "playwright-cli.config.json"

if (Test-Path -LiteralPath $QaOutput) {
    throw "BLOCKED: direktori evidence '$QaOutput' sudah ada; dilarang menggunakan ulang atau menimpa bukti lama."
}
New-Item -ItemType Directory -Path $QaOutput -ErrorAction Stop | Out-Null
# Saat runtime (hanya setelah Stage C diizinkan), tulis {"outputDir": "<escaped $QaOutput>"} ke $QaConfig (TANPA outputMode / saveVideo)

$SessionOpened = $false
try {
    try {
        $env:PLAYWRIGHT_MCP_OUTPUT_DIR = $QaOutput
        $env:PLAYWRIGHT_MCP_CONFIG = $QaConfig

        # Contoh urutan runtime v0.1.27 (hanya dijalankan setelah wrapper & redactor terverifikasi di tahap berizin):
        # & playwright-cli -s="aivis-vqa-$RunId" open "http://127.0.0.1:8000/"
        # $SessionOpened = $true
        # & playwright-cli -s="aivis-vqa-$RunId" snapshot --filename="$QaOutput\snapshot-discovery.yml"
        # & playwright-cli -s="aivis-vqa-$RunId" screenshot --filename="$QaOutput\evidence-desktop.png"
        #
        # Tangkap stdout DAN stderr kedua command ke file terpisah di $QaOutput (jangan tampilkan raw output / jangan baca sebelum redaksi!):
        # $ReqOut = Join-Path $QaOutput "requests-raw.stdout.log"; $ReqErr = Join-Path $QaOutput "requests-raw.stderr.log"
        # $ConOut = Join-Path $QaOutput "console-raw.stdout.log";  $ConErr = Join-Path $QaOutput "console-raw.stderr.log"
        # & playwright-cli -s="aivis-vqa-$RunId" requests 1> $ReqOut 2> $ReqErr
        # & playwright-cli -s="aivis-vqa-$RunId" console  1> $ConOut 2> $ConErr
        # Jalankan redactor lokal (bila belum tersedia/gagal -> throw "BLOCKED"); hanya ringkasan teredaksi yang boleh masuk ke context agent.
    }
    finally {
        if ($SessionOpened) {
            & playwright-cli -s="aivis-vqa-$RunId" close
        }
    }
}
finally {
    if ($null -ne $PrevOutputDir) { $env:PLAYWRIGHT_MCP_OUTPUT_DIR = $PrevOutputDir } else { Remove-Item Env:PLAYWRIGHT_MCP_OUTPUT_DIR -ErrorAction SilentlyContinue }
    if ($null -ne $PrevConfig) { $env:PLAYWRIGHT_MCP_CONFIG = $PrevConfig } else { Remove-Item Env:PLAYWRIGHT_MCP_CONFIG -ErrorAction SilentlyContinue }
}
```

*(Catatan: Contoh di atas merupakan prosedur operasional untuk tahap runtime setelah Stage B selesai dan Stage C diizinkan. Wrapper dan redactor harus disiapkan serta diverifikasi pada tahap berizin — jangan membuat folder, wrapper, file konfigurasi runtime, maupun menjalankan browser pada tahap dokumentasi ini.)*

4. **Lingkup Session & Cleanup Environment:** Gunakan pola **nested `try/finally`**: `finally` bagian dalam mencoba menutup **hanya** named session milik Run ID saat ini (`$SessionOpened` guard; `close`, jangan pernah `close-all`/`kill-all`), sedangkan `finally` bagian luar selalu memulihkan `PLAYWRIGHT_MCP_OUTPUT_DIR` dan `PLAYWRIGHT_MCP_CONFIG` sebelumnya sekalipun operasi `close` menghasilkan terminating error. Jangan menghapus folder output bukti `$QaOutput` secara otomatis setelah pemeriksaan selesai agar bukti tetap dapat ditinjau.
5. **Custom Filename:** Apabila memakai `--filename` pada `snapshot`, `screenshot`, atau `pdf`, wajib gunakan path absolut di dalam `$QaOutput` (luar repository) karena nilai relatif diselesaikan terhadap `cwd`.
6. **Larangan Asumsi `.gitignore` & Penyimpanan In-Repo:** File root [.gitignore](../../.gitignore) saat ini **belum** memuat pola ignore untuk artefak Playwright/Visual QA (`.playwright-cli/`, `.playwright/`, `playwright-report/`, `test-results/`). Jangan menganggap `.gitignore` sudah melindungi artefak Playwright, jangan menambahkan pola `.gitignore` secara sepihak, dan jangan menyimpan evidence ke dalam repository tanpa persetujuan terpisah. Jangan menimpa atau menghapus artefak bukti milik pengguna.
7. **Klasifikasi Mekanisme Recording & Artifact Safety (`Default Off` — Terverifikasi `v0.1.27`):** Pada `@playwright/cli@0.1.27`, keempat mekanisme berikut **berbeda** dan tidak boleh dicampuradukkan:
   - **Trace recording:** `tracing-start` / `tracing-stop` (dapat merekam DOM snapshots, screenshots, aktivitas network, request/response, console logs).
   - **Session video recording:** `video-start` / `video-stop` dan `browser.contextOptions.recordVideo` (yang langsung mengaktifkan perekaman video konteks browser). Key schema `"saveVideo"` (bertipe `"size"`) bersifat **schema-only** — belum terhubung ke `configFromCLIOptions` pada build `0.1.27`, sehingga **bukan** mekanisme yang terbukti mengaktifkan perekaman dan tidak boleh dijadikan satu-satunya indikator recording aktif; tetap hindari memasukkannya ke config runtime dan lakukan pemeriksaan manual bila ditemukan pada config lama.
   - **HAR / Network recording:** `browser.contextOptions.recordHar` — perlakukan HAR sebagai **artefak network sensitif** (bukan video).
   - **User Interaction Recording / Code Generation:** `recording-start` / `recording-stop` — merekam tindakan pengguna di browser untuk menghasilkan kode Playwright (**bukan** perekaman video sesi); dilarang dijalankan tanpa izin eksplisit karena dapat menangkap tindakan atau input pengguna yang kemudian muncul pada kode hasil generasi.
   - Seluruh kategori di atas **nonaktif secara default (`Default Off`)**, dilarang diaktifkan tanpa persetujuan eksplisit pengguna (dan mutlak dilarang pada sesi dengan data klien, Original Evidence, credential nyata, atau rahasia). Setiap artefak yang diotorisasi wajib disimpan hanya di `$QaOutput` (tanpa auto-delete), dilarang disimpan ke repository jika memuat data sensitif, serta dilarang dibuka/ditampilkan/dikirim mentah ke context agent sebelum sanitasi aman (`BLOCKED` bila berpotensi memuat data sensitif tanpa sanitasi).

### 6.3 Batas Klaim Validasi

- **Jangan mengklaim visual compliance hanya berdasarkan accessibility snapshot.** Penilaian layout, kontras visual, tipografi, border `1px`, tema Dark/Light, dan rendering logo membutuhkan bukti visual (screenshot) yang relevan.
- **Jangan mengklaim accessibility audit penuh hanya dari inspeksi snapshot.** Snapshot membantu memeriksa role, nama aksesibel, dan struktur dasar, tetapi tidak menggantikan pengujian keyboard traversal menyeluruh, perhitungan kontras terukur, dan audit screen reader/axe-core.

---

## 7. Visual Regression Strategy

Penerapan visual regression dilakukan bertahap dan terkendali:

1. **Tahap 1 — Targeted Screenshot Evidence:** Pengambilan screenshot terarah untuk review visual oleh manusia dan dokumentasi perubahan UI.
2. **Tahap 2 — Approved Screenshot Baseline:** Penetapan sekumpulan screenshot rujukan resmi setelah halaman/komponen dinyatakan lulus review manusia.
3. **Tahap 3 — Automated Screenshot Comparison:** Setelah dependency `@playwright/test` disetujui secara terpisah, jalankan perbandingan visual otomatis menggunakan `toHaveScreenshot()` lintas viewport dan tema yang ditetapkan.
4. **Tahap 4 — Human-Reviewed Baseline Updates:** Setiap visual diff wajib ditinjau oleh manusia sebelum baseline diperbarui.

### Aturan Ketat Baseline & Determinisme

- **Larangan Auto-Accept:** Jangan pernah memperbarui atau menerima screenshot terbaru sebagai baseline secara otomatis tanpa peninjauan manusia.
- **Konsistensi Environment:** Perbandingan visual hanya valid bila dijalankan pada kombinasi **OS, browser, versi browser, font terpasang/termuat, dimensi penuh viewport (`lebar × tinggi` terstandardisasi), locale, theme (`Dark`/`Light`), dan synthetic fixture data** yang konsisten. Jangan mengklaim perbandingan piksel valid apabila tinggi viewport atau environment berbeda.
- **Interpretasi Diff:** Perbedaan piksel (mis. antialiasing font atau timestamp dinamis) **tidak selalu** menandakan regresi fungsional; sebaliknya, nol perbedaan piksel pada satu halaman statis **tidak** menjamin tidak ada regresi fungsional atau aksesibilitas.

---

## 8. Windows Compatibility and Tooling Constraints

### 8.1 Konteks Lingkungan AIVIS Sentinel

- **OS & Shell:** Windows 11 (`10.0.22621`) dengan Windows PowerShell (`5.1.22621.4249`).
- **Karakter `&` pada Workspace Path:** Lokasi workspace saat ini (`D:/Dekstop/tugas kuliah/Web & Mobile Lanjutan/AIVIS Sentinel`) mengandung karakter `&`.
- **Temuan Phase 0, Stage B (`2026-12-18`), & Stage C Live Run (`2026-12-19`):** Audit Phase 0 mencatat potensi kendala `.cmd`/`.bat` shim pada path yang mengandung `&`. Pada verifikasi Stage B terhadap instalasi global `@playwright/cli@0.1.27` (`C:\nvm4w\nodejs\playwright-cli.ps1` dan `.cmd`), pemanggilan `--version` dan `open --help` berhasil dengan exit `0`. Pada clean run Stage C (`vqa-20261219-192901-069d3cba`), pemanggilan live sesi headless (`open`, `resize`, `snapshot`, `screenshot`, `close`) serta real wrapper `Invoke-PlaywrightDiagnostics.ps1` (`requests` dan `console`) melalui `playwright-cli.ps1` lulus tanpa hang dan tanpa error (`PASS`). Untuk PHP built-in server langsung dengan path berspasi dan `&`, percobaan pertama (`vqa-20261219-192741-3cdd21ff`) gagal karena pemisahan argumen path absolut pada `Start-Process` dan `cwd` non-`public`; clean run berhasil memakai `WorkingDirectory=aivis-web\public` dengan path relatif bebas spasi menuju `server.php`.

### 8.2 Aturan Wajib Eksekusi di Windows

Sebelum dan saat tahap setup/eksekusi Playwright CLI disetujui kelak:

1. Periksa versi runtime Node.js: `node --version` (wajib `>= 20`).
2. Periksa ketersediaan perintah melalui PowerShell (mis. `Get-Command playwright-cli`).
3. Periksa daftar perintah resmi versi terpasang melalui `playwright-cli --help`.
4. Uji pemanggilan `playwright-cli` langsung dari workspace saat ini ketika tahap setup disetujui.
5. Selalu kutip (`"..."` atau `'...'`) path file dan argumen yang mengandung spasi atau karakter khusus dengan benar.
6. **Dilarang menggunakan `Invoke-Expression`** sebagai workaround pemanggilan perintah atau escaping path.

### 8.3 Penanganan Blocker Shim

- Apabila `playwright-cli` mengalami kegagalan pemanggilan `.cmd`/`.bat` shim akibat karakter `&` pada path workspace, **laporkan segera sebagai tooling blocker** (`BLOCKED`).
- **Dilarang** memindahkan, menyalin, atau mengganti nama direktori workspace.
- Alternatif seperti *temporary drive mapping* (mis. `subst`) hanya boleh dievaluasi pada tahap setup terpisah setelah mendapat persetujuan eksplisit pengguna.

---

## 9. Security, Privacy, and Test Data Policy `[Non-Negotiable]`

Seluruh ketentuan berikut bersifat wajib dan selaras dengan [ADR-001](../07-decisions/ADR-001-kilo-gateway-free-router-policy.md), [EVIDENCE-STORAGE.md](../02-architecture/EVIDENCE-STORAGE.md), dan [SECURITY-AND-PRIVACY.md](../04-quality/SECURITY-AND-PRIVACY.md):

1. **Localhost Only by Default:** Browser automation secara default hanya boleh menargetkan local development URL (`localhost` atau `127.0.0.1`).
2. **Larangan Production/Client Automation:** Dilarang menjalankan otomasi browser terhadap lingkungan production, staging berdata klien, atau sistem eksternal milik klien tanpa otorisasi tertulis yang eksplisit.
3. **Test Account & Synthetic Fixture:** Gunakan semata-mata akun uji lokal dan data fixture sintetis/publik/non-sensitif.
4. **Larangan Original Evidence Klien:** Dilarang menggunakan Original Evidence milik klien maupun data rahasia industri sebagai materi uji tampilan atau tangkapan layar.
5. **Screenshot Hygiene:** Screenshot dan log tidak boleh memuat credential, API key, bearer token, session cookie, isi `.env`, secret, PII klien/staf nyata, maupun informasi sensitif apa pun.
6. **Larangan Aksi Mutasi Data Persisten:** Dilarang mengeksekusi aksi *Delete*, *Submit*, *Send*, *Approve*, *Finalize*, atau aksi bisnis yang mengubah data persisten, kecuali pengguna secara eksplisit mengizinkan dan isolasi lingkungan uji lokal telah terverifikasi.
7. **Larangan Commit Storage State / Cookies:** Dilarang menyimpan file `storageState`, cookie export, atau token autentikasi browser ke dalam repository.
8. **Tanpa Persistent Browser Profile Default:** Jangan menyimpan profil browser persisten secara default agar sesi uji tetap terisolasi dan tidak mewarisi sesi terautentikasi lain.
9. **Larangan Bypass Kontrol Keamanan:** Dilarang menggunakan otomasi browser untuk melewati CAPTCHA, OTP, MFA/2FA, rate limit, atau kontrol akses keamanan lainnya.
10. **Larangan Kirim Data Sensitif ke Provider AI:** Dilarang mengirim Original Evidence klien, screenshot yang memuat data rahasia/PII, credential, atau dump database ke provider/model AI mana pun (termasuk model multimodal).
11. **Outbound Network, Snapshot Sanitization & CLI Output Safety:**
    - Menjalankan aplikasi pada `localhost` / `127.0.0.1` **tidak otomatis menjamin** seluruh request browser tetap lokal (halaman Web tetap dapat memicu permintaan ke CDN, analytics, telemetry, external API, layanan pembayaran, atau layanan pihak ketiga).
    - Gunakan synthetic fixture dan mock/stub untuk external API, email, payment, analytics, serta layanan pihak ketiga yang tidak diperlukan dalam QA.
    - Jangan pernah mengirim data uji ke production API atau layanan operasional eksternal.
    - **Batas Sanitasi Accessibility Snapshot (Menjaga Workflow Element Reference):** Workflow `snapshot` dan element reference (`e*`) tetap dipertahankan sebagai mekanisme interaksi utama, namun hanya data berikut yang boleh masuk ke context agent setelah sanitasi:
      - *Boleh masuk setelah sanitasi:* element reference (`e*`) yang diperlukan untuk interaksi, semantic role, accessible name yang sudah diperiksa, state relevan (`checked`, `disabled`, `focused`, dll.), dan struktur snapshot minimum yang dibutuhkan untuk memahami halaman.
      - *Wajib disanitasi atau dikeluarkan:* form values dan user-entered data; PII, client identifier, secret, token, cookie, dan credential; URL query sensitif serta dynamic path identifier; teks atau atribut halaman yang berpotensi memuat data rahasia; serta raw network/console payload dan response body.
    - **Network & Console Inspection (Stdout/Stderr Capture ke `$QaOutput` + Redaksi Lokal):** Pahami perbedaan `playwright-cli requests` (daftar network request; URL tetap dapat membawa query parameter atau path identifier sensitif sehingga **tidak** otomatis aman) dan `playwright-cli request <index>` (detail request yang dapat mencakup header, cookie, token, maupun payload). Pada `@playwright/cli@0.1.27`, subcommand `requests` dan `console` tidak memiliki `--filename` dan menulis langsung ke stdout; karena itu tangkap **stdout dan stderr** keduanya secara lokal ke file terpisah di `$QaOutput` (jangan tampilkan raw output di terminal, jangan baca raw file sebelum redaksi), jalankan **redaksi lokal** sebelum hasilnya diberikan kepada agent, dan tampilkan hanya ringkasan aman yang dibutuhkan untuk QA: **HTTP method, endpoint yang sudah disanitasi (termasuk scrubbing identifier dinamis pada path bila dapat mengidentifikasi individu, akun, atau data bisnis), dan HTTP status**. Bila wrapper atau redactor tidak tersedia atau gagal, hentikan dengan **`BLOCKED`**.
    - **Larangan Data Sensitif & Raw Network/Trace:** Jangan menampilkan raw `requests`, raw `request <index>`, raw `console`, raw trace, header, cookie, `Authorization`, bearer token, signed URL, query parameter sensitif, PII, maupun request/response body ke context agent atau laporan.
    - **Kontrol Utama vs Fitur Tambahan (`PLAYWRIGHT_MCP_REDACT_URL_PARAMS` — Terverifikasi `v0.1.27`):** **Redaksi lokal dan prinsip *data minimization* merupakan kontrol keamanan utama.** Environment variable `PLAYWRIGHT_MCP_REDACT_URL_PARAMS` (serta key konfigurasi `redactUrlParams`) terverifikasi tersedia pada `@playwright/cli@0.1.27`, namun dokumentasi resmi paket (`README.md` L898) secara eksplisit menyatakan bahwa fitur tersebut *"a convenience, not a security feature"*. Statusnya adalah fitur tambahan yang **tidak** menggantikan redaksi lokal, **tidak** menjamin penghapusan seluruh informasi sensitif (seperti path identifier dinamis, header, cookie, atau isi console), dan **tidak boleh** dijadikan dasar untuk mengizinkan raw network output masuk ke context agent.
    - **Minimalisasi `request <index>` & Stop Condition:** Hindari `playwright-cli request <index>` apabila detail mentah tidak dibutuhkan; bila tetap dibutuhkan, hasilnya wajib melewati tangkapan file lokal (stdout + stderr) di `$QaOutput` dan redaksi lokal terlebih dahulu. Apabila redaksi aman sebelum masuk ke context agent tidak dapat dijamin, atau terdapat outbound request sensitif ke layanan eksternal yang keamanannya tidak dapat diverifikasi, **hentikan pemeriksaan dan laporkan `BLOCKED`**.
    - Jangan melakukan network interception atau pemblokiran API secara sepihak apabila hal tersebut dapat mengubah perilaku aplikasi di luar scope pengujian yang disepakati.
12. **Trace, Video, HAR & Interaction Recording Safety (`Default Off` — Terverifikasi `v0.1.27`):**
    - Pisahkan empat mekanisme berbeda pada `@playwright/cli@0.1.27` (jangan mencampuradukkan istilah):
      - **Trace recording:** `tracing-start` / `tracing-stop` (merekam DOM snapshots, screenshots, network, request/response, console logs).
      - **Session video recording:** `video-start` / `video-stop` dan `browser.contextOptions.recordVideo` (mengaktifkan perekaman video konteks browser). Key schema `"saveVideo"` (bertipe `"size"`) bersifat **schema-only** / belum terhubung ke `configFromCLIOptions` pada build `0.1.27`, sehingga tidak terbukti mengaktifkan perekaman melalui CLI dan bukan satu-satunya indikator recording aktif; tetap hindari menambahkannya ke konfigurasi runtime dan tandai untuk pemeriksaan manual jika ditemukan pada config lama.
      - **HAR / Network recording:** `browser.contextOptions.recordHar` — perlakukan HAR sebagai **artefak network sensitif**, bukan video.
      - **User Interaction Recording / Code Generation:** `recording-start` / `recording-stop` — merekam tindakan pengguna di browser untuk menghasilkan kode Playwright (**bukan** perekaman video sesi); dilarang dijalankan tanpa persetujuan eksplisit karena dapat menangkap tindakan atau input pengguna yang kemudian muncul dalam kode hasil generasi.
    - Environment variable `PLAYWRIGHT_MCP_SAVE_TRACE` dan `PLAYWRIGHT_MCP_SAVE_VIDEO` **tidak didukung** pada `@playwright/cli@0.1.27`; jangan menjadikannya kontrol keamanan.
    - Sebelum menimpa env atau memulai `open`, wajib audit ketiga lokasi konfigurasi (`$HOME\.playwright\cli.config.json`, workspace `.playwright\cli.config.json`, dan path `$env:PLAYWRIGHT_MCP_CONFIG` bila sebelumnya disetel) secara aman tanpa mencetak nilai sensitif (**`BLOCKED`** bila format/konfigurasi tidak dapat diperiksa aman, ditemukan `recordVideo`/`recordHar` tanpa izin, atau `saveVideo` memerlukan pemeriksaan manual). Jangan menjalankan `tracing-start`, `video-start`, maupun `recording-start` tanpa persetujuan eksplisit pengguna.
    - Dilarang mengaktifkan mekanisme recording mana pun pada sesi yang bersinggungan dengan data klien, Original Evidence, credential nyata, atau informasi rahasia.
    - Perlakukan setiap file trace, video, HAR, maupun hasil generasi kode interaksi sebagai **artefak sensitif** walaupun berada di direktori temporary eksternal per Run ID (`$QaOutput` di `$env:TEMP`), dan dilarang menyimpan artefak sensitif ke repository.
    - Dilarang membuka, menampilkan, atau mengirim artefak mentah ke context agent sebelum dipastikan aman melalui sanitasi; apabila berpotensi memuat data sensitif tanpa proses sanitasi yang aman, hentikan pemeriksaan terkait dan laporkan **`BLOCKED`**.

---

## 10. Tool Status and Adoption Roadmap

### 10.1 Status Komponen & Kesiapan Aktual (`2026-12-19` — A.1–A.5: `PASS`; Public Route `/`: `PASS`; Tier 1 Guest-only: `PASS — 5/5`; Tier 2/Tier 3: `NOT TESTED / NOT AUTHORIZED`)

> **Catatan Stage B:** **Stage B: `FORMALLY CLOSED — USER APPROVED (2026-12-19)`**. **Stage B Technical Verification: `PASS`** dan **Stage B.1 Independent Review: `PASS`** berdasarkan evidence register Antigravity, Kilo Code, OpenAI Codex, serta independent review dokumentasi Stage B.1.
>
> **Catatan Stage C:** **Public route (`GET /`): `PASS`** (`vqa-20261219-192901-069d3cba`). **Tier 1 guest-only protected route checks: `PASS — 5/5`** (`vqa-20261219-195028-37f03e26` — memverifikasi halaman guest dan redirect `302 → /login`, **bukan** akses dashboard/profile terautentikasi). **Tier 2 authenticated routes** dan **Tier 3 mutation-sensitive routes** tetap **`NOT TESTED / NOT AUTHORIZED`** (memerlukan persetujuan terpisah); **API routes (`/api/*`)** berstatus **`NOT IMPLEMENTED`** (`routes/api.php` tidak ada menurut audit statis).
> - **A.2 Local Development Server:** Readiness awal (`vqa-server-20261219-133901-1acc1827`, `php artisan serve`, `38` manifest assets `0` missing), public-route clean run (`vqa-20261219-192901-069d3cba`, direct PHP built-in server `127.0.0.1:8000`, PID `14584`), dan Tier 1 run (`vqa-20261219-195028-37f03e26`, PID `15464`) sama-sama **`PASS`**. Seluruh server pengujian telah **`STOPPED`** dan diverifikasi; port `8000` memiliki `0` listener pasca-cleanup.
> - **A.3 Runtime Isolation & Public-Route Scope:** **`PASS — scope-limited public route / only`** (runtime isolation terverifikasi via `SESSION_DRIVER=array`, `DB_CONNECTION=sqlite`, `DB_DATABASE=:memory:`, `CACHE_STORE=array`, `MAIL_MAILER=array`, `QUEUE_CONNECTION=sync`, `APP_DEBUG=false`, `LOG_CHANNEL=stderr`, `DATABASE_URL` tidak dikonfigurasi, dan `APP_CONFIG_CACHE` di luar repo). Tidak ada akun uji, login, migration, seeding, atau tulis DB persisten yang diotorisasi maupun dijalankan.
> - **A.4 Local Wrapper & Redactor (`tools/aivis-visual-qa/`):** Synthetic suite **`60/60 PASS`** (`T01`–`T34`, `sentinelMatches=0`, Run ID `vqa-redactor-test-20261219-192223-1acc695c`, `browserExecuted=false`; dilaporkan Antigravity). **A.4 live CLI integration: `PASS`** terhadap `@playwright/cli@0.1.27` nyata pada public-route run `vqa-20261219-192901-069d3cba` dan Tier 1 run `vqa-20261219-195028-37f03e26` (kedua command `requests` dan `console` exit `0`, normal EOF, `AivisVqaCaptureGate.Evaluate` ready sebelum redactor berjalan, `redaction: PASS`, `VERIFIED_0_1_27`). Riwayat baseline awal `14/14` (`v1.15`) dan `21/21` (`v1.16`) dipertahankan utuh di changelog.
> - **A.5 Outbound Network & Privacy:** Audit statis `PASS (static non-secret)`; loopback audit runtime pada public-route clean run (`16/16` port `8000`) dan Tier 1 run (`125/125` port `8000`, `0` external, `0` other port, `0` non-HTTP, `0` mutation methods, `0` unexpected paths). Hasil ini membuktikan request yang teramati pada run tersebut saja — **bukan** jaminan universal bahwa semua halaman atau sesi AIVIS mendatang bebas dari external request.

| Item | Status |
| :--- | :--- |
| Strategy document (`docs/03-engineering/VISUAL-QA-AND-BROWSER-AUTOMATION.md`) | `Draft / Proposed — Stage B FORMALLY CLOSED — USER APPROVED (2026-12-19); A.1–A.5 PASS; Stage C Public Route (/) PASS; Tier 1 Guest-only PASS (5/5); Tier 2/Tier 3 NOT TESTED / NOT AUTHORIZED; API NOT IMPLEMENTED` |
| Shared AIVIS skill (`.agents/skills/aivis-visual-qa/SKILL.md`) | `Stage B FORMALLY CLOSED — USER APPROVED (2026-12-19)` *(tidak diubah pada sync v1.18–v1.19)* |
| Playwright CLI (`@playwright/cli@0.1.27`) | `Installed and Verified` |
| Browser binaries | `Verified Present (chromium-1259, chromium_headless_shell-1259, ffmpeg-1013, winldd-1007)` |
| Windows CLI invocation | `--version`, `--help`, `open --help`, serta live headless session (`open`, `goto`, `resize`, `snapshot`, `screenshot`, `requests`, `console`, `close`) pada path `&`: `PASS` |
| Antigravity skill discovery | `PASS` |
| Kilo Code skill invocation | `PASS` |
| Codex skill discovery | `PASS` |
| Codex VS Code Extension invocation UI (observasi pengguna) | `@aivis-visual-qa` ditemukan melalui pemilih `@` pada lingkungan pengguna *(bukan klaim sintaks universal untuk semua versi Codex CLI/IDE Extension)* |
| Codex behavioral verification | `PASS` |
| Codex internal loader provenance | `NOT OBSERVABLE` |
| Stage C authorization (public route `/` & Tier 1 guest-only) | `AUTHORIZED BY USER (2026-12-19)` *(Tier 2 & Tier 3 tetap `NOT AUTHORIZED`)* |
| Stage C A.1 Toolchain & Tahap B Config Audit | `PASS` *(tidak ada `cli.config.json` global/workspace maupun env `PLAYWRIGHT_MCP_CONFIG` aktif; recording off)* |
| Stage C A.2 Local Development Server | `PASS` *(readiness run `vqa-server-20261219-133901-1acc1827`, clean run `vqa-20261219-192901-069d3cba` PID `14584`, Tier 1 run `vqa-20261219-195028-37f03e26` PID `15464`; bind `127.0.0.1:8000`; seluruh server saat ini **`STOPPED`**, port `8000` `0` listeners)* |
| Stage C A.3 Runtime Isolation & Public-Route Scope | `PASS — scope-limited public route / only` *(isolated in-memory/array runtime verified; tanpa akun uji/login/DB write untuk protected routes)* |
| Stage C A.4 Local Wrapper & Redactor (synthetic) | `PASS` *(`60/60 PASS`, `T01`–`T34`, `sentinelMatches=0`, Run ID `vqa-redactor-test-20261219-192223-1acc695c`, `browserExecuted=false`; dilaporkan Antigravity; riwayat `14/14` di `v1.15` & `21/21` di `v1.16`)* |
| Stage C A.4 Live CLI Integration | `PASS` *(public-route `vqa-20261219-192901-069d3cba` & Tier 1 `vqa-20261219-195028-37f03e26`, `@playwright/cli@0.1.27`, `requests` & `console` wrapper exit `0`, `redaction: PASS`, `VERIFIED_0_1_27`, normal EOF, gate ready sebelum redactor)* |
| Stage C A.5 Outbound Network & Privacy | `PASS (static non-secret)` + loopback audit public route `16/16` & Tier 1 `125/125` port `8000` (`0` external; terbatas pada run yang diamati) |
| Public page smoke test (`GET /`) | `PASS` *(Run ID `vqa-20261219-192901-069d3cba`, HTTP `200`, `1440 × 900`, `0` page errors)* |
| Stage C — Tier 1 Guest-only Protected Route Smoke Test | `PASS — 5/5 approved GET routes` *(Run ID `vqa-20261219-195028-37f03e26`: `/login` `200`, `/forgot-password` `200`, `/dashboard` `302 → /login`, `/settings/profile` `302 → /login`, `/two-factor-challenge` `302 → /login`; zero forms/mutations)* |
| Tier 2 Authenticated Routes | `NOT TESTED — NOT AUTHORIZED` *(memerlukan persetujuan terpisah, isolated temp SQLite DB & persistent session, serta synthetic verified user)* |
| Tier 3 Mutation-sensitive Routes | `NOT TESTED — NOT AUTHORIZED` *(login/logout POST, profile update/delete, password update/reset, email verification mutation, 2FA mutation, QR/TOTP secret/recovery-code endpoints)* |
| API Routes (`/api/*`) | `NOT IMPLEMENTED` *(`routes/api.php` tidak ditemukan pada audit statis)* |
| Chrome DevTools MCP | `Optional / Pending Approval` |
| Playwright Test dependency (`@playwright/test`) | `Pending Dependency Approval` |
| Visual regression baseline | `Pending Implementation` |

### 10.1A Stage C Execution Record & Historical Runs

#### Riwayat Eksekusi Smoke Test (Historis Dipertahankan Utuh)

| Tahap / Run | Run ID | Status | Ringkasan |
| :--- | :--- | :---: | :--- |
| **Initial Public-Route Smoke Test** | *(riwayat awal)* | `BLOCKED` | Terblokir akibat dua cacat integrasi live awal pada wrapper/redactor (hang pada pembacaan pipe daemon dan penolakan leading frame `### Result`). Dipertahankan sebagai bukti historis; tidak ditulis ulang menjadi `PASS`. |
| **First Live Re-test Attempt** | `vqa-20261219-192741-3cdd21ff` | `BLOCKED` *(startup path issue)* | Kegagalan peluncuran `server.php` akibat pemisahan path berspasi oleh `Start-Process` dan `WorkingDirectory` bukan `aivis-web\public`. Artefak dipertahankan tanpa modifikasi; bukan hasil clean run. |
| **Clean Live Re-test (`GET /`)** | `vqa-20261219-192901-069d3cba` | **`PASS`** | A.4 live CLI integration `PASS` dan public page smoke test `GET /` `PASS` (synthetic ref: `vqa-redactor-test-20261219-192223-1acc695c`, `60/60 PASS`). |

#### Rekam Bukti Clean Run — `vqa-20261219-192901-069d3cba`

- **External Artifact Directory:** `D:\Temp\AIVIS-Visual-QA\vqa-20261219-192901-069d3cba` *(tidak memuat raw output dalam dokumen ini)*
- **Synthetic Suite Reference:** `vqa-redactor-test-20261219-192223-1acc695c` (`60/60 PASS`, `T01`–`T34`, `sentinelMatches=0`, dilaporkan Antigravity)
- **Effective Runtime Isolation (Verified, Non-Secret):**

| Property | Effective Value |
| :--- | :--- |
| `SESSION_DRIVER` | `array` |
| `DB_CONNECTION` / `DB_DATABASE` | `sqlite` / `:memory:` |
| `DATABASE_URL` | Not configured |
| `CACHE_STORE` | `array` |
| `MAIL_MAILER` | `array` |
| `QUEUE_CONNECTION` | `sync` |
| `APP_DEBUG` | `false` |
| `LOG_CHANNEL` | `stderr` |
| Configuration cache | Not cached (`APP_CONFIG_CACHE` di luar repo) |
| Playwright recording / Persistent profile | Off / Not used |

- **Server & Browser:** PHP built-in server, bind `127.0.0.1:8000`, PID `14584`, listener identity verified, static asset `HEAD` HTTP `200`; named session `aivis-vqa-retest-vqa-20261219-192901-069d3cba` (headless, non-persistent, recording off); navigasi tunggal ke `http://127.0.0.1:8000/` (`redirectedAway: false`, HTTP `200`), viewport `1440 × 900`, snapshot `26` lines (no PHP fatal marker), screenshot `welcome-1440x900.png`, `0` page errors.
- **Real CLI Wrapper Diagnostics (`Invoke-PlaywrightDiagnostics.ps1`):**

| Command | Status / Exit | Redaction / Parser | Stream Capture | Safe Counts |
| :--- | :--- | :--- | :--- | :--- |
| `requests` (`-IncludeStatic`) | `PASS` / `0` | `PASS` / `VERIFIED_0_1_27` (`unparsed: 0`) | stdout `1295 B`, stderr `0 B`, no BOM, valid leading `### Result`, normal EOF | `16` requests (`hiddenStatic: 0`): `GET /` → `200`, `GET /favicon.svg` → `200`, `14` GET build assets → `200` (identifiers redacted) |
| `console` | `PASS` / `0` | `PASS` / `VERIFIED_0_1_27` (`unparsed: 0`) | stdout `194 B`, stderr `0 B`, no BOM, valid leading `### Result`, normal EOF | `headerTotal: 1`, `error: 0`, `warning: 0`, `info: 1`, `debug: 0`, `other: 0`, `pageErrors: 0`, `stackFramesSuppressed: 0` |

- **Urutan Capture & Redaksi (Kedua Command):** (1) capture selesai; (2) normal EOF terverifikasi; (3) `AivisVqaCaptureGate.Evaluate` lulus; (4) redactor dijalankan; (5) safe summary diterima validasi skema wrapper.
- **Loopback Audit (Local Raw Check, Zero Raw URLs Disclosed):** `16` parsed URLs, `16` loopback port `8000`, `0` external, `0` other ports, `0` non-HTTP (`allLoopbackPort8000 = true`). Terbatas pada request yang teramati pada run ini, bukan jaminan universal untuk halaman atau sesi AIVIS mendatang.
- **Cleanup & Postflight (Reported by Antigravity):** named browser session ditutup dan terverifikasi; server PID `14584` dihentikan dan terverifikasi; `0` listener pada port `8000`; seluruh `12` process-scoped environment variables dikembalikan ke state `<unset>` (`envRestored = true`); Git state tidak berubah dan tidak ada perubahan repository selama live smoke test.

### 10.1B Stage C Tier 1 Execution Record — `vqa-20261219-195028-37f03e26`

- **Verdict:** **`PASS — 5/5 approved GET routes verified`** *(guest-only read-only testing; bukan akses dashboard/profile terautentikasi)*
- **External Artifact Directory:** `D:\Temp\AIVIS-Visual-QA\vqa-20261219-195028-37f03e26` *(file: `login-1440x900.png`, `login-snapshot.yml`, `forgot-password-1440x900.png`, `forgot-password-snapshot.yml`, `tier1-report.json`; raw CLI output/header/cookie tidak dicantumkan)*
- **Synthetic Suite Reference:** `vqa-redactor-test-20261219-192223-1acc695c` (`60/60 PASS`, `T01`–`T34`, `sentinelMatches=0`, dilaporkan Antigravity)
- **Previous Public Route Run:** `vqa-20261219-192901-069d3cba` (`PASS`)

#### Route Results (Initial Status & Redirect Verified Separately)

| Test | Method / URI | Initial Status | Redirect | Final Status | Result |
| :---: | :--- | ---: | :--- | ---: | :---: |
| `T1` | `GET /login` | `200` | None | `200` | **`PASS`** |
| `T2` | `GET /forgot-password` | `200` | None | `200` | **`PASS`** |
| `T3` | `GET /dashboard` | `302` | `/login` | `200` | **`PASS`** |
| `T4` | `GET /settings/profile` | `302` | `/login` | `200` | **`PASS`** |
| `T5` | `GET /two-factor-challenge` | `302` | `/login` | `200` | **`PASS`** |

- **Scope & Side-Effect Compliance:** Fresh unauthenticated context; zero forms filled/submitted; zero `POST`/`PUT`/`PATCH`/`DELETE` requests; no login, account creation, authenticated session, `login.id` state, password reset, email dispatch, or 2FA secret/QR/recovery-code endpoint access. Berdasarkan konfigurasi isolasi efektif dan audit metode/source, tidak ada jalur tulis database aplikasi persisten yang terpicu *(tidak diklaim ada monitor query DB independen yang mengamati nol query tulis)*.
- **Effective Runtime Isolation (Non-Secret):** `SESSION_DRIVER=array`, `DB_CONNECTION=sqlite`, `DB_DATABASE=:memory:`, `DATABASE_URL` not configured, `CACHE_STORE=array`, `MAIL_MAILER=array`, `QUEUE_CONNECTION=sync`, `APP_DEBUG=false`, `LOG_CHANNEL=stderr`, config cache disabled (`APP_CONFIG_CACHE` di luar repo), Playwright recording off, non-persistent profile.
- **Server & Browser Lifecycle:** PHP built-in server PID `15464`, bind `127.0.0.1:8000` (listener verified); named session `aivis-vqa-tier1-vqa-20261219-195028-37f03e26` (headless, non-persistent, recording off), viewport `1440 × 900`. Session closed & verified; server PID `15464` stopped & verified; `0` port `8000` listeners; seluruh `12` process-scoped env vars restored to `<unset>`.
- **Production Wrapper Diagnostics (`Invoke-PlaywrightDiagnostics.ps1`):**

| Command | Status / Exit | Redaction / Parser | Stream Capture | Safe Aggregate |
| :--- | :--- | :--- | :--- | :--- |
| `requests` (`-IncludeStatic -All`) | `PASS` / `0` | `PASS` / `VERIFIED_0_1_27` (`unparsed: 0`) | stdout `10026 B`, stderr `0 B`, no BOM, normal EOF, gate ready before redactor | `125` aggregate request records (`hiddenStatic: 0`; bukan 125 route test cases): `4× GET /login 200`, `1× GET /forgot-password 200`, `1× GET /dashboard 302`, `1× GET /settings/profile 302`, `1× GET /two-factor-challenge 302`, `5× GET /favicon.svg 200`, `53` + `59` GET build assets `200` (identifiers redacted) |
| `console` (`-All`) | `PASS` / `0` | `PASS` / `VERIFIED_0_1_27` (`unparsed: 0`) | stdout `785 B`, stderr `0 B`, no BOM, normal EOF, gate ready before redactor | `headerTotal: 5`, `error: 0`, `warning: 0`, `info: 5`, `debug: 0`, `other: 0`, `pageErrors: 0` |

- **Network Audit (Local Raw Check, Zero Raw URLs Disclosed):** `125` parsed URLs, `125` loopback port `8000`, `0` external, `0` other ports, `0` non-HTTP, `0` mutation methods, `0` unexpected paths (`allCompliant = true`). Terbatas pada observasi run ini — bukan jaminan universal untuk trafik aplikasi mendatang.
- **Git State (Reported by Antigravity during Tier 1 run):** preflight dan postflight identik (`main...origin/main`, staged `1` file `44/22`, unstaged tracked `29` files `351/164`, untracked `14` files, `git diff --check` exit `0`, zero repo edits).

### 10.2 Adoption Roadmap (Stage A–F)

| Stage | Ruang Lingkup | Gate / Prasyarat |
| :---: | :--- | :--- |
| **Stage A** | Penyusunan dokumen SSOT strategi Visual QA, shared Agent Skill `.agents/skills/aivis-visual-qa/SKILL.md`, integrasi referensi `WEB-FRONTEND-ENGINEERING.md`, dan changelog `v1.9` | Independent Review & Persetujuan Pengguna *(dasar eksekusi Stage B)* |
| **Stage B / B.1** | Instalasi global `@playwright/cli@0.1.27`, verifikasi Node.js `v24.24.0`, ketersediaan Chromium `v1259`, uji help CLI pada `&` workspace path, verifikasi discovery/behavioral lintas Antigravity, Kilo Code, dan Codex (`Codex internal loader provenance: NOT OBSERVABLE`), serta penyelarasan dokumentasi Stage B.1 (`v1.10`) dan Stage B Final Review (`v1.11`) | `Technical Verification PASS; Independent Review PASS; Formal Closure APPROVED BY USER (2026-12-19)` |
| **Stage C — Public Route (`/`)** | Local browser smoke test halaman publik `GET /` AIVIS Web (headless, named session unik, collision-guarded `$QaOutput`, isolated in-memory/array runtime, snapshot/screenshot eksternal, dan real wrapper/redactor `requests` & `console`) | **`PASS` (`vqa-20261219-192901-069d3cba`).** Smoke test awal tetap `BLOCKED` historis; attempt `vqa-20261219-192741-3cdd21ff` tercatat sebagai startup path issue. |
| **Stage C — Tier 1 Guest-only** | Guest-only read-only smoke test untuk 5 route GET (`/login`, `/forgot-password`, `/dashboard`, `/settings/profile`, `/two-factor-challenge`) termasuk verifikasi redirect `302 → /login` | **`PASS — 5/5` (`vqa-20261219-195028-37f03e26`).** Zero forms, zero mutations, `125/125` loopback port `8000`, cleanup terverifikasi. |
| **Stage C — Tier 2 Authenticated Routes** | Pengujian route terautentikasi dengan synthetic verified user (`/dashboard` auth, `/settings`, `/settings/profile` auth, `/settings/security`, `/settings/appearance`, `/email/verify`, `/user/confirm-password`, `/user/confirmed-password-status`) | **`NOT TESTED / NOT AUTHORIZED`.** Memerlukan persetujuan terpisah, isolated temp SQLite file DB + persistent session store di luar repo, dan synthetic user. |
| **Stage C — Tier 3 Mutation-sensitive Routes** | Route mutasi & sensitif: login/logout `POST`, profile update/deletion, password update/reset, email verification mutation, two-factor mutation, serta QR/TOTP secret/recovery-code endpoints | **`NOT TESTED / NOT AUTHORIZED` (Excluded).** Dilarang diuji otomatis tanpa persetujuan eksplisit per route & isolasi side-effect. |
| **Stage C — API Routes (`/api/*`)** | Endpoint REST/sync API | **`NOT IMPLEMENTED`** (`routes/api.php` tidak ditemukan pada audit statis). |
| **Stage D** | Pengambilan targeted screenshot evidence dan validasi responsif lintas 7 viewport Web + Dark/Light Mode untuk komponen Phase 2–4 | Stage C Tier 2 selesai sesuai scope & perubahan UI Web tersedia |
| **Stage E** | Adopsi `@playwright/test` dan automated visual regression (`toHaveScreenshot()`) dengan approved screenshot baseline dan human-reviewed diffs | Persetujuan dependency terpisah (`@playwright/test`) & baseline visual disetujui |
| **Stage F** | Integrasi opsional **Chrome DevTools MCP** untuk diagnostik lanjutan (network/console/performance trace) secara on-demand | Persetujuan terpisah atas kebutuhan diagnostik & konfigurasi MCP |

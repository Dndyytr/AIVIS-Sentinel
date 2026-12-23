# UI/UX Design System — AIVIS Sentinel (Web & Mobile)

> **Status Dokumen:** Approved Baseline — User Approved  
> **Versi:** `v0.3` (tercatat pada [DOCUMENTATION-CHANGELOG.md](../99-project-control/DOCUMENTATION-CHANGELOG.md) sebagai `v1.1`)  
> **Tanggal Penyusunan:** `2026-12-18`  
> **Cakupan Platform:** AIVIS Web (`aivis-web/` — Laravel 13, Inertia, React, TypeScript, Tailwind CSS v4, shadcn/ui) & AIVIS Field (`aivis_mobile/` — Flutter, Dart)  
> **Status Baseline & Batas Persetujuan:** Dokumen ini telah disetujui pengguna sebagai **baseline resmi desain UI/UX AIVIS Sentinel Web & Mobile** dan menjadi acuan resmi untuk tahap implementasi berikutnya. Pengesahan ini membekukan **arah desain dan spesifikasi dokumentasi** (termasuk 10 `Approved Design Direction`), namun **tidak** menganggap seluruh nilai `Proposed Implementation Value` sudah final atau fitur UI sudah diterapkan pada source code. Seluruh item `Proposed`, `Not Validated`, `[Pending Source Input]` (termasuk nama severity resmi `BD-02`), `[Pending Decision]`, `NavigationRail` (`[Proposed — Requires User Approval]`), serta ketentuan provider, privacy gate, dan tata kelola Visual Intelligence tetap mempertahankan klasifikasi dan status masing-masing.

---

## Dokumen Terkait (SSOT Lintas Domain)

- [PROJECT-CHARTER-AND-SCOPE.md](../00-overview/PROJECT-CHARTER-AND-SCOPE.md) — Ruang lingkup tiga pilar sistem & pagar AI.
- [GLOSSARY.md](../00-overview/GLOSSARY.md) — Kosakata status bisnis, status sinkronisasi, dan keputusan Finding.
- [STATE-TRANSITIONS.md](../01-product/STATE-TRANSITIONS.md) — Pemisahan state machine Business, Mobile Local, dan Backend Server.
- [BUSINESS-RULES.md](../01-product/BUSINESS-RULES.md) — Aturan bisnis kritis (`BR-111`, `BR-112`, `BR-113`, dll.).
- [ACTORS-AND-PERMISSIONS.md](../01-product/ACTORS-AND-PERMISSIONS.md) — Peran aktor & batas otorisasi backend.
- [EVIDENCE-STORAGE.md](../02-architecture/EVIDENCE-STORAGE.md) — Immutability Original Evidence & pemisahan Manual Annotation.
- [VISUAL-INTELLIGENCE.md](../02-architecture/VISUAL-INTELLIGENCE.md) — Tata kelola AI advisory-only & Privacy Gate.
- [WEB-FRONTEND-ENGINEERING.md](./WEB-FRONTEND-ENGINEERING.md) — Arsitektur React/Inertia/Tailwind `aivis-web/`.
- [FLUTTER-ENGINEERING.md](./FLUTTER-ENGINEERING.md) — Arsitektur Flutter `aivis_mobile/`.
- [SECURITY-AND-PRIVACY.md](../04-quality/SECURITY-AND-PRIVACY.md) — Kebijakan privasi data & kredensial.
- [ADR-001-kilo-gateway-free-router-policy.md](../07-decisions/ADR-001-kilo-gateway-free-router-policy.md) — Larangan mutlak pengiriman Original Evidence klien & data rahasia industri ke provider/model AI mana pun.
- [OPEN-QUESTIONS.md](../99-project-control/OPEN-QUESTIONS.md) — Keputusan terbuka (`BD-02`, `BD-04`, dll.).

---

## 1. Sepuluh Keputusan Desain yang Disetujui (Approved Design Decisions)

Sepuluh keputusan desain di bawah ini telah **dipilih secara eksplisit oleh pengguna** sebagai fondasi arah visual AIVIS Sentinel. Agent tidak diperbolehkan mengubah keputusan ini secara sepihak.

| No. | Dimensi Desain | Keputusan Disetujui | Status Keputusan |
| :---: | :--- | :--- | :--- |
| **01** | Primary Accent | **Deep Industrial Vermilion** | Approved Design Direction (nilai token awal masih kandidat `[Proposed]`) |
| **02** | Default Theme | **Dark Mode Default** | Approved Design Direction |
| **03** | Web Navigation | **Role-Based Navigation** | Approved Design Direction |
| **04** | Density | **Balanced Industrial Spacing** | Approved Design Direction |
| **05** | Surface | **Pure Flat + 1px Hairline** | Approved Design Direction |
| **06** | Border & Radius | **Sharp Industrial (`~4–8px`)** | Approved Design Direction |
| **07** | Typography | **Instrument Sans + JetBrains Mono** | Approved Design Direction |
| **08** | Mobile Navigation | **Persistent Bottom Navigation** | Approved Design Direction |
| **09** | Evidence Viewer | **Asymmetric Split `40/60`** | Approved Design Direction |
| **10** | Dashboard | **Staff Dashboard: Action-Queue First** | Approved Design Direction (Client Dashboard & variasi role lain belum menjadi keputusan seragam) |

### 1.1 Ketentuan Operasional dari 10 Keputusan Desain

1. **Color (`01 — Deep Industrial Vermilion`):**
   - Deep Industrial Vermilion ditetapkan sebagai **primary accent** untuk tombol aksi utama, indikator aktif navigasi, dan sorotan interaktif terarah.
   - Kandidat nilai awal: `oklch(0.51 0.20 30)` (`[Proposed Implementation Value]`) dengan target kontras terhadap teks putih (`#ffffff`) minimal **`5.2:1`** (melampaui ambang WCAG AA `4.5:1`; warna mentah Registix `#e44620` terhadap `#ffffff` hanya `4.04:1` dan **gagal WCAG AA**).
   - **Larangan Tegas:** Primary accent **tidak boleh** dipakai untuk merepresentasikan semantic error, corrosion, warning, atau tingkat severity inspeksi. Seluruh semantic status wajib memiliki token, ikon, dan label verbatim tersendiri.
2. **Theme (`02 — Dark Mode Default`):**
   - **Dark Mode** menjadi tampilan bawaan (default) untuk Web dan Mobile sebagai arah visual yang dipilih untuk konteks kerja inspeksi dengan tabel padat dan tampilan foto Evidence.
   - **Light Mode** wajib tetap tersedia dan dapat dipilih pengguna (khususnya penting untuk penggunaan lapangan di bawah sinar matahari langsung).
   - Token warna semantik (`success`, `warning`, `error`, `informational`) harus konsisten secara semantik dan memenuhi kontras WCAG AA pada kedua mode.
3. **Navigation (`03 — Role-Based Navigation` & `08 — Persistent Bottom Navigation`):**
   - **Staff Portal (Web):** Menggunakan **persistent left sidebar** yang dapat menyusut (collapsible) pada desktop dan berubah menjadi drawer/sheet pada layar sempit.
   - **Client Portal (Web):** Menggunakan **compact horizontal header** yang fokus pada tugas klien (permintaan inspeksi, penawaran/quotation, laporan final, tagihan/pembayaran).
   - **AIVIS Field (Mobile):** Menggunakan **persistent bottom navigation** sebagai baseline navigasi resmi AIVIS Field untuk perpindahan cepat satu tangan di lapangan dengan target sentuh minimum `>= 48dp`. Adaptasi menjadi `NavigationRail` pada tablet tidak otomatis diizinkan (`[Proposed — Requires User Approval]`).
   - **Batas Keamanan:** Penyembunyian atau penampilan menu navigasi mengikuti role & permission di UI **hanya untuk ergonomi UX** dan **tidak pernah menggantikan backend authorization** (Policy/Gate/Middleware Laravel).
4. **Density (`04 — Balanced Industrial Spacing`):**
   - **Balanced Industrial Spacing** menjadi baseline seluruh antarmuka (cukup lega untuk keterbacaan cepat, cukup padat untuk alur kerja teknis).
   - Varian **compact** hanya boleh diterapkan secara selektif pada data table padat yang memang memerlukan kepadatan informasi tinggi.
5. **Surface (`05 — Pure Flat + 1px Hairline`):**
   - Seluruh permukaan menggunakan pendekatan **pure flat** dengan garis pembatas **`1px` hairline border** (`1px solid var(--border)` di Web; `BorderSide(width: 1)` di Flutter).
   - **Tanpa drop shadow (zero box-shadow)** pada card, panel, header, sidebar, dan seluruh komponen overlay.
   - Elemen melayang dibedakan dengan **surface tone + `1px` hairline border**, sedangkan **backdrop scrim** (`rgba(0, 0, 0, ...)`) **hanya** diterapkan pada komponen modal, sesuai matriks berikut:

   | Komponen Overlay | Scrim | Pembeda Visual Wajib |
   | :--- | :---: | :--- |
   | **Modal Dialog** | **Ya** | Pure Flat + `1px` hairline border + tanpa drop shadow + backdrop scrim. |
   | **Modal Sheet / Drawer** | **Ya** | Pure Flat + `1px` hairline border + tanpa drop shadow + backdrop scrim. |
   | **Dropdown** | **Tidak** | Pure Flat + surface tone terpisah + `1px` hairline border + tanpa drop shadow (tanpa scrim). |
   | **Popover** | **Tidak** | Pure Flat + surface tone terpisah + `1px` hairline border + tanpa drop shadow (tanpa scrim). |
   | **Select Menu** | **Tidak** | Pure Flat + surface tone terpisah + `1px` hairline border + tanpa drop shadow (tanpa scrim). |
6. **Border & Radius (`06 — Sharp Industrial ~4–8px`):**
   - Geometri sudut tajam industrial berada pada rentang **`4px` hingga `8px`** (menghindari pil/sudut terlalu bulat ala konsumen, sambil menjaga kejelasan batas elemen).
   - Kandidat pemetaan nilai awal (`[Proposed Implementation Value]`): Button `4px`, Input `4px`, Card `6px`, Dialog/Container besar `8px`, dan Evidence Canvas `0px–4px` agar tepi foto Original Evidence tidak terpotong.
7. **Typography (`07 — Instrument Sans + JetBrains Mono` + Minimum Weight `500`):**
   - **`Instrument Sans`** digunakan untuk seluruh antarmuka umum (navigasi, judul, body, form, label, tabel).
   - **`JetBrains Mono`** digunakan untuk seluruh metadata teknis dan identifier tabular: Asset ID, Work Order ID, Finding ID, `client_uuid`, SHA-256 checksum, koordinat bounding-box/GPS, timestamp ISO, dan kode teknis.
   - **Aturan Bobot Font Minimum:** Web minimum **`500` (Medium)**; Flutter minimum **`FontWeight.w500` (Medium)**. Bobot `400`/Regular bukan bobot minimum maupun default, dan `300`/Light dilarang.
8. **Evidence Viewer (`09 — Asymmetric Split 40/60`):**
   - Pada layar desktop (`lg+`), Evidence Viewer menggunakan tata letak split asimetris **40% panel informasi & anotasi manual** (kiri) dan **60% kanvas citra Original Evidence** (kanan).
   - **Original Evidence** bersifat **read-only dan immutable** sejak penangkapan di perangkat.
   - Overlay yang diperbolehkan pada Client Evidence Viewer **hanya Manual Annotation oleh Inspector atau Technical Reviewer**.
   - **Kepatuhan Mutlak `ADR-001`:** **Tidak boleh ada AI Advisory overlay**, skor kepercayaan AI, atau pengiriman/analisis AI atas Original Evidence milik klien. Evaluasi Visual Intelligence (jika dikembangkan pada Phase 4) terisolasi pada dataset/fixture uji sintetis/publik sesuai [VISUAL-INTELLIGENCE.md](../02-architecture/VISUAL-INTELLIGENCE.md).
9. **Dashboard (`10 — Staff Dashboard: Action-Queue First`):**
   - **Staff Dashboard:** **Action-Queue First** merupakan keputusan pengguna yang disetujui — **Action Queue** (daftar antrean tugas mendesak yang menuntut tindakan peran staff terkait) selalu menempati prioritas visual utama di bagian atas Staff Dashboard, sedangkan **KPI Cards** tetap menjadi informasi sekunder (ringkasan status operasional secara ringkas tanpa mendominasi viewport).
   - **Client Dashboard:** Layout detail Client Dashboard **belum menjadi keputusan tersendiri** (tidak otomatis mengadopsi struktur Action-Queue First yang sama dengan Staff Dashboard).
   - **Finance & Role Lainnya:** Boleh menerima variasi konten dan susunan sesuai tanggung jawab operasional masing-masing (misalnya fokus verifikasi tagihan/pembayaran pada Finance), tanpa menyatakan bahwa seluruh role wajib memakai pola dashboard yang seragam.
   - Prinsip **Role-Based Navigation** (Keputusan #03) tetap dipertahankan lintas portal.

---

## 2. Referensi Desain & Provenance (`Registix`)

Arah visual AIVIS Sentinel merujuk pada situs publik **Registix** (`https://www.registix.com/`) yang dipilih oleh pengguna dan diekstrak menggunakan Awwwards MCP (`publicOnly: true`).

### 2.1 Klasifikasi Bukti (Wajib Dipertahankan)

Seluruh temuan dan aturan dalam dokumen ini mengikuti empat label klasifikasi ketat agar fakta terukur tidak bercampur dengan asumsi:

| Klasifikasi | Definisi |
| :--- | :--- |
| **`Observed`** | Nilai, struktur, atau perilaku yang benar-benar terukur dari kode existing AIVIS Sentinel atau hasil ekstraksi Awwwards MCP terhadap Registix. |
| **`Inferred`** | Kesimpulan rasional yang diturunkan langsung dari bukti `Observed` (misalnya proporsi tracking atau struktur pemisahan kolom). |
| **`Proposed`** | Usulan desain/nilai implementasi untuk AIVIS Sentinel (termasuk turunan dari 10 keputusan pengguna yang belum diimplementasikan di kode). |
| **`Unknown`** | Aspek yang tidak teramati pada situs publik Registix atau belum diverifikasi pada runtime aktual AIVIS Sentinel. |

### 2.2 Cakupan Observasi & Batas Referensi

- **Artefak Riset Referensi:** Ekstraksi desktop (`1440×900`, 31 klaim terukur), ekstraksi mobile (`390×844`, 16 klaim terukur), serta laporan cakupan referensi publik (`REFERENCE-COVERAGE-REPORT.md`).
- **Situs Marketing ≠ Dashboard Operasional:** Halaman publik `https://www.registix.com/` adalah situs marketing B2B. Aplikasi operasional Registix (`pro.registix.com` / InventoryPro) berada di balik layar autentikasi dan berstatus **`Not Publicly Observable` (`Unknown`)**. Referensi Registix hanya dipakai untuk bahasa visual makro (flat surface, hairline border, disiplin tipografi teknis, struktur split), bukan sebagai spesifikasi alur dashboard inspeksi.
- **Larangan Penyalinan Aset Proprietary:** Tidak ada satu pun font berlisensi Registix (`Monument Grotesk`, `Fractul`, `FK Grotesk Mono`), logo, fotografi, ilustrasi, copywriting, maupun kode CSS/HTML Registix yang disalin ke AIVIS Sentinel.

### 2.3 Ringkasan Adopt / Adapt / Avoid

| Keputusan | Elemen | Alasan Teknis |
| :--- | :--- | :--- |
| **Adopt** | Permukaan flat tanpa drop shadow (`0` box-shadow teramati pada desktop & mobile Registix) + pembatas `1px` hairline border. | Menjaga kejernihan tinggi untuk tabel data padat dan tampilan citra Original Evidence tanpa noise visual. |
| **Adopt** | Hierarki dua jenis huruf: geometric/humanist sans untuk UI + monospace untuk metadata teknis. | Mempercepat pemindaian kode aset, ID temuan, hash SHA-256, dan timestamp. |
| **Adopt** | Sudut tajam industrial (`4px–8px`) pada tombol dan kontainer utama serta kanvas media tanpa sudut membulat agresif (`0px–4px`). | Menjaga karakter alat industri dan mencegah pemotongan tepi foto bukti inspeksi. |
| **Adapt** | Warna aksen hangat vermilion (`#e44620` pada Registix -> kandidat `oklch(0.51 0.20 30)` Deep Industrial Vermilion). | `#ffffff` di atas `#e44620` hanya menghasilkan kontras `4.04:1` (**gagal WCAG AA `4.5:1`**). Penggelapan kandidat ke target `>= 5.2:1` mempertahankan karakter industrial sekaligus memenuhi aksesibilitas, sambil dipisahkan total dari warna error/corrosion/severity. |
| **Adapt** | Pola split asimetris (`550px / 770px` atau `42% / 58%` di Registix) menjadi Evidence Viewer `40/60`. | Optimal untuk menampilkan daftar titik inspeksi & Manual Annotation di kiri dan Original Evidence read-only di kanan. |
| **Adapt** | Spasi makro marketing (`60px` gutter desktop / `25–30px` mobile) dipadatkan menjadi Balanced Industrial Spacing (`16–24px` Web, `12–16–24dp` Mobile). | Memastikan tabel operasional dan Evidence Viewer muat efektif pada viewport kerja `1440×900` dan perangkat lapangan `360–390dp`. |
| **Adapt** | Kurva transisi `cubic-bezier(0.625, 0.05, 0, 1)` dipersingkat dari `0.5s` menjadi `0.2s–0.3s` dengan menghormati `prefers-reduced-motion`. | Mempertahankan respon tajam tanpa memperlambat interaksi repetitif di meja review maupun lapangan. |
| **Avoid** | Font proprietary Registix (`Monument Grotesk`, `Fractul`, `FK Grotesk Mono`). | Risiko lisensi; diganti sepenuhnya oleh `Instrument Sans` (existing) dan `JetBrains Mono` (open-source). |
| **Avoid** | Teks mikro `10px` pada mobile (`46` temuan `smallText` pada audit mobile Registix) & target sentuh kecil (`18` temuan `smallTapTarget`). | Tidak terbaca di bawah cahaya luar ruangan dan rawan salah tekan; AIVIS mewajibkan lantai `>= 12px`/`12sp` metadata, `>= 14px`/`14sp` body, bobot minimum `500`/`w500`, dan target sentuh Mobile `>= 48dp`. |
| **Avoid** | Skala tipografi fluid/fraksional marketing dan breakpoint tebakan dari Registix (`Unknown`). | Web wajib mempertahankan `.t-size1`..`.t-size13` & `bp360`/`bp400`/`bp575`; Mobile wajib mengikuti `responsive.dart`. |

---

## 3. Fondasi CSS Existing Web (`aivis-web/resources/css/app.css`)

File `aivis-web/resources/css/app.css` (SHA-256 baseline terverifikasi: `074551EF1E3C035F358E6DEC2A6B50FA6DE79A591CC09694149E2ACEAAC7A594`) adalah **Single Source of Truth (SSOT)** styling awal AIVIS Web dan **tidak boleh dihapus atau diganti secara destruktif**.

### 3.1 Breakpoint Web (Custom Existing vs Tailwind v4 Framework)

Pemisahan berikut diverifikasi langsung dari `aivis-web/resources/css/app.css` (baris 63–66) dan `aivis-web/node_modules/tailwindcss/theme.css` (baris 327–331). **Dilarang menambahkan breakpoint baru berdasarkan dugaan dari Registix.**

| Prefix | Nilai Aktual | Kategori Sumber | Status Penggunaan Aktual (`Observed`) | Aturan Pemeliharaan |
| :--- | :---: | :--- | :--- | :--- |
| `bp360` | `360px` | Custom (`app.css` L66) | Aktif digunakan di seluruh `.t-size1`..`.t-size13`. | **Wajib dipertahankan.** |
| `bp400` | `400px` | Custom (`app.css` L65) | Aktif digunakan di seluruh `.t-size1`..`.t-size13`. | **Wajib dipertahankan.** |
| `bp575` | `575px` | Custom (`app.css` L64) | **Terverifikasi ada di `app.css`**, saat ini belum dirujuk di `.t-size1`..`.t-size13` maupun file `.tsx`. | **Wajib dipertahankan; jangan dihapus.** Dapat digunakan untuk transisi layout antara ponsel lebar dan `sm`. |
| `sm` | `40rem` (`640px`) | Tailwind v4 (`theme.css` L327) | Tersedia secara bawaan framework. | Standar framework. |
| `md` | `48rem` (`768px`) | Tailwind v4 (`theme.css` L328) | Aktif digunakan di seluruh `.t-size1`..`.t-size13` & layout. | Standar framework. |
| `lg` | `64rem` (`1024px`) | Tailwind v4 (`theme.css` L329) | Aktif digunakan di seluruh `.t-size1`..`.t-size13` & layout. | Standar framework (ambang desktop & Evidence split 40/60). |
| `xl` | `80rem` (`1280px`) | Tailwind v4 (`theme.css` L330) | Aktif digunakan di seluruh `.t-size1`..`.t-size13`. | Standar framework. |
| `2xl` | `96rem` (`1536px`) | Tailwind v4 (`theme.css` L331) | Aktif digunakan di seluruh `.t-size1`..`.t-size13`. | Standar framework (wide desktop). |

### 3.2 Pemetaan Lengkap Utilitas Tipografi `.t-size1` hingga `.t-size13`

Seluruh 13 kelas utilitas responsif berikut **terverifikasi verbatim** dari `aivis-web/resources/css/app.css` (baris 153–203). Agent **wajib** memakai `.t-size1`..`.t-size13` dan **dilarang** menggantinya dengan skala tipografi baru atau ukuran statis acak.

**Catatan Penting Line-Height (`Observed` dari `tailwindcss/theme.css` L347–L364):**
- Utilitas bernama Tailwind v4 membawa pasangan `line-height` bawaan: `text-xs` (`12px/16px`), `text-sm` (`14px/20px`), `text-base` (`16px/24px`), `text-lg` (`18px/28px`), `text-xl` (`20px/28px`), `text-2xl` (`24px/32px`), `text-3xl` (`30px/36px`), `text-4xl` (`36px/40px`), `text-5xl` (`48px/48px`).
- Utilitas nilai arbitrer seperti `text-[0.83rem]` atau `text-[1.3rem]` pada `.t-size*` **hanya menyetel `font-size` tanpa `line-height` eksplisit** (mewarisi `line-height` elemen induk). Saat memakai kelas `.t-size*` pada teks multi-baris, pasangkan `leading-snug` (`1.375`) untuk heading atau `leading-normal` (`1.5`) untuk body agar konsisten lintas breakpoint.
- **Peringatan Lantai Keterbacaan (`>= 12px`):** Pada viewport `< 400px`, `.t-size1` mulai dari `0.6rem` (`9.6px`) dan `.t-size2` mulai dari `0.7rem` (`11.2px`). Untuk menjaga lantai keterbacaan operasional `>= 12px` pada viewport sempit, gunakan `.t-size3` (mulai `0.75rem`/`12px`) untuk metadata/label operasional yang harus selalu terbaca di semua ukuran layar, dan batasi `.t-size1`/`.t-size2` pada informasi sekunder yang tidak kritis di layar sempit — **tanpa menghapus definisi `.t-size1` maupun `.t-size2` di `app.css`**.

| Utilitas | Base (`<360px`) | `bp360` (`>=360px`) | `bp400` (`>=400px`) | `md` (`>=768px`) | `lg` (`>=1024px`) | `xl` (`>=1280px`) | `2xl` (`>=1536px`) | Rekomendasi Line-Height (`Proposed`) | Bobot Min. | Peran Semantik (`Proposed`) | Contoh Penggunaan UI |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :--- | :--- |
| `.t-size1` | `0.6rem` (`9.6px`)* | `0.7rem` (`11.2px`)* | `0.75rem` (`12px`, `xs`) | `0.8rem` (`12.8px`) | `0.83rem` (`13.28px`) | `0.85rem` (`13.6px`) | `0.875rem` (`14px`, `sm`) | `leading-normal` (`1.5`) | `500` | `metadata` (sekunder desktop) | Footnote versi, petunjuk shortcut keyboard desktop (hindari untuk label kritis di `<400px`). |
| `.t-size2` | `0.7rem` (`11.2px`)* | `0.75rem` (`12px`, `xs`) | `0.8rem` (`12.8px`) | `0.83rem` (`13.28px`) | `0.85rem` (`13.6px`) | `0.875rem` (`14px`, `sm`) | `1rem` (`16px`, `base`) | `leading-normal` (`1.5`) | `500` | `caption` / `metadata` | Timestamp sekunder, caption tabel, badge status padat (desktop), teks helper form. |
| `.t-size3` | `0.75rem` (`12px`, `xs`) | `0.8rem` (`12.8px`) | `0.83rem` (`13.28px`) | `0.875rem` (`14px`, `sm`) | `0.9rem` (`14.4px`) | `1rem` (`16px`, `base`) | `1.125rem` (`18px`, `lg`) | `leading-normal` (`1.45–1.5`) | `500` | `metadata` / `body` (compact) | Label teknis (`JetBrains Mono`: Asset ID, SHA-256, `client_uuid`), isi sel tabel compact, label form, menu sidebar. |
| `.t-size4` | `0.8rem` (`12.8px`) | `0.83rem` (`13.28px`) | `0.875rem` (`14px`, `sm`) | `1rem` (`16px`, `base`) | `1.05rem` (`16.8px`) | `1.125rem` (`18px`, `lg`) | `1.25rem` (`20px`, `xl`) | `leading-normal` (`1.5`) | `500` | `body` (utama) | Teks body standar, deskripsi Finding, catatan Technical Review, nilai input, isi card operasional. |
| `.t-size5` | `0.83rem` (`13.28px`) | `0.875rem` (`14px`, `sm`) | `1rem` (`16px`, `base`) | `1.125rem` (`18px`, `lg`) | `1.2rem` (`19.2px`) | `1.25rem` (`20px`, `xl`) | `1.3rem` (`20.8px`) | `leading-snug` (`1.375`) | `600` | `heading` (`H4` / Card Title) | Judul card, sub-judul panel Evidence Viewer, nama item Action Queue utama. |
| `.t-size6` | `0.875rem` (`14px`, `sm`) | `1rem` (`16px`, `base`) | `1.125rem` (`18px`, `lg`) | `1.25rem` (`20px`, `xl`) | `1.3rem` (`20.8px`) | `1.4rem` (`22.4px`) | `1.5rem` (`24px`, `2xl`) | `leading-snug` (`1.35`) | `600` | `heading` (`H3` / Section Header) | Judul seksi halaman (misalnya "Antrean Technical Review", "Daftar Evidence"), judul Dialog. |
| `.t-size7` | `1rem` (`16px`, `base`) | `1.125rem` (`18px`, `lg`) | `1.25rem` (`20px`, `xl`) | `1.3rem` (`20.8px`) | `1.4rem` (`22.4px`) | `1.5rem` (`24px`, `2xl`) | `1.6rem` (`25.6px`) | `leading-snug` (`1.3`) | `600` | `heading` (`H2` / Page Sub-Header) | Judul grup modul utama, angka KPI sekunder yang ringkas. |
| `.t-size8` | `1.125rem` (`18px`, `lg`) | `1.25rem` (`20px`, `xl`) | `1.3rem` (`20.8px`) | `1.4rem` (`22.4px`) | `1.5rem` (`24px`, `2xl`) | `1.6rem` (`25.6px`) | `1.875rem` (`30px`, `3xl`) | `leading-tight` (`1.25`) | `600` | `heading` (`H1` Operasional) | Judul halaman operasional utama (Dashboard, Detail Work Order, Evidence Review). |
| `.t-size9` | `1.25rem` (`20px`, `xl`) | `1.3rem` (`20.8px`) | `1.5rem` (`24px`, `2xl`) | `1.6rem` (`25.6px`) | `1.7rem` (`27.2px`) | `1.875rem` (`30px`, `3xl`) | `2rem` (`32px`) | `leading-tight` (`1.2`) | `600–700` | `heading` / `display` (KPI Utama) | Nilai metrik KPI utama (tabular numerals), header laporan resmi. |
| `.t-size10` | `1.3rem` (`20.8px`) | `1.5rem` (`24px`, `2xl`) | `1.6rem` (`25.6px`) | `1.7rem` (`27.2px`) | `1.875rem` (`30px`, `3xl`) | `2rem` (`32px`) | `2.25rem` (`36px`, `4xl`) | `leading-tight` (`1.15`) | `600–700` | `display` (Auth / Portal Banner) | Headline halaman autentikasi (`auth-split-layout`), judul sampul laporan inspeksi. |
| `.t-size11` | `1.5rem` (`24px`, `2xl`) | `1.6rem` (`25.6px`) | `1.7rem` (`27.2px`) | `1.875rem` (`30px`, `3xl`) | `2rem` (`32px`) | `2.25rem` (`36px`, `4xl`) | `2.5rem` (`40px`) | `leading-tight` (`1.15`) | `700` | `display` (Hero Sekunder) | Judul halaman kosong besar / banner status sistem (penggunaan selektif). |
| `.t-size12` | `1.6rem` (`25.6px`) | `1.7rem` (`27.2px`) | `1.875rem` (`30px`, `3xl`) | `2rem` (`32px`) | `2.25rem` (`36px`, `4xl`) | `2.5rem` (`40px`) | `2.7rem` (`43.2px`) | `leading-none`–`leading-tight` (`1.1`) | `700` | `display` (Hero / Cover) | Judul sampul dokumen/halaman landing khusus jika diperlukan (bukan di dalam dashboard padat). |
| `.t-size13` | `1.7rem` (`27.2px`) | `1.875rem` (`30px`, `3xl`) | `2rem` (`32px`) | `2.25rem` (`36px`, `4xl`) | `2.5rem` (`40px`) | `2.7rem` (`43.2px`) | `3rem` (`48px`, `5xl`) | `leading-none` (`1.05–1.1`) | `700` | `display` (Maksimum) | Display maksimum untuk halaman publik/landing atau kode error penuh (`404`/`503`). |

*\*Catatan: Nilai `< 12px` pada kolom Base/`bp360` untuk `.t-size1` dan `.t-size2` adalah nilai terukur aktual di `app.css`; jangan dipakai untuk teks operasional kritis di layar sempit.*

### 3.3 Kebijakan Bobot Font Minimum Web (`500` / Medium)

- **Bobot Minimum & Default:** `font-weight: 500` (`font-medium`). Seluruh teks body, tabel, form, badge, dan metadata teknis menggunakan minimum `500`.
- **Hierarki yang Diizinkan:**
  - `500` (`font-medium`) — Body text, tabel, input, metadata teknis, navigasi pasif.
  - `600` (`font-semibold`) — Judul halaman/seksi/card, header kolom tabel, label tombol CTA, item navigasi aktif.
  - `700` (`font-bold`) — Angka KPI utama, display heading, peringatan kritis.
- **Bobot yang Tidak Diizinkan:**
  - `400` (`font-normal`) **bukan** bobot default maupun minimum (tidak boleh dipakai pada komponen baru).
  - `300` (`font-light`) dan di bawahnya **dilarang** karena melemahkan keterbacaan di Dark Mode dan layar beresolusi rendah.
- **Verifikasi Font Family:**
  - `Instrument Sans` wajib dipastikan memuat bobot `500`, `600`, dan `700` pada runtime (`@fonts` pada `app.blade.php` perlu diaudit bobot aktualnya saat implementasi).
  - `JetBrains Mono` wajib dimuat dengan bobot `500`, `600`, dan `700` saat tahap implementasi tema Web.

### 3.4 Inventaris Token Existing `app.css` & Gap Implementasi Aktual Web

Pemeriksaan langsung terhadap `aivis-web/` menemukan kondisi aktual berikut yang **belum diubah** pada fase dokumentasi ini:

1. **Token Existing yang Wajib Dipertahankan (`Observed` di `app.css`):**
   - `@theme`: `--font-sans` (`Instrument Sans`), `--radius-lg` (`var(--radius)`), `--radius-md` (`calc(var(--radius) - 2px)`), `--radius-sm` (`calc(var(--radius) - 4px)`), `--breakpoint-bp575`, `--breakpoint-bp400`, `--breakpoint-bp360`, seluruh pemetaan `--color-*` termasuk `--color-chart-1..5` dan `--color-sidebar*`.
   - `:root` (Light Mode) & `.dark` (Dark Mode): seluruh variabel OKLCH dasar (`--background`, `--foreground`, `--card`, `--popover`, `--primary`, `--secondary`, `--muted`, `--accent`, `--destructive`, `--border`, `--input`, `--ring`, `--chart-1..5`, `--sidebar*`, `--radius: 0.625rem`).
2. **Gap Implementasi yang Terverifikasi (`Observed` — Harus Diselesaikan pada Tahap Implementasi Web, BUKAN Saat Ini):**
   - `body` pada `app.css` (L145–L147) dan `app.blade.php` (L45) **belum menyetel `font-weight: 500` / `font-medium`** (masih default browser `400`).
   - Terdapat 1 penggunaan `font-normal` pada komponen starter: `aivis-web/resources/js/components/user-menu-content.tsx` baris 29 (`<DropdownMenuLabel className="p-0 font-normal">`).
   - `aivis-web/resources/views/app.blade.php` (L2 & L10) masih menggunakan default `$appearance ?? 'system'`, **belum Dark Mode default**.
   - `aivis-web/resources/views/app.blade.php` (L37) memakai direktif `@fonts`; bobot aktual yang dikirim oleh `@fonts` untuk `Instrument Sans` berstatus **`Unknown`** (wajib diverifikasi memuat `500`/`600`/`700`), dan `JetBrains Mono` **belum dideklarasikan maupun dimuat**.
   - `--primary` masih monokrom starter (`oklch(0.205 0 0)` light / `oklch(0.985 0 0)` dark), **belum** Deep Industrial Vermilion.
   - `--radius` masih `0.625rem` (`10px`), **belum** disesuaikan dengan Sharp Industrial (`4px`/`6px`/`8px`).
   - Pada `.dark` (`app.css` L132–L133), `--sidebar-primary` dan `--sidebar-primary-foreground` saat ini keduanya bernilai `oklch(0.985 0 0)` (anomali starter kit yang wajib diperbaiki saat implementasi tema agar teks tidak menyatu dengan latar).
   - `aivis-web/resources/js/components/ui/` memiliki 26 primitif starter shadcn/ui (`alert`, `avatar`, `badge`, `breadcrumb`, `button`, `card`, `checkbox`, `collapsible`, `dialog`, `dropdown-menu`, `icon`, `input-otp`, `input`, `label`, `navigation-menu`, `placeholder-pattern`, `select`, `separator`, `sheet`, `sidebar`, `skeleton`, `sonner`, `spinner`, `toggle-group`, `toggle`, `tooltip`), **belum ada** `table.tsx` maupun komponen domain AIVIS.

---

## 4. Fondasi Responsive Existing Mobile (`aivis_mobile/lib/core/responsive/responsive.dart`)

File `aivis_mobile/lib/core/responsive/responsive.dart` adalah **Single Source of Truth (SSOT)** sistem responsif Flutter AIVIS Field. **Dilarang keras** membuat sistem breakpoint kedua atau menyalin breakpoint Web (`bp360`/`bp400`/`bp575`/`sm`/`md`/`lg`) ke dalam kode Flutter.

### 4.1 Breakpoint & Utilitas Existing (`Observed` di `responsive.dart`)

| Properti / Komponen | Definisi Aktual (`responsive.dart`) | Rentang Lebar (`dp`) | Aturan Penggunaan |
| :--- | :--- | :---: | :--- |
| `context.screenWidth` | `MediaQuery.sizeOf(this).width` | Aktual perangkat | Sumber tunggal lebar layar (hemat rebuild dibanding `MediaQuery.of`). |
| `context.isCompactMobile` | `screenWidth < 360` | `< 360dp` | Ponsel kecil/kompak; gunakan padding horizontal `12dp`, susun elemen vertikal/stacked, cegah overflow horizontal. |
| `context.isStandardMobile` | `screenWidth >= 360 && screenWidth < 600` | `360dp – 599.99dp` | Ponsel standar lapangan (termasuk `390dp`); padding horizontal `16dp`, layout satu kolom utama dengan Persistent Bottom Navigation. |
| `context.isTablet` | `screenWidth >= 600` | `>= 600dp` | Tablet lapangan; padding horizontal `24dp`, aktifkan `tabletView` pada `MobileTabletLayout` (layout adaptif 2 kolom / master-detail bila relevan). |
| `context.responsiveValue<T>(...)` | Menerima `compactMobile`, `standardMobile`, `tablet` | Semua rentang | Wajib digunakan untuk penskalaan ukuran font, padding, kolom grid, dan jarak komponen di Mobile. |
| `MobileTabletLayout` | Widget adaptif (`mobileView`, `tabletView`, `protectMobileOverflow = true`) | `< 600dp` vs `>= 600dp` | Pada `< 600dp` dengan `protectMobileOverflow: true`, membungkus `mobileView` dalam `LayoutBuilder` -> `SingleChildScrollView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: symmetric(horizontal: 12/16/24, vertical: 12))` -> `ConstrainedBox(minWidth: constraints.maxWidth)`. |

**Aturan Penggunaan `MobileTabletLayout` & Scroll Overflow:**
- Gunakan `MobileTabletLayout` untuk setiap layar utama yang memiliki varian tampilan tablet (daftar Work Order, form Checklist Inspeksi, tampilan Review/Preview Evidence lokal).
- Biarkan `protectMobileOverflow: true` untuk layar berbasis form dan konten vertikal agar tahan terhadap keyboard on-screen dan font scaling perangkat.
- Setel `protectMobileOverflow: false` **hanya** pada layar yang sudah mengelola `CustomScrollView`/`ListView`/`InteractiveViewer` penuh (seperti layar kamera langsung atau kanvas zoom Evidence) agar tidak terjadi nested unbounded scroll, sambil tetap menerapkan `SafeArea` dan `responsiveValue` untuk padding.

### 4.2 Hierarki Tipografi Responsif Mobile (`[Proposed]`)

Skala tipografi Mobile berikut adalah usulan (`[Proposed]`) yang ditambatkan langsung pada `context.responsiveValue<double>(...)` milik `responsive.dart`, **bukan** ditebak dari screenshot Registix. Seluruh ukuran mematuhi lantai keterbacaan lapangan (`>= 14sp` body, `>= 12sp` metadata) dan **bobot minimum `FontWeight.w500`**.

| Peran Tipografi Mobile | Font Family | `isCompactMobile` (`<360dp`) | `isStandardMobile` (`360–599dp`) | `isTablet` (`>=600dp`) | Line-Height | Bobot Minimum | Penggunaan Utama |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :--- |
| `displayTitle` | `Instrument Sans` | `20sp` | `22sp` | `26sp` | `1.2` | `FontWeight.w700` | Header halaman utama / angka status ringkas. |
| `sectionTitle` | `Instrument Sans` | `16sp` | `18sp` | `20sp` | `1.3` | `FontWeight.w600` | Judul seksi checklist, judul kartu Work Order utama, judul Dialog. |
| `cardTitle` | `Instrument Sans` | `15sp` | `16sp` | `18sp` | `1.35` | `FontWeight.w600` | Nama Asset / titik inspeksi pada kartu daftar. |
| `bodyPrimary` | `Instrument Sans` | `14sp` | `14sp` | `16sp` | `1.45` | `FontWeight.w500` | Teks utama checklist, catatan temuan, isi dialog konfirmasi. |
| `bodySecondary` | `Instrument Sans` | `13sp` | `14sp` | `14sp` | `1.45` | `FontWeight.w500` | Deskripsi pendukung, teks bantuan input, alasan konflik/error. |
| `actionLabel` | `Instrument Sans` | `14sp` | `14sp` | `15sp` | `1.2` | `FontWeight.w600` | Label tombol aksi primer/sekunder, item tab aktif. |
| `monoTechnical` | `JetBrains Mono` | `12sp` | `13sp` | `14sp` | `1.35` | `FontWeight.w500` | Asset ID, Work Order code, `client_uuid`, SHA-256 ringkas, timestamp, koordinat. |
| `captionMetadata` | `Instrument Sans` | `12sp` | `12sp` | `13sp` | `1.35` | `FontWeight.w500` | Label Bottom Navigation, badge status sinkronisasi, timestamp sekunder (**lantai absolut `>= 12sp`**). |

### 4.3 Kebijakan Bobot Font Minimum & Target Sentuh Mobile

- **Minimum Font Weight:** **`FontWeight.w500` (Medium)** wajib menjadi bobot dasar seluruh `TextTheme` Flutter.
  - Diizinkan: `FontWeight.w500` (body/metadata/label), `FontWeight.w600` (heading/button/active nav), `FontWeight.w700` (angka penting/judul utama/alert kritis).
  - Tidak diizinkan: `FontWeight.w400` sebagai bobot minimum/default, serta `FontWeight.w300` atau lebih tipis.
- **Touch Target Minimum (`>= 48dp`):**
  - Seluruh kontrol utama (tombol submit/capture, checkbox/radio checklist, tombol navigasi, icon button aksi, dan setiap item Persistent Bottom Navigation) wajib memiliki area sentuh minimum **`48 × 48 dp`**.
  - Aturan ini mencegah kesalahan sentuh saat Inspector bekerja satu tangan atau memakai sarung tangan lapangan (sekaligus mengoreksi 18 temuan `smallTapTarget` dari audit mobile Registix).

### 4.4 Gap Implementasi Aktual Mobile (`Observed`)

- `aivis_mobile/lib/main.dart` masih berupa scaffold counter bawaan Flutter (`ColorScheme.fromSeed(seedColor: Colors.deepPurple)`), belum memiliki `ThemeData` Dark Mode Default / Light Mode maupun `FontWeight.w500`.
- `aivis_mobile/pubspec.yaml` baru mendeklarasikan SDK `flutter` dan `cupertino_icons: ^1.0.8`; belum memuat aset font `Instrument Sans` maupun `JetBrains Mono` (bundled asset atau paket font terverifikasi — `GetStorage` dan dependensi implementasi lain tetap menunggu `BD-03`).
- Belum terdapat file token tema Flutter (`AppTheme` / `AppTypography`) maupun halaman domain AIVIS Field.

---

## 5. Sistem Token Terpadu (37 Token — 9 Kategori)

Seluruh **37 token** dari `AIVIS-DESIGN-TOKENS-PROPOSAL.json` disatukan dan diselaraskan dengan 10 Keputusan Desain yang telah disetujui pengguna. Setiap baris secara eksplisit membedakan empat status:
1. **`Existing AIVIS Token`** — Sudah terverifikasi pada `app.css` atau `responsive.dart`.
2. **`Approved Design Direction`** — Arah desain telah disetujui pengguna (dari 10 Keputusan Desain), nilai numerik implementasinya mengikuti tabel.
3. **`Proposed Implementation Value`** — Nilai konkret yang diusulkan untuk diterapkan pada tahap implementasi (belum aktif di kode dan menunggu review independen / verifikasi kontras runtime).
4. **`Not Observed / Unknown`** — Belum teramati pada referensi Registix dan/atau belum diverifikasi pada runtime AIVIS Sentinel.

### 5.1 Peringatan Audit Kontras & Pemisahan Semantik (Wajib Dipatuhi)

- **WCAG AA Primary Accent:** Pasangan `#ffffff` di atas `#e44620` (Registix mentah) hanya mencapai **`4.04:1`** (**GAGAL WCAG AA `4.5:1`** untuk teks normal). Oleh karena itu warna mentah `#e44620` **ditolak** untuk tombol teks putih; kandidat `oklch(0.51 0.20 30)` menargetkan **`>= 5.2:1`** dan wajib diverifikasi pada browser/Flutter sebelum rilis.
- **WCAG AA Warning Surface:** Warna latar amber/ochre wajib memakai teks gelap (`oklch(0.145 0 0)` / `#151515`), bukan teks putih.
- **Pemisahan Semantik Ketat (Bukan Isolasi Fisik Data):**
  - `color.accent_candidate_a_deep_vermilion` (**Primary Accent**) ≠ `semantic-status.error` (`--destructive`) ≠ `semantic-status.warning` ≠ `semantic-status.inspection_severity`.
  - `semantic-status.inspection_severity` (tingkat keparahan temuan resmi oleh Technical Reviewer; nama level resmi masih `[Pending Source Input]` — `BD-02`) dipisahkan secara semantik dari primary accent maupun skor kepercayaan AI (`AI confidence score`).

### 5.2 Kategori 1: Color (9 Token)

| # | Nama Token | Nilai / Spesifikasi | Penggunaan | Platform | Sumber | Klasifikasi & Status |
| :---: | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | `color.canvas_light` | `oklch(1 0 0)` (`#ffffff`) | Latar utama Light Mode (`--background`). | Web & Mobile | `app.css` `:root` + Registix `#ffffff` | `Observed` — **Existing AIVIS Token** |
| 2 | `color.surface_subtle_light` | `oklch(0.97 0 0)` | Permukaan sekunder/muted Light Mode (`--secondary`, `--muted`). | Web & Mobile | `app.css` `:root` + Registix `#f5f5f5` | `Observed` — **Existing AIVIS Token** |
| 3 | `color.ink_primary_light` | `oklch(0.145 0 0)` | Teks utama & ikon primer Light Mode (`--foreground`). | Web & Mobile | `app.css` `:root` + Registix `#151515` | `Observed` — **Existing AIVIS Token** |
| 4 | `color.surface_dark` | `oklch(0.145 0 0)` | Latar utama & card Dark Mode Default (`--background`, `--card` pada `.dark`). | Web & Mobile | `app.css` `.dark` + Registix `#141414` | `Observed` — **Existing AIVIS Token** + **Approved Design Direction** (Dark Default) |
| 5 | `color.ink_primary_dark` | `oklch(0.985 0 0)` | Teks utama & ikon primer Dark Mode (`--foreground` pada `.dark`). | Web & Mobile | `app.css` `.dark` + Registix `#ffffff` | `Observed` — **Existing AIVIS Token** |
| 6 | `color.border_hairline_light` | `oklch(0.922 0 0)` (light) / `oklch(0.269 0 0)` (dark existing `--border`) | Pembatas `1px` hairline border pada card, tabel, panel, dan overlay. | Web & Mobile | `app.css` (`--border`) + Registix `rgba(0,0,0,0.1..0.2)` | `Observed` — **Existing AIVIS Token** + **Approved Design Direction** |
| 7 | `color.accent_candidate_a_deep_vermilion` | Kandidat `oklch(0.51 0.20 30)` (target kontras `>= 5.2:1` vs `#ffffff`; dilarang pakai `#e44620` mentah `4.04:1`) | **Primary Accent terpilih** (CTA utama, active indicator); **dilarang** untuk error, corrosion, warning, atau severity. | Web & Mobile | Adaptasi Registix `#e44620` + Keputusan Pengguna #01 | `Proposed` — **Approved Design Direction** (Deep Industrial Vermilion) / **Proposed Implementation Value** |
| 8 | `color.accent_candidate_b_dark_slate` | `oklch(0.27 0.02 195)` (arsip kandidat tidak dipilih sebagai primary) | Alternatif non-primer; dapat dipertimbangkan hanya sebagai surface netral gelap sekunder bila diperlukan (`Not Primary`). | Web & Mobile | Adaptasi Registix `#1c2b2b` | `Proposed` — **Superseded as Primary** (digantikan Pilihan #01 Deep Industrial Vermilion) |
| 9 | `color.accent_candidate_c_monochrome_existing` | `oklch(0.205 0 0)` (light) / `oklch(0.985 0 0)` (dark) | Baseline `--primary` existing di `app.css` saat ini (tetap sebagai fallback netral/secondary button, bukan primary accent target). | Web | `app.css` (`--primary`) | `Observed` — **Existing AIVIS Token** (akan digantikan oleh token #7 pada `--primary` saat implementasi tema) |

*Catatan: Seluruh token existing `app.css` lainnya (`--card`, `--popover`, `--muted-foreground`, `--accent`, `--input`, `--ring`, `--chart-1..5`, `--sidebar*`) tetap dipertahankan sebagai **Existing AIVIS Token**.*

### 5.3 Kategori 2: Semantic Color / `semantic-status` (5 Token)

| # | Nama Token | Nilai / Spesifikasi | Penggunaan | Platform | Sumber | Klasifikasi & Status |
| :---: | :--- | :--- | :--- | :--- | :--- | :--- |
| 10 | `semantic-status.success` | Emerald/Green kontras tinggi (kandidat light `oklch(0.45 0.16 150)` pada soft tint; varian dark disesuaikan `>= 4.5:1`) + ikon `Check` + label verbatim | Status positif/terverifikasi: `Synced`, `Verified`, `Accepted`, `Confirmed`, `Completed`, `Paid`, `Approved`. | Web & Mobile | Domain AIVIS (`GLOSSARY.md`, `INV-02`, `INV-04`) | `Proposed` — **Proposed Implementation Value** |
| 11 | `semantic-status.warning` | Amber/Ochre kontras tinggi dengan **teks gelap** (`oklch(0.145 0 0)`) pada latar amber lembut (`>= 4.5:1`) + ikon `Clock`/`AlertTriangle` + label verbatim | Status perhatian/menunggu: `Pending`, `Need Information`, `Partially Paid`, `Returned`, `Pending Verification`, `Internal Review`. | Web & Mobile | Domain AIVIS (`BR-111`, `INV-03`, `GLOSSARY.md`) | `Proposed` — **Proposed Implementation Value** |
| 12 | `semantic-status.error` | Existing `--destructive` (`oklch(0.577 0.245 27.325)` light; `.dark` `--destructive: oklch(0.396 0.141 25.723)` & `--destructive-foreground: oklch(0.637 0.237 25.331)`, kontras wajib diverifikasi `>= 4.5:1`) + ikon `XOctagon` + label verbatim | Kegagalan sistem/penolakan: `Failed`, `Conflict`, `Rejected`, `Overdue`, `Cancelled`, `Expired`. Terpisah dari Deep Industrial Vermilion. | Web & Mobile | `app.css` (`--destructive`) + `BR-112` / `GLOSSARY.md` | `Observed` (baseline) / `Proposed` (pairing kontras penuh) — **Existing AIVIS Token** + **Proposed Implementation Value** |
| 13 | `semantic-status.informational` | Neutral Slate/Blue kontras tinggi (`>= 4.5:1`) + ikon `Info`/`Refresh` + label verbatim | Progres transport & status domain aktif/informasional: `Local Only`, `Syncing`, `In Progress`, `Draft`, `Assigned`, `Ready`, `Released`, `Submitted`, `Issued`. *Catatan: `Notification` adalah mekanisme pemberitahuan (`BR-113`), bukan status domain; styling `informational` dapat dipakai pada komponen Notification tanpa menciptakan enum atau status bisnis baru.* | Web & Mobile | `GLOSSARY.md` (status domain); `BR-113` (kebijakan notifikasi) | `Proposed` — **Proposed Implementation Value** |
| 14 | `semantic-status.inspection_severity` | Grup badge khusus tingkat keparahan resmi oleh Technical Reviewer; **dipisahkan secara semantik** dari primary accent & AI confidence score (pemisahan semantik UI, bukan isolasi fisik data) | Menampilkan tingkat severity temuan resmi pada Finding & Report. Nama level resmi tetap `[Pending Source Input]` (`BD-02`). | Web & Mobile | Invariant Domain (`BD-02`) | `Proposed` / `Unknown` (nama severity resmi `[Pending Source Input]` `BD-02`) — **Proposed Implementation Value** |

### 5.4 Kategori 3: Typography (5 Token)

| # | Nama Token | Nilai / Spesifikasi | Penggunaan | Platform | Sumber | Klasifikasi & Status |
| :---: | :--- | :--- | :--- | :--- | :--- | :--- |
| 15 | `typography.font_sans` | `'Instrument Sans', ui-sans-serif, system-ui, sans-serif, 'Apple Color Emoji', 'Segoe UI Emoji', 'Segoe UI Symbol', 'Noto Color Emoji'` (bobot min. `500` / `FontWeight.w500`) | Seluruh teks UI umum Web & Mobile. | Web & Mobile | `app.css` (`--font-sans`) + Keputusan #07 | `Observed` — **Existing AIVIS Token** + **Approved Design Direction** |
| 16 | `typography.font_mono_technical` | `'JetBrains Mono', ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace` (bobot min. `500` / `FontWeight.w500`, `tabular-nums`) | Asset ID, Finding ID, Work Order code, `client_uuid`, SHA-256, koordinat, timestamp, metadata teknis. | Web & Mobile | Pengganti open-source peran `FK Grotesk Mono` Registix + Keputusan #07 | `Proposed` — **Approved Design Direction** / **Proposed Implementation Value** |
| 17 | `typography.scale_utilities` | Web: `.t-size1`..`.t-size13` (`app.css`). Mobile: skala `responsiveValue` pada Bagian 4.2 (`responsive.dart`). | Hierarki ukuran teks responsif lintas viewport. | Web & Mobile | `app.css` L153–L203 & `responsive.dart` | `Observed` (Web) / `Proposed` (Mobile scale) — **Existing AIVIS Token** (Web) + **Proposed Implementation Value** (Mobile) |
| 18 | `typography.mobile_minimum_body_size` | Body `>= 14px` Web / `>= 14sp` Mobile; lantai metadata teknis `>= 12px` Web / `>= 12sp` Mobile (menolak `10px` Registix). | Menjamin keterbacaan lapangan & aksesibilitas operasional. | Web & Mobile | Koreksi audit mobile Registix (`46` isu `10px` `smallText`) | `Proposed` — **Proposed Implementation Value** |
| 19 | `typography.mono_label_tracking` | `0.06em` hingga `0.08em` untuk label metadata uppercase/teknis. | Header kolom teknis, label kategori pendek, status pill monospace. | Web & Mobile | `Inferred` dari Registix `FK Grotesk Mono` (`12.24px ls=1.53px`, dinormalisasi) | `Inferred` — **Proposed Implementation Value** |

### 5.5 Kategori 4: Spacing (4 Token)

| # | Nama Token | Nilai / Spesifikasi | Penggunaan | Platform | Sumber | Klasifikasi & Status |
| :---: | :--- | :--- | :--- | :--- | :--- | :--- |
| 20 | `spacing.section_gap_web` | `24px` (`1.5rem`, baseline Balanced) / `32px` (`2rem`, relaxed) / `16px` (`1rem`, compact table group). | Jarak antar-seksi halaman Web (`Balanced Industrial Spacing`). | Web | Adaptasi ritme `60px`/`30px` Registix + Keputusan #04 | `Proposed` — **Approved Design Direction** / **Proposed Implementation Value** |
| 21 | `spacing.card_padding_web` | `20px` (`1.25rem`, balanced default) / `16px` (`1rem`, dense panel/table card). | Padding internal card, KPI card, dan panel detail Web. | Web | Adaptasi Registix + Keputusan #04 | `Proposed` — **Approved Design Direction** / **Proposed Implementation Value** |
| 22 | `spacing.mobile_screen_gutter` | Horizontal mengikuti `responsive.dart`: `12dp` (`isCompactMobile`), `16dp` (`isStandardMobile`), `24dp` (`isTablet`); vertikal `12dp`–`16dp`. | Gutter tepi layar AIVIS Field. | Mobile | `responsive.dart` L44–L49 (`Observed`) + adaptasi Registix `25–30px` | `Observed` (gutter `12/16/24` di `MobileTabletLayout`) — **Existing AIVIS Token** |
| 23 | `spacing.control_gap` | `8px` hingga `12px` (`gap-2` / `gap-3` Web; `8dp`–`12dp` Mobile; diadaptasi dari gap CTA `10px` pada Registix). | Jarak antar tombol aksi, filter pill, dan kontrol berdekatan. | Web & Mobile | `10px` Registix (`Observed`) + skala Tailwind (`Inferred`) | `Observed` (`10px` Registix) / `Inferred` & **Proposed Implementation Value** (`8px–12px` AIVIS) |

### 5.6 Kategori 5: Radius (3 Token)

| # | Nama Token | Nilai / Spesifikasi | Penggunaan | Platform | Sumber | Klasifikasi & Status |
| :---: | :--- | :--- | :--- | :--- | :--- | :--- |
| 24 | `radius.base_existing` | Existing `app.css`: `--radius: 0.625rem` (`10px`), `--radius-md: 8px`, `--radius-sm: 6px`. Target Sharp Industrial (`~4–8px`): Dialog/Container `8px` (`0.5rem`), Card `6px`, Input `4px`. | Geometri sudut Sharp Industrial (Keputusan #06). | Web & Mobile | `app.css` L16–L18, L94 + Keputusan #06 | `Observed` (baseline `10/8/6px`) + `Proposed` (penyelarasan `8/6/4px`) — **Approved Design Direction** / **Proposed Implementation Value** |
| 25 | `radius.button_cta` | `4px` (kandidat utama Button & Input; toleransi `4px–6px`). | Tombol aksi primer/sekunder, field input, select trigger. | Web & Mobile | Registix CTA `4px` (`Observed`) + Keputusan #06 | `Observed` — **Approved Design Direction** / **Proposed Implementation Value** |
| 26 | `radius.evidence_canvas` | `0px` hingga `4px` (prioritas `0px` pada viewport gambar asli). | Kontainer citra Original Evidence di Evidence Viewer & preview kamera. | Web & Mobile | Registix `0px` media container + kebutuhan non-clipping Original Evidence | `Proposed` — **Proposed Implementation Value** |

### 5.7 Kategori 6: Border (2 Token)

| # | Nama Token | Nilai / Spesifikasi | Penggunaan | Platform | Sumber | Klasifikasi & Status |
| :---: | :--- | :--- | :--- | :--- | :--- | :--- |
| 27 | `border.hairline_default` | `1px solid var(--border)` (Web) / `BorderSide(width: 1.0, color: dividerColor)` (Mobile). | Pembatas struktural seluruh card, tabel, sidebar, header, dialog, dropdown. | Web & Mobile | `app.css` L142 + Registix `1px solid` + Keputusan #05 | `Observed` — **Existing AIVIS Token** + **Approved Design Direction** |
| 28 | `border.media_frame` | `1px solid oklch(0.145 0 0 / 0.2)` (light) / `1px solid oklch(0.985 0 0 / 0.2)` (dark). | Bingkai tegas untuk kanvas Original Evidence agar batas foto terlihat pada tepi terang maupun gelap. | Web & Mobile | Registix `.product-categories__media-container` (`1px solid rgba(0,0,0,0.2)`) | `Observed` — **Proposed Implementation Value** |

### 5.8 Kategori 7: Elevation (2 Token)

| # | Nama Token | Nilai / Spesifikasi | Penggunaan | Platform | Sumber | Klasifikasi & Status |
| :---: | :--- | :--- | :--- | :--- | :--- | :--- |
| 29 | `elevation.surface_flat` | `box-shadow: none` (Web) / `elevation: 0` (Flutter). Pemisahan lapisan murni melalui perbedaan surface tone + `1px` hairline border. | Seluruh card, panel, KPI card, tabel, sidebar, header, bottom navigation. | Web & Mobile | Registix `shadows: []` (`0` teramati) + Keputusan #05 | `Observed` — **Approved Design Direction** / **Proposed Implementation Value** |
| 30 | `elevation.overlay_floating` | `box-shadow: none` + surface popover terpisah + `1px solid var(--border)`. **Scrim:** **Ya** untuk Modal Dialog & Modal Sheet/Drawer (`rgba(0, 0, 0, 0.45–0.6)`); **Tidak** untuk menu non-modal (Dropdown, Popover, Select menu). | Dialog, Sheet/Drawer (dengan scrim) serta Dropdown, Popover, Select menu (surface tone + `1px` border tanpa scrim) — semua **tanpa drop shadow** sesuai Keputusan #05. | Web & Mobile | Adaptasi Registix `.twostep-nav__bg` scrim + z-index tiers + Keputusan #05 | `Proposed` — **Approved Design Direction** / **Proposed Implementation Value** |

### 5.9 Kategori 8: Layout (4 Token)

| # | Nama Token | Nilai / Spesifikasi | Penggunaan | Platform | Sumber | Klasifikasi & Status |
| :---: | :--- | :--- | :--- | :--- | :--- | :--- |
| 31 | `layout.breakpoints_existing` | Web: `bp360`, `bp400`, `bp575`, `sm`, `md`, `lg`, `xl`, `2xl`. Mobile: `isCompactMobile (<360dp)`, `isStandardMobile (360–599.99dp)`, `isTablet (>=600dp)`. | Sumber kebenaran tunggal breakpoint masing-masing platform. | Web & Mobile | `app.css` & `responsive.dart` (Registix intermediate breakpoints `Unknown`) | `Observed` — **Existing AIVIS Token** |
| 32 | `layout.evidence_review_split` | Grid 2 kolom asimetris **`40% / 60%`** pada Web desktop (`lg+`): kiri info & Manual Annotation, kanan kanvas Original Evidence read-only. | Layar Evidence Viewer & Technical Review. | Web | Adaptasi Registix `42%/58%` + Keputusan #09 | `Proposed` — **Approved Design Direction** / **Proposed Implementation Value** |
| 33 | `layout.auth_split_gate` | Adaptasi `aivis-web/resources/js/layouts/auth/auth-split-layout.tsx` (flat surface, tanpa pendaftaran publik sesuai `TD-03`). | Halaman Login, 2FA, dan Password Confirmation Web. | Web | Starter `auth-split-layout.tsx` + `TD-03` | `Observed` (layout file ada) / `Proposed` (adaptasi tema) — **Proposed Implementation Value** |
| 34 | `layout.mobile_touch_target_floor` | Minimum **`48 × 48 dp`** (AIVIS Field Mobile) dan minimum **`44 × 44 px`** (kontrol sentuh Web pada layar kecil). | Seluruh tombol utama, checkbox, icon button, item Bottom Navigation. | Web & Mobile | Pedoman Material/WCAG + koreksi 18 isu `smallTapTarget` Registix | `Proposed` — **Proposed Implementation Value** |

### 5.10 Kategori 9: Interaction (3 Token)

| # | Nama Token | Nilai / Spesifikasi | Penggunaan | Platform | Sumber | Klasifikasi & Status |
| :---: | :--- | :--- | :--- | :--- | :--- | :--- |
| 35 | `interaction.transition_timing_panel` | `0.2s–0.3s cubic-bezier(0.625, 0.05, 0, 1)`; wajib nonaktifkan/ringkas saat `prefers-reduced-motion: reduce`. | Transisi collapse sidebar, drawer, dialog, dan tab. | Web & Mobile | Adaptasi kurva `0.5s` Registix | `Proposed` — **Proposed Implementation Value** |
| 36 | `interaction.focus_ring_keyboard` | `2px` outline/ring (`outline-offset: 2px`) wajib terlihat jelas; kontras `--ring` wajib diverifikasi pada Dark & Light Mode (status runtime `[Not Validated]`). | Navigasi keyboard (`:focus-visible`) pada seluruh kontrol interaktif Web. | Web | `app.css` (`outline-ring/50`; focus-visible Registix `Unknown`) | `Unknown` (di Registix) / `Proposed` — `[Not Validated]` |
| 37 | `interaction.hover_active_states` | Pergeseran kontras surface + border `1px` yang eksplisit untuk Hover, Active/Pressed, dan Disabled (bukan perubahan shadow). | Seluruh elemen interaktif Web & feedback sentuh Mobile (`InkWell` / opacity / border shift). | Web & Mobile | Tidak teramati pada tangkapan pasif Registix | `Unknown` (di Registix) / `Proposed` — **Not Observed / Unknown** |

---

## 6. Panduan Komponen Spesifik Platform

Seluruh komponen di bawah ini mengikuti aturan **Pure Flat + `1px` Hairline** (tanpa drop shadow), **Sharp Industrial (`4–8px`)**, **Dark Mode Default** (dengan dukungan Light Mode), **Instrument Sans + JetBrains Mono**, dan **bobot font minimum `500` / `FontWeight.w500`**.

### 6.1 Komponen AIVIS Web (17 Komponen)

| # | Komponen Web | Status Kode Aktual | Spesifikasi Desain & Aturan Implementasi |
| :---: | :--- | :--- | :--- |
| 1 | **Sidebar (Staff Portal)** | Starter Primitive (`sidebar.tsx`, `app-sidebar-layout.tsx` — perlu adaptasi) | Persistent left sidebar khusus Staff Portal (Keputusan #03). Surface `--sidebar`, pemisah kanan `1px solid var(--sidebar-border)`, nol shadow. Item aktif memakai aksen Deep Industrial Vermilion (indikator garis kiri atau latar berbatas kontras) + `font-semibold` (`600`). Menu bersifat role-based (UI saja, bukan pengganti Policy backend). Collapsible di desktop, berubah menjadi `Sheet` drawer di `< lg`. |
| 2 | **Header (Staff Top Bar & Client Portal Header)** | Starter Primitive (`app-header-layout.tsx`, `navigation-menu.tsx` — perlu adaptasi) | **Client Portal:** Compact horizontal header (Keputusan #03) dengan navigasi tugas klien (Request, Quotation, Report, Invoice/Payment), switcher tema Dark/Light, notifikasi (`BR-113`), dan menu profil. **Staff Portal:** Top bar tipis berisi breadcrumb, tombol toggle sidebar, switcher tema, notifikasi, dan profil. Border bawah `1px`, nol shadow. |
| 3 | **Dashboard Cards** | Starter Primitive (`card.tsx` — perlu adaptasi) | Kontainer flat (`box-shadow: none`), border `1px solid var(--border)`, radius `6px`, padding `20px` (balanced) atau `16px` (dense). Judul card `.t-size5` `font-semibold`. |
| 4 | **KPI Cards** | `[Proposed]` / Belum Diimplementasikan | Berperan **sekunder** pada Staff Dashboard (Keputusan #10 — Staff Dashboard Action-Queue First). Tampilkan label singkat (`.t-size3` `font-medium`), angka utama (`tabular-nums`, `.t-size8`/`.t-size9` `font-bold`), dan indikator konteks tanpa dekorasi grafik berlebihan. Flat + `1px` hairline, radius `6px`. |
| 5 | **Action Queue** | `[Proposed]` / Belum Diimplementasikan | **Elemen utama di bagian atas Staff Dashboard** (Keputusan #10 — Staff Dashboard Action-Queue First). Menampilkan daftar prioritas tugas yang menunggu tindakan peran staff aktif (mis. Work Order siap rilis, Technical Review tertunda, Quotation menunggu persetujuan internal). Role lain (seperti Finance) dapat menerima variasi konten sesuai tanggung jawab, dan layout detail Client Dashboard belum menjadi keputusan tersendiri. Setiap baris memuat identifier monospace (`JetBrains Mono` `.t-size3`), deskripsi singkat (`.t-size4`), badge status verbatim, dan satu tombol aksi primer/tautan langsung. |
| 6 | **Data Table** | `[Proposed]` / Belum Diimplementasikan (`table.tsx` belum ada di `components/ui/`) | Pembatas baris & header `1px solid var(--border)`, nol shadow. Mendukung varian **Balanced** (default) dan **Compact** (selektif untuk tabel inspeksi/audit padat). Header kolom `font-semibold` `.t-size3`, kode/ID/tanggal/nominal memakai `JetBrains Mono` + `tabular-nums`. Wajib terbungkus kontainer `overflow-x-auto` agar tidak memicu horizontal overflow halaman pada layar sempit. |
| 7 | **Search / Filter Bar** | `[Proposed]` / Belum Diimplementasikan | Terletak di atas Action Queue atau Data Table dengan `control_gap` `8px–12px`. Input pencarian (`radius 4px`), filter dropdown status verbatim, dan tombol reset filter yang jelas. Pada viewport sempit, filter menyusun ulang (wrap) atau masuk ke panel filter lipat. |
| 8 | **Form / Input** | Starter Primitive (`input.tsx`, `label.tsx`, `checkbox.tsx` — perlu adaptasi) | Radius `4px`, border `1px solid var(--input)`, bobot teks minimum `500`. Label selalu eksplisit di atas field (`.t-size3` `font-medium`), bukan mengandalkan placeholder saja. Pesan validasi error memakai `semantic-status.error` + ikon + teks jelas di bawah field. |
| 9 | **Select** | Starter Primitive (`select.tsx` — perlu adaptasi) | Trigger `radius 4px` + `1px` border. Panel menu non-modal menggunakan Pure Flat + surface tone terpisah + `1px` hairline border, **tanpa drop shadow dan tanpa backdrop scrim**. Item fokus/terpilih dibedakan lewat surface tint & tanda centang. |
| 10 | **Dialog** | Starter Primitive (`dialog.tsx` — perlu adaptasi) | Modal Dialog dengan radius `8px`, Pure Flat, **tanpa drop shadow**, dipisahkan dari latar menggunakan surface popover + `1px solid var(--border)` + **backdrop scrim (`Ya`)**. Judul `.t-size6` `font-semibold`, footer aksi dipisahkan hairline `1px` dengan urutan tombol yang aman (aksi destruktif menggunakan `semantic-status.error`, bukan Deep Industrial Vermilion). |
| 11 | **Dropdown** | Starter Primitive (`dropdown-menu.tsx` — perlu adaptasi; hapus `font-normal` pada `user-menu-content.tsx` saat implementasi) | Menu non-modal dengan radius `6px`, Pure Flat, surface tone terpisah + `1px` hairline border, **tanpa drop shadow dan tanpa backdrop scrim**. Seluruh item minimum `font-medium` (`500`), memiliki hover/focus-visible kontras tinggi. (Untuk komponen `Popover` berlaku aturan non-modal yang sama: tanpa scrim, tanpa drop shadow). |
| 12 | **Badge** | Starter Primitive (`badge.tsx` — perlu adaptasi) | Radius `4px`, border `1px`, teks `.t-size2`/`.t-size3` `font-medium` (atau `JetBrains Mono` untuk kode status/ID). Wajib memakai kombinasi **warna semantik + ikon + label status verbatim** (tidak pernah warna saja). |
| 13 | **Evidence Viewer (`40/60`)** | `[Proposed]` / Belum Diimplementasikan | Tata letak split asimetris **40% panel informasi & Manual Annotation (kiri) / 60% kanvas citra Original Evidence (kanan)** pada `lg+` (Keputusan #09). Kanvas menggunakan `border.media_frame` dan `radius.evidence_canvas` (`0px–4px`), mendukung pan/zoom non-destruktif, menampilkan metadata teknis read-only (`evidence_id`, `sha256_checksum`, `mime_type`, timestamp capture dalam `JetBrains Mono`). **Original Evidence mutlak read-only & immutable.** **Nol AI Advisory overlay / skor AI** pada Evidence klien (`ADR-001`). |
| 14 | **Annotation Overlay (Manual Only)** | `[Proposed]` / Belum Diimplementasikan | Lapisan SVG/Canvas terpisah di atas Original Evidence khusus untuk **Manual Annotation oleh Inspector atau Technical Reviewer** (bounding box/marker + label). Dapat di-toggle tampil/sembunyi tanpa memodifikasi biner asli. Tidak pernah mengaitkan atau merender hasil AI pada Client Evidence. |
| 15 | **Finding Panel** | `[Proposed]` / Belum Diimplementasikan | Menampilkan detail Finding (ID monospace, referensi Asset/Inspection Point, deskripsi temuan, daftar Manual Annotation terkait, status **Finding Decision** verbatim: `Confirmed`, `Returned`, `Rejected`, `Escalated`, serta slot **formal inspection severity** yang dipisahkan secara semantik dan menunggu nama level resmi `[Pending Source Input]` `BD-02`). |
| 16 | **Technical Review Panel** | `[Proposed]` / Belum Diimplementasikan | Workspace keputusan bagi Technical Reviewer: menampilkan daftar Evidence & Finding dari Inspection Session (`Submitted`), form keputusan review verbatim (`Confirmed`/`Returned`/`Rejected`/`Escalated`), catatan alasan wajib saat `Returned`/`Rejected`, serta kontrol otorisasi ketat (tidak pernah mengotomatiskan keputusan oleh AI). |
| 17 | **Report Layout** | `[Proposed]` / Belum Diimplementasikan | Tata letak dokumen inspeksi resmi & pratinjau cetak/PDF (Light surface bersih untuk keterbacaan cetak, pembatas hairline `1px`, header metadata monospace, ringkasan temuan terverifikasi, lampiran Original Evidence + Manual Annotation yang disetujui). Memisahkan status versi laporan resmi (lifecycle detail tetap `[Pending Source Input]`). |

### 6.2 Komponen AIVIS Field Mobile (12 Komponen)

Seluruh komponen Mobile memakai `responsive.dart` (`context.responsiveValue` / `MobileTabletLayout`), **Dark Mode Default** (dengan opsi Light Mode untuk keterbacaan di luar ruangan), **Pure Flat + `1px` Hairline** (`elevation: 0`), **Sharp Industrial (`4–8dp`)**, **`FontWeight.w500` minimum**, dan **touch target `>= 48dp`**.

| # | Komponen Mobile | Status Kode Aktual | Spesifikasi Desain & Aturan Implementasi |
| :---: | :--- | :--- | :--- |
| 1 | **Bottom Navigation** | `[Proposed]` / Belum Diimplementasikan | **Baseline navigasi resmi AIVIS Field (Keputusan #08)** di seluruh perangkat Mobile, termasuk saat dipakai pada tablet (`>= 600dp`). Adaptasi menjadi `NavigationRail` pada tablet **tidak otomatis diizinkan** dan berstatus **`[Proposed — Requires User Approval]`**. Surface flat + border atas `1px`, `elevation: 0` (nol shadow). Setiap item wajib memiliki target sentuh `>= 48dp` (`48 × 48 dp`), ikon + label `>= 12sp` `FontWeight.w500` (`w600` saat aktif), sorotan aktif Deep Industrial Vermilion. |
| 2 | **App Bar** | `[Proposed]` / Belum Diimplementasikan | Flat (`elevation: 0`), border bawah `1px`, tinggi minimal `56dp`. Menampilkan judul halaman (`sectionTitle` `w600`), indikator singkat status konektivitas/sinkronisasi, dan tombol aksi berukuran sentuh `>= 48dp`. |
| 3 | **Inspection Task Card** | `[Proposed]` / Belum Diimplementasikan | Flat card radius `6dp` + border `1px`. Menampilkan Work Order ID & Asset code (`JetBrains Mono` `monoTechnical`), lokasi/jadwal (`bodySecondary`), badge terpisah untuk **Business Status** (mis. `Released`/`In Progress`/`Submitted`) dan **Synchronization Status** (`Local Only`, `Pending`, `Syncing`, `Synced`, `Failed`, `Conflict`). |
| 4 | **Inspection Checklist (`BR-111`)** | `[Proposed]` / Belum Diimplementasikan | Daftar titik inspeksi terstruktur dengan kontrol input berukuran sentuh `>= 48dp`. Menampilkan progres kelengkapan wajib secara jelas serta penanda visual pengecualian/alasan wajib (`BR-111`) sebelum Inspector dapat melakukan final submit lokal (`Local Submitted`). |
| 5 | **Camera Capture** | `[Proposed]` / Belum Diimplementasikan | Antarmuka tangkap foto lapangan penuh (`SafeArea`, tombol shutter besar `>= 64dp` dengan kontras tinggi), menampilkan indikator titik inspeksi aktif dan metadata ringkas. Foto yang diambil langsung dikunci sebagai Original Evidence lokal (immutable sejak penangkapan + pencatatan checksum SHA-256). |
| 6 | **Evidence Preview** | `[Proposed]` / Belum Diimplementasikan | Menampilkan Original Evidence read-only dalam bingkai `1px` (`radius 0–4dp`), mendukung pinch-to-zoom non-destruktif (`InteractiveViewer`), metadata monospace (`sha256`, ukuran, status upload), serta toggle tampilan Manual Annotation. **Nol overlay AI.** |
| 7 | **Manual Annotation Controls** | `[Proposed]` / Belum Diimplementasikan | Kontrol menggambar/menempatkan anotasi manual oleh Inspector (toolbar sederhana dengan tombol `>= 48dp`, Undo, Hapus anotasi manual, Simpan sebagai objek terpisah dari biner asli). Tidak pernah merender atau mengubah piksel file Original Evidence. |
| 8 | **Sync Indicator** | `[Proposed]` / Belum Diimplementasikan | Komponen status terdedikasi yang selalu menampilkan salah satu dari 6 **Synchronization Status** verbatim (`Local Only`, `Pending`, `Syncing`, `Synced`, `Failed`, `Conflict`) dengan warna semantik + ikon + label teks, **terpisah secara visual** dari Business Status sesi inspeksi. |
| 9 | **Offline Banner** | `[Proposed]` / Belum Diimplementasikan | Banner tipis `1px` border di bawah App Bar saat perangkat offline (warna `semantic-status.informational` atau `warning`, ikon sinyal terputus, teks jelas bahwa data disimpan lokal dan akan disinkronkan saat koneksi tersedia). Tidak memblokir pengisian checklist lokal. |
| 10 | **Conflict Resolution (`409` / `BR-112`)** | `[Proposed]` / Belum Diimplementasikan | Tampilan khusus ketika backend mengembalikan `409 Conflict` atau status `Conflict`: memakai `semantic-status.error`, menampilkan perbandingan ringkas data lokal vs status otoritatif Server (`Server State Authority`), melarang penimpaan paksa diam-diam, dan menyajikan aksi resolusi eksplisit sesuai `BR-112`. |
| 11 | **Confirmation Dialogs** | `[Proposed]` / Belum Diimplementasikan | Modal Dialog flat (`elevation: 0`, nol shadow), radius `8dp` + `1px` border + **backdrop scrim (`Ya`)**. Wajib untuk tindakan penting seperti `Submit Inspection Session` (menegaskan bahwa sesi menjadi `Submitted` secara bisnis dan masuk antrean sinkronisasi). Tombol aksi minimal tinggi `48dp`. *(Menu dropdown/select non-modal tidak memakai backdrop scrim.)* |
| 12 | **Form Controls** | `[Proposed]` / Belum Diimplementasikan | TextField, Dropdown, Switch, Checkbox, Radio dengan radius `4dp` (`1px` border), teks input minimum `14sp` `FontWeight.w500`, tinggi minimum `48dp`, dan dukungan `ScrollViewKeyboardDismissBehavior.onDrag` (konsisten dengan `MobileTabletLayout`). |

---

## 7. Aturan Interaksi & State

### 7.1 Matriks 14 State Interaktif & Sistem

| # | State | Perilaku Visual & Aksesibilitas (Web & Mobile) | Token / Aturan Kunci |
| :---: | :--- | :--- | :--- |
| 1 | **Default** | Permukaan flat + `1px` hairline border, teks kontras tinggi bobot min. `500`/`w500`. | `--background`/`--card`, `--border`, `--foreground`. |
| 2 | **Hover (Web)** | Pergeseran tone permukaan yang lembut + penguatan kontras `1px` border; **tidak menambahkan drop shadow**. | `--accent` / variasi kontras border (`interaction.hover_active_states`). |
| 3 | **Focus-visible (Web)** | Focus-visible wajib terlihat jelas dengan **outline `2px`** dan **offset `2px`** pada navigasi keyboard untuk seluruh kontrol interaktif. | `interaction.focus_ring_keyboard`. Kontras `--ring` wajib diverifikasi pada Dark dan Light Mode; status runtime tetap **`[Not Validated]`** sampai pengujian aktual dilakukan. |
| 4 | **Pressed / Active** | Pergeseran tone permukaan lebih tegas (Web) atau feedback ripple/opacity terkendali + border aktif (Mobile). Item navigasi aktif memakai Deep Industrial Vermilion + `font-semibold`/`w600`. | `color.accent_candidate_a_deep_vermilion` (aktif navigasi/CTA). |
| 5 | **Disabled** | Opasitas terkontrol (`~0.5`) dengan teks tetap terbaca, kursor `not-allowed` (Web), `aria-disabled` / `onPressed: null` (Mobile), tanpa respons hover/press. | `--muted`, `--muted-foreground`. |
| 6 | **Loading** | Skeleton flat (`skeleton.tsx` Web / placeholder flat Mobile) dengan border `1px` untuk pemuatan halaman/tabel; spinner inline pada tombol aksi yang sedang memproses (mencegah double-submit). | `spinner.tsx`, `skeleton.tsx` (tanpa animasi berlebihan; patuhi reduced-motion). |
| 7 | **Success** | Warna `semantic-status.success` + ikon `Check` + pesan/label verbatim (`Synced`, `Verified`, `Confirmed`, dll.). | `semantic-status.success`. |
| 8 | **Warning** | Warna `semantic-status.warning` (teks gelap di atas latar amber) + ikon `AlertTriangle`/`Clock` + pesan/label verbatim (`Pending`, `Returned`, `Need Information`). | `semantic-status.warning`. |
| 9 | **Error** | Warna `semantic-status.error` (`--destructive`) + ikon `XOctagon` + pesan penyebab dan langkah pemulihan (bukan Deep Industrial Vermilion). | `semantic-status.error`. |
| 10 | **Empty** | State kosong terstruktur di dalam kontainer flat `1px`: ikon netral, judul jelas (`.t-size5`/`sectionTitle`), penjelasan singkat, dan maksimal satu CTA relevan sesuai otorisasi pengguna. | `--muted-foreground`, `--border`. |
| 11 | **Offline** | Offline Banner non-blocking + penanda status lokal pada antrean; tidak menghentikan input checklist lokal AIVIS Field. | `semantic-status.informational` / `warning`. |
| 12 | **Synchronizing** | Ikon sinkronisasi berputar halus (hormati reduced-motion) + label verbatim `Syncing` + progres berkas Evidence bila sedang mengunggah. | `semantic-status.informational`. |
| 13 | **Sync failed** | Status verbatim `Failed` dengan `semantic-status.error`, ringkasan alasan kegagalan (mis. timeout/503 — **tidak menyimpulkan status server dari timeout saja**, rekonsiliasi via endpoint status), dan tombol retry idempoten. | `semantic-status.error` + `BR-112`. |
| 14 | **Conflict** | Status verbatim `Conflict` dengan `semantic-status.error`, menghentikan overwrite lokal otomatis, dan membuka alur Conflict Resolution yang tunduk pada `Server State Authority`. | `semantic-status.error` + `BR-112`. |

### 7.2 Pemisahan Wajib Status Bisnis vs Sinkronisasi vs Keputusan Finding

UI **dilarang keras** menggabungkan empat kelompok status berikut ke dalam satu badge atau satu warna yang rancu:

| Dimensi Status | Nilai Verbatim Resmi (`GLOSSARY.md`) | Penempatan Visual Wajib |
| :--- | :--- | :--- |
| **Inspection Session Business Status** | `In Progress`, `Submitted` | Badge domain utama pada header sesi / kartu tugas. Mengikuti otoritas bisnis (finalisasi lokal != terkonfirmasi server). |
| **Synchronization Status** | `Local Only`, `Pending`, `Syncing`, `Synced`, `Failed`, `Conflict` | Komponen `Sync Indicator` terpisah (kolom/baris tersendiri). `Submitted` **tidak pernah** disamakan dengan `Synced`. |
| **Finding Decision** | `Confirmed`, `Returned`, `Rejected`, `Escalated` | Badge keputusan review pada Finding Panel & Technical Review Panel. Tidak merepresentasikan keseluruhan lifecycle Finding (`[Pending Source Input]`). |
| **Formal Inspection Severity** | `[Pending Source Input]` (`BD-02`) | Slot terpisah secara semantik khusus penilaian Technical Reviewer (bukan isolasi fisik data). Dilarang memakai Deep Industrial Vermilion dan dilarang memakai skor kepercayaan AI. |

---

## 8. Aturan Responsive Layout (Web & Mobile)

*Catatan: Perilaku layout di bawah ini yang belum diuji pada halaman aplikasi nyata diberi label `[Proposed]` / `[Not Validated]` dan wajib diverifikasi saat implementasi Phase 3.*

### 8.1 AIVIS Web Responsive Rules (`app.css` + Tailwind v4)

| Rentang Viewport | Breakpoint Acuan | Perilaku Layout (`[Proposed]` / `[Not Validated]`) |
| :--- | :--- | :--- |
| **Compact / Mobile Web** (`< 640px`) | Base, `bp360` (`360px`), `bp400` (`400px`), `bp575` (`575px`) | Sidebar Staff ditutup menjadi `Sheet` drawer; Client Header menyusut ke menu drawer ringkas. Seluruh grid KPI/Action Queue menumpuk 1 kolom. Tabel dibungkus `overflow-x-auto`. Evidence Viewer bertumpuk vertikal (kanvas Original Evidence di atas, panel info & Manual Annotation di bawah). Dialog menyesuaikan lebar layar dengan margin aman (`16px`). |
| **Intermediate / Tablet Web** (`640px – 1023px`) | `sm` (`640px`), `md` (`768px`) | Sidebar Staff tetap drawer atau rail ringkas; KPI Cards 2 kolom; Action Queue lebar penuh; Evidence Viewer tetap bertumpuk vertikal agar kanvas Original Evidence tidak terlalu sempit. |
| **Desktop** (`1024px – 1279px`) | `lg` (`1024px`) | Persistent left sidebar aktif (dapat di-collapse). Dashboard menampilkan Action Queue utama + KPI sekunder (2–4 kolom ringkas). **Evidence Viewer mengaktifkan Asymmetric Split `40/60`** (40% kiri info/Manual Annotation, 60% kanan Original Evidence). |
| **Wide Desktop** (`>= 1280px`) | `xl` (`1280px`), `2xl` (`1536px`) | Konten operasional memiliki lebar baca terkendali (atau fluid terkontrol untuk Data Table & Evidence Viewer `40/60`) sehingga kolom tabel dan foto Evidence memanfaatkan ruang ekstra tanpa baris teks menjadi terlalu panjang (`max-w` untuk blok paragraf). |

### 8.2 AIVIS Field Mobile Responsive Rules (`responsive.dart`)

| Rentang Viewport | Helper Acuan (`responsive.dart`) | Perilaku Layout |
| :--- | :--- | :--- |
| **Compact Mobile** (`< 360dp`) | `context.isCompactMobile` | Padding horizontal `12dp` (`Observed` di `MobileTabletLayout`). Kartu tugas dan tombol aksi disusun vertikal agar tidak overflow; teks mengikuti kolom `isCompactMobile` Bagian 4.2 (`>= 12sp` metadata, `>= 14sp` body); seluruh tombol & Bottom Navigation tetap `>= 48dp`. |
| **Standard Mobile** (`360dp – 599.99dp`) | `context.isStandardMobile` | Padding horizontal `16dp` (`Observed` di `MobileTabletLayout`). Layout satu kolom dengan Persistent Bottom Navigation, `SafeArea`, dan proteksi scroll vertikal (`protectMobileOverflow: true` untuk form/checklist). Evidence Viewer menempatkan preview foto Original Evidence di bagian atas + lembar kontrol/Manual Annotation di bawah (`[Proposed]` / `[Not Validated]`). |
| **Tablet** (`>= 600dp`) | `context.isTablet` | Padding horizontal `24dp` (`Observed` di `MobileTabletLayout`). Menggunakan **Persistent Bottom Navigation** sebagai baseline navigasi (`NavigationRail` berstatus `[Proposed — Requires User Approval]`, tidak otomatis diizinkan). `tabletView` dapat mengatur area konten master-detail (mis. daftar Inspection Points di kiri dan detail/preview Evidence di kanan, `[Proposed]` / `[Not Validated]`) dengan tetap mematuhi `SafeArea` dan target sentuh `>= 48dp`. |

---

## 9. Aturan Implementasi untuk AI Agent (12 Aturan Wajib)

Seluruh AI Agent (Antigravity, Kilo Code, dan Codex sebagai auditor) **wajib mematuhi 12 aturan berikut** ketika merancang, menulis, atau mereview antarmuka AIVIS Sentinel:

1. **Hormati Fondasi CSS Web Existing:** Selalu gunakan `aivis-web/resources/css/app.css` sebagai basis; pertahankan `--font-sans`, `.t-size1`..`.t-size13`, `bp360`, `bp400`, `bp575`, sistem token OKLCH (`:root` dan `.dark`), `--sidebar*`, serta `--chart-1..5`.
2. **Jangan Hapus atau Ganti `.t-size[n]`:** Seluruh ukuran tipografi Web wajib memakai utilitas `.t-size1`..`.t-size13` yang sesuai perannya; jangan menggantinya dengan skala baru atau nilai `px` arbitrer yang memutus konsistensi responsif.
3. **Gunakan `responsive.dart` sebagai SSOT Mobile:** Seluruh adaptasi layar Flutter wajib menggunakan `ResponsiveContext` (`isCompactMobile`, `isStandardMobile`, `isTablet`, `responsiveValue`) dan `MobileTabletLayout`; dilarang membuat sistem breakpoint kedua atau menyalin breakpoint Web ke Flutter.
4. **Tegakkan Bobot Font Minimum `500` / `FontWeight.w500`:** Jangan gunakan `400` (`font-normal` / `FontWeight.w400`) sebagai default atau minimum, dan jangan pernah gunakan `300` (`font-light` / `FontWeight.w300`). Verifikasi pemuatan bobot `500`/`600`/`700` untuk `Instrument Sans` dan `JetBrains Mono`.
5. **Terapkan Pure Flat + `1px` Hairline Tanpa Drop Shadow:** Jangan menambahkan `shadow-*` (Tailwind) atau `elevation > 0` (Flutter) pada card, panel, tabel, dialog, sheet/drawer, dropdown, popover, maupun navigasi; gunakan pembedaan surface tone + `1px` hairline border. Terapkan backdrop scrim **hanya** untuk overlay modal (Modal Dialog & Modal Sheet/Drawer), dan **jangan** gunakan scrim untuk menu non-modal (Dropdown, Popover, Select menu).
6. **Jaga Geometri Sharp Industrial (`4–8px`) & Kanvas Evidence Non-Clipping:** Gunakan radius `4px` (button/input), `6px` (card), `8px` (dialog/container), dan `0px–4px` untuk kanvas citra Original Evidence.
7. **Pisahkan Primary Accent secara Semantik dari Semantic Status & Severity:** Deep Industrial Vermilion (`oklch(0.51 0.20 30)` kandidat, target kontras `>= 5.2:1` vs putih) hanya untuk primary accent — **dilarang** dipakai untuk error, corrosion, warning, atau inspection severity. Jangan pernah memakai `#e44620` mentah dengan teks putih (`4.04:1` gagal WCAG AA). Pemisahan ini bersifat semantik UI, bukan isolasi fisik data.
8. **Terapkan Dark Mode Default dengan Dukungan Light Mode Penuh:** Pastikan tampilan default Web dan Mobile adalah Dark Mode sementara Light Mode tetap berfungsi penuh dengan kontras WCAG AA (`>= 4.5:1`) pada kedua mode.
9. **Terapkan Role-Based Navigation & Staff Action-Queue First Tanpa Mempercayai UI sebagai Keamanan:** Gunakan persistent left sidebar (Staff Web), compact horizontal header (Client Web), persistent bottom navigation sebagai baseline resmi Mobile (target sentuh `>= 48dp`; `NavigationRail` di tablet tetap `[Proposed — Requires User Approval]`), dan prioritaskan Action Queue di atas KPI Cards pada **Staff Dashboard** (layout detail Client Dashboard belum menjadi keputusan tersendiri; Finance & role lain dapat menerima variasi konten sesuai tanggung jawab). Otorisasi final tetap wajib ditegakkan di backend.
10. **Jaga Immutability Original Evidence & Kepatuhan Mutlak `ADR-001`:** Evidence Viewer Web menggunakan split `40/60` dengan Original Evidence read-only; overlay yang diizinkan pada Client Evidence **hanya Manual Annotation (Inspector/Reviewer)**. **Dilarang keras** menambahkan AI Advisory overlay, tombol "Analyze Client Evidence with AI", atau jalur pengiriman Original Evidence klien / data rahasia industri ke provider/model AI mana pun.
11. **Pisahkan Status Domain secara Verbatim:** Jangan mencampur `Inspection Session Business Status` (`In Progress`, `Submitted`), `Synchronization Status` (`Local Only`, `Pending`, `Syncing`, `Synced`, `Failed`, `Conflict`), `Finding Decision` (`Confirmed`, `Returned`, `Rejected`, `Escalated`), dan `Formal Inspection Severity` (`[Pending Source Input]` `BD-02`). Gunakan warna semantik + ikon + label verbatim.
12. **Jangan Menyalin Aset Proprietary Registix atau Mengarang Requirement:** Dilarang menyalin font berlisensi, gambar, logo, atau kode Registix. Jika ada detail bisnis (seperti nama level severity resmi `BD-02` atau kebijakan 2FA `BD-04`) yang masih `[Pending Source Input]` / `[Pending Decision]`, gunakan placeholder struktural yang jelas dan rujuk [OPEN-QUESTIONS.md](../99-project-control/OPEN-QUESTIONS.md) alih-alih mengarang aturan baru.

---

## 10. Keterbatasan, Item `Unknown`, & Verifikasi Sebelum Implementasi Phase 3

Item berikut secara jujur dicatat sebagai **`Unknown`** atau **`[Not Validated]`** dan wajib diverifikasi pada tahap implementasi terkait sebelum mengklaim kesiapan produksi:

| # | Area | Status | Keterbatasan / Tindakan Verifikasi yang Diperlukan |
| :---: | :--- | :---: | :--- |
| 1 | Dashboard operasional Registix (`pro.registix.com`) | `Unknown` | Berada di balik autentikasi (`Not Publicly Observable`); desain operasional AIVIS disusun dari domain AIVIS Sentinel + 10 Keputusan Desain, bukan meniru dashboard privat Registix. |
| 2 | Breakpoint menengah & state interaktif Registix (`:hover`, `:focus-visible`, `:disabled`) | `Unknown` | Tidak teramati pada tangkapan pasif Awwwards MCP. AIVIS Web memakai breakpoint existing `app.css` + Tailwind v4 dan wajib menguji seluruh state interaktif secara langsung saat implementasi. |
| 3 | Manifest bobot font aktual `@fonts` pada `aivis-web/resources/views/app.blade.php` | `Unknown` | Direktif `@fonts` ada di L37, namun daftar bobot `Instrument Sans` yang benar-benar dimuat belum diverifikasi di runtime. Wajib dipastikan memuat bobot `500`, `600`, `700` dan menambahkan pemuatan `JetBrains Mono` (`500`, `600`, `700`). |
| 4 | Verifikasi kontras runtime token warna final (Dark & Light Mode) | `[Not Validated]` | Kandidat Deep Industrial Vermilion (`oklch(0.51 0.20 30)`), pasangan `--destructive`, `--ring`, serta token `success`/`warning`/`informational` wajib diukur ulang di browser (DevTools/axe) dan Flutter untuk memastikan `>= 5.2:1` (primary accent vs putih) dan `>= 4.5:1` (seluruh teks semantik WCAG AA). |
| 5 | Anomali `.dark` `--sidebar-primary` & `--sidebar-primary-foreground` di `app.css` | `Observed` (belum diperbaiki) | Keduanya saat ini bernilai `oklch(0.985 0 0)` (L132–L133 `app.css`); wajib diperbaiki saat implementasi tema Web agar kontras teks sidebar aktif terbaca. |
| 6 | Nama level resmi `inspection_severity` | `[Pending Source Input]` (`BD-02`) | Daftar tingkat keparahan resmi Finding belum memiliki sumber tertulis final; badge severity baru menyediakan slot yang dipisahkan secara semantik (bukan isolasi fisik data) sampai `BD-02` masuk. |
| 7 | Verifikasi layout nyata pada viewport target | `[Not Validated]` | Pengujian nyata Web (`360px`, `400px`, `575px`, `768px`, `1024px`, `1440×900`, `1536px`) dan Flutter (`<360dp`, `390×844dp`, `>=600dp` tablet) untuk overflow, scroll, Evidence Viewer `40/60`, dan touch target `>= 48dp` baru dapat dilakukan setelah komponen diimplementasikan pada Phase 3. |
| 8 | Strategi bundel font Flutter (`Instrument Sans` & `JetBrains Mono`) | `[Pending Decision]` (terkait `BD-03`) | Pemilihan antara local bundled font assets (mendukung penuh offline-first AIVIS Field) vs package eksternal perlu diputuskan saat `BD-03`; local asset bundling direkomendasikan agar tidak membutuhkan akses jaringan untuk merender font di lapangan. |

---

## 11. Logo System & Brand Asset Usage (Approved Addendum — `v0.5`)

> **Status Addendum:** `Approved Addendum — User Approved` (`v0.5`, dicatat pada [DOCUMENTATION-CHANGELOG.md](../99-project-control/DOCUMENTATION-CHANGELOG.md) sebagai `v1.7`, `2026-12-18`)  
> **Batas Integritas Baseline:** Bagian 1 hingga Bagian 10 pada dokumen ini tetap merupakan **`Approved Baseline — User Approved` (`v0.3`)** tanpa perubahan satu pun terhadap keputusan desain (termasuk `Dark Mode Default`), token warna, tipografi, breakpoint, spasi, radius, komponen, maupun aturan implementasi. Bagian 11 ini adalah **addendum resmi yang telah disetujui pengguna (`Approved Addendum — User Approved`)** sebagai aturan penggunaan identitas logo; persetujuan ini **tidak** berarti pengujian visual runtime (`Not Validated`, `Pending Validation`, `Pending Implementation`) telah PASS ataupun source code aplikasi telah diubah.

### 11.1 Official Logo Variants

Identitas visual AIVIS Sentinel menggunakan dua varian aset logo PNG resmi dari desain yang sama:

| Varian Resmi | Nama File Resmi | Karakteristik | Konteks Penggunaan Utama |
| :--- | :--- | :--- | :--- |
| **1. Symbol Only** | `aivis-logo-symbol.png` | Hanya menampilkan simbol grafis AIVIS tanpa tulisan `AIVIS` maupun `SENTINEL`; mempertahankan bentuk, proporsi, warna (merah-oranye, dark charcoal, abu-abu), dan detail simbol dari desain sumber asli dengan latar transparan. | Mobile splash screen, application icon, favicon, collapsed sidebar (Web), compact navigation, dan konteks UI dengan ruang terbatas. |
| **2. Horizontal Logo Lockup** | `aivis-logo-horizontal.png` | Menampilkan simbol di sebelah kiri dan wordmark lengkap `AIVIS SENTINEL` di sebelah kanan; mempertahankan jenis huruf, bentuk, jarak, warna, dan komposisi asli dari desain sumber dengan latar transparan. | Expanded sidebar (Web), halaman login (`auth-split-layout`), halaman identitas aplikasi, dokumentasi proyek, presentasi, dan media yang membutuhkan identitas nama proyek secara eksplisit. |

#### Inventaris Aset Brand Aktual di Repository (`2026-12-18`)

Terdapat dua kondisi aset yang terpisah secara jelas:

1. **Official PNG Assets — `Available — Pre-existing User Assets`:**
   - Kedua file resmi (`aivis-logo-symbol.png` dan `aivis-logo-horizontal.png`) merupakan aset pra-eksisting yang disediakan pengguna dan telah tersedia di direktori Web maupun Mobile (dipertahankan utuh tanpa dimodifikasi, dikompresi, dikonversi, atau dipindahkan):
   - **AIVIS Web:** `aivis-web/public/img/aivis-logo-symbol.png` (`724 × 724 px`, `73,688 B`, PNG valid dengan transparansi alpha, hanya simbol, SHA-256 `465D24736C37C12D5BFCB36BF5CDFB686332887A1F82D506B969CDDBBEF3FDAB`) dan `aivis-web/public/img/aivis-logo-horizontal.png` (`2172 × 724 px`, `90,845 B`, PNG valid dengan transparansi alpha, simbol + wordmark lengkap, SHA-256 `AD4D62B7D3CCAEDA4B8FDDCF5056A2CFBAB84ED6FC28D42960973E8B9FA96583`).
   - **AIVIS Field Mobile:** `aivis_mobile/assets/images/aivis-logo-symbol.png` dan `aivis_mobile/assets/images/aivis-logo-horizontal.png` (pemeriksaan read-only memverifikasi keberadaan, format PNG, dimensi `724 × 724 px` / `2172 × 724 px`, serta SHA-256 **identik bit-for-bit** dengan salinan Web; keduanya belum didaftarkan pada `pubspec.yaml`).
2. **Master Source Asset — `Blocked — Source Asset Missing`:**
   - File sumber master yang diharapkan (`assets/brand/source/aivis-logo-master.webp`) belum tersedia pada repository.
   - Status **`Blocked — Source Asset Missing`** hanya berlaku secara spesifik untuk:
     - Pengarsipan master original.
     - Reproses atau konversi ulang dari master.
     - Pembuatan turunan baru yang memerlukan master original.
     - Pemeliharaan provenance sumber master.

#### Dampak terhadap Implementasi
- `Missing Master Source` **tidak menghalangi** penggunaan dua aset PNG pra-eksisting (`aivis-logo-symbol.png` dan `aivis-logo-horizontal.png`) yang telah disediakan pengguna.
- Integrasi kedua PNG tersebut ke komponen aplikasi mengikuti aturan resmi pada Logo System Addendum ini (`Approved Addendum — User Approved`, `v0.5`) sesuai jadwal fase implementasi terkait.
- Persetujuan penggunaan aset maupun ketersediaan PNG pra-eksisting **tidak** otomatis menjadi persetujuan implementasi source code; pendaftaran di `pubspec.yaml`, pengubahan komponen Sidebar, Header, Login, atau Splash Screen, serta pembuatan salinan/penggantian file existing dilarang dilakukan pada tahap dokumentasi ini.

### 11.2 Logo Usage Rules

1. `aivis-logo-symbol.png` (symbol-only) dan `aivis-logo-horizontal.png` (horizontal lockup) adalah dua varian resmi dari identitas yang sama.
2. Jangan menggunakan horizontal lockup apabila ruang terlalu sempit sehingga tulisan `AIVIS SENTINEL` tidak terbaca; gunakan varian symbol-only (`aivis-logo-symbol.png`).
3. Jangan menggunakan symbol-only untuk menggantikan horizontal lockup pada konteks yang secara khusus memerlukan identitas nama lengkap proyek.
4. Jangan meregangkan, memiringkan, memotong bagian logo, atau mengubah rasio aspek aset logo.
5. Jangan mengubah warna resmi logo secara sembarangan.
6. Jangan menambahkan drop shadow, glow, outline, gradient, bevel, atau efek dekoratif apa pun pada logo.
7. Pertahankan transparansi PNG pada seluruh penempatan aset.
8. Jangan menambahkan background hitam atau putih permanen ke dalam file logo.
9. Jangan mengetik ulang tulisan `AIVIS SENTINEL` di atas atau di sebelah horizontal lockup (`aivis-logo-horizontal.png`) yang sudah memiliki wordmark.
10. Berikan *clear space* yang memadai di sekeliling logo.
11. Pastikan logo tidak bertabrakan dengan elemen navigasi, judul halaman, maupun komponen UI lainnya.
12. Ukuran minimum tampilan (*minimum display size*) wajib divalidasi melalui pengujian visual nyata; jangan mengarang angka final sebelum pengujian dilakukan.
13. Jangan secara otomatis menggunakan CSS `filter`, `invert()`, `opacity`, atau `mix-blend-mode` untuk memodifikasi tampilan logo.

### 11.3 Background & Dark Mode

Aset logo resmi AIVIS Sentinel saat ini memuat simbol merah-oranye, elemen *dark charcoal*, detail abu-abu, wordmark `AIVIS` berwarna gelap, serta tulisan `SENTINEL` berwarna abu-abu di atas latar PNG transparan. Karena `Dark Mode Default` merupakan arah desain yang disetujui (Bagian 1 #02), penggunaan logo secara langsung di atas surface gelap berpotensi membuat wordmark dan detail simbol kehilangan keterbacaan. Untuk menjaga keterbacaan dan keutuhan identitas, terapkan tiga aturan berikut:

- **Aturan A — Light Surface:**
  - Kedua logo resmi boleh digunakan **langsung** di atas surface terang.
  - Ini merupakan penggunaan utama yang disarankan untuk kedua aset PNG saat ini.

- **Aturan B — Dark Surface (Aturan Penggunaan Sementara):**
  - Jika logo harus ditampilkan pada area aplikasi dengan background gelap, terapkan ketentuan sementara berikut:
    1. Tempatkan logo di atas **panel/container terang yang terpisah dari file gambar**.
    2. Background panel **tidak boleh** dibakar atau digabungkan ke dalam file PNG.
    3. Panel harus memberikan kontras memadai bagi seluruh bagian simbol dan wordmark.
    4. Jangan membuat nilai token warna baru secara sepihak.
    5. Jangan mengubah warna atau komposisi logo.
    6. Jangan menggunakan CSS `filter`, `invert()`, `opacity`, atau `mix-blend-mode` untuk memaksa keterbacaan logo.
    7. Padding dan ukuran panel harus proporsional terhadap logo dan tidak memotong elemen visual.
    8. Clear space dan ukuran minimum final tetap berstatus belum tervalidasi.
  - Aturan ini berlaku untuk:
    - Expanded sidebar Web.
    - Halaman login dengan tema gelap.
    - Mobile splash screen apabila memakai Dark Mode.
    - Area navigasi atau identitas aplikasi lain dengan surface gelap.

- **Aturan C — Varian Khusus Dark Mode:**
  - Varian wordmark terang atau alternatif khusus Dark Mode **belum menjadi aset resmi**.
  - Pembuatan varian tersebut memerlukan persetujuan eksplisit pengguna (`Pending Design Decision`).
  - Jangan menganggap varian Dark Mode otomatis menjadi bagian dari dua PNG resmi yang ada.
  - Jangan melakukan redesign simbol atau mengubah identitas utama.

### 11.4 Accessibility

- Ketika logo berfungsi sebagai identitas utama aplikasi atau tautan beranda, wajib menyertakan *alternative text* yang bermakna, misalnya `alt="AIVIS Sentinel"` (Web) atau `semanticLabel: 'AIVIS Sentinel'` (Flutter).
- Apabila logo murni dekoratif dan nama aplikasi sudah tersedia sebagai teks yang dapat diakses oleh *screen reader* di sebelahnya, gunakan pendekatan *alternative text* dekoratif yang sesuai (`alt=""` + `aria-hidden="true"` di Web; `ExcludeSemantics` di Flutter).
- Jangan membiarkan *screen reader* membacakan nama aplikasi dua kali akibat simbol dan wordmark ditampilkan bersamaan.

### 11.5 Validation Status (Logo System)

Seluruh aspek validasi visual di bawah ini **belum diuji pada antarmuka runtime** (tidak ada klaim kontras telah lulus sebelum pengujian nyata dilakukan) dan mempertahankan status berikut:

| Aspek Logo System | Status Validasi | Catatan |
| :--- | :---: | :--- |
| **Logo pada light surface** | `Recommended Usage` | Penggunaan utama yang disarankan untuk kedua PNG resmi saat ini. |
| **Logo pada dark surface dengan light container** | `Proposed — Not Validated` | Penempatan sementara di atas panel terang terpisah sesuai Aturan B; proporsi panel & kontras nyata belum diuji. |
| **Dark-mode standalone logo variant** | `Pending Design Decision` | Varian wordmark terang khusus Dark Mode belum tersedia/disetujui dan membutuhkan persetujuan eksplisit pengguna. |
| **Kontras dan keterbacaan runtime** | `Pending Validation` | Kontras aktual pada Light Mode, Dark Mode container, serta berbagai kepadatan layar belum diuji pada runtime aplikasi. |
| **Clear space** | `Proposed — Not Validated` | Rasio/nilai jarak aman final belum diuji pada layout nyata. |
| **Minimum display size** | `Proposed — Not Validated` | Ambang ukuran minimum keterbacaan wordmark & simbol belum diuji secara visual; tidak ada angka final yang dikarang. |
| **Mobile splash visual validation** | `Pending Implementation` | Menunggu implementasi splash screen Flutter dan uji perangkat nyata (`< 360dp`, `390dp`, `>= 600dp`). |
| **Favicon readability** | `Pending Validation` | Keterbacaan `aivis-logo-symbol.png` pada ukuran kecil (`16×16` / `32×32 px`) belum diverifikasi secara visual di tab browser. |

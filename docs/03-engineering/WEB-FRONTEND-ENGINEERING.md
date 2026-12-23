# Web Frontend Engineering Guide — AIVIS Sentinel (`aivis-web/resources/`)

> **Single Source of Truth (SSOT):** Standar pengembangan frontend Web untuk **Staff Portal** dan **Client Portal** berbasis **React 19 + TypeScript + Inertia v3 + Tailwind CSS v4 + shadcn/ui + Wayfinder + Vite Plus**.

---

## 1. Stack Terverifikasi & Pondasi Visual `[Verified]`

| Komponen | Konfigurasi Terverifikasi di `aivis-web/` |
| :--- | :--- |
| **React & TypeScript** | `react ^19.2.0`, `react-dom ^19.2.0`, `typescript ^5.7.2`, React Compiler aktif di `vite.config.ts` (`react({ compiler: true })`). |
| **Inertia v3** | `@inertiajs/react ^3.0.0`, `@inertiajs/vite ^3.0.0`, `inertiajs/inertia-laravel v3.8.0`. **Axios telah dihapus di Inertia v3** — gunakan form/router Inertia atau hook `useHttp` bawaan v3. |
| **Tailwind CSS v4 & shadcn/ui** | `tailwindcss ^4.0.0`, `@tailwindcss/vite ^4.1.11`, shadcn/ui style `new-york` (`lucide-react`, Radix UI primitives) di `components.json`. |
| **Pondasi Styling Awal (`app.css`)** | `aivis-web/resources/css/app.css` (commit `827c9cc`) adalah pondasi styling visual awal AIVIS Sentinel — **wajib dipertahankan dan dilanjutkan secara konsisten**, tidak ditimpa/dihapus sepihak. |
| **Typed Routing** | Laravel Wayfinder (`@laravel/vite-plugin-wayfinder ^0.1.3`) — impor route/action terketik dari `@/actions/` dan `@/routes/`. |
| **Build, Lint & Format** | Vite Plus (`vite-plus 1.8.0`): `npm run dev` (`vp dev`), `npm run build` (`vp build`), `npm run check` (`vp check` dengan `denyWarnings: true` & `typeAware: true`), `npm run types:check` (`tsc --noEmit`). |

---

## 2. Organisasi Halaman & Pemisahan Portal `[Proposed]`

```text
aivis-web/resources/js/
├── components/
│   ├── ui/                 # Komponen shadcn/ui (jangan ubah pola bawaan kecuali perlu)
│   ├── staff/              # Komponen spesifik Staff Portal (WO, Evidence viewer, Manual annotation overlay; panel evaluasi AI uji terisolasi [Proposed])
│   └── client/             # Komponen spesifik Client Portal (read-only report viewer, tenant-scoped cards)
├── layouts/
│   ├── staff-layout.tsx    # Navigasi & shell Staff Portal
│   └── client-layout.tsx   # Navigasi & shell terisolasi Client Portal
├── pages/
│   ├── auth/               # Halaman Fortify existing (tanpa register.tsx)
│   ├── settings/           # Pengaturan profil/keamanan (evaluasi hapus delete-user.tsx pada BD-03)
│   ├── staff/              # Halaman Staff Portal (projects, assets, plans, work-orders, sessions, findings, reports, invoices, reinspections, audit)
│   └── client/             # Halaman Client Portal (projects, reports, invoices, requests — strict client_id scope)
└── types/                  # Kontrak tipe TypeScript domain (selaras dengan Inertia props & V1 Resources)
```

---

## 3. Aturan Khusus UI Domain AIVIS Sentinel `[Confirmed]` / `[Proposed]`

1. **Inertia v3 Best Practices:**
   - Gunakan `Inertia::optional()`, `Inertia::defer()` (wajib disertai pulsing/animated skeleton untuk empty state), `Inertia::merge()`, dan `useHttp` — jangan pernah menggunakan `Inertia::lazy()` (sudah dihapus) atau menambahkan Axios.
   - Aktifkan skill Boost `inertia-react-development` dan `tailwindcss-development` saat mengembangkan UI.
2. **Evidence Viewer & Manual Annotation Overlay (Non-Destruktif):**
   - Original Evidence klien selalu ditampilkan sebagai lapisan citra dasar *read-only* dengan indikator verifikasi integritas (`SHA-256 Verified`).
   - Overlay Annotation pada Client Evidence Viewer di-render terpisah dari rancangan `evidence_annotations` **khusus untuk anotasi manual** dengan kontrol toggle per `author_type` (`Inspector`, `Technical Reviewer` — `[Proposed Example — Not Official Enum]`). **AI Advisory tidak boleh menjadi pilihan overlay maupun ditampilkan di atas Original Evidence klien** ([EVIDENCE-STORAGE.md](../02-architecture/EVIDENCE-STORAGE.md), [ADR-001](../07-decisions/ADR-001-kilo-gateway-free-router-policy.md)).
3. **Pagar Visual UI untuk Visual Intelligence (Phase 4 — Tampilan Evaluasi Data Uji Terisolasi `[Proposed]`):**
   - Panel hasil AI Preliminary Analysis dan AI Advisory hanya digunakan pada tampilan evaluasi dataset/fixture uji terisolasi (bukan pada Original Evidence klien) dan wajib menampilkan banner disclaimer non-sertifikasi yang mencolok (*"Advisory Only — Bukan Konfirmasi Finding, Bukan Severity Resmi, Bukan Sertifikasi Kelayakan Aset"*).
   - `confidence_score` ditampilkan dengan label terpisah dan tidak boleh memakai warna/badge yang identik dengan level `formal_severity` Technical Reviewer.
4. **Kejelasan Status Sync & Revisi:**
   - Pada review Session, tampilkan secara terpisah badge **Inspection Session Status** (`Submitted`) dan **Synchronization Status** (`Synced` / `Pending` / `Conflict`), serta penanda versi revisi (`BR-112`) bila pernah dikoreksi.
5. **Verifikasi Frontend Wajib:**
   - `npm run check` (`vp check`) tanpa warning.
   - `npm run types:check` (`tsc --noEmit`) tanpa error TypeScript.
   - `npm run build` lulus bersih tanpa error Vite manifest.

---

## 4. UI Component Selection and Implementation Standards `[Proposed — Awaiting Independent Review & User Approval]`

> **Status Revisi Bagian 4–6:** `Draft / Proposed — Menunggu Independent Review & Persetujuan Pengguna`. Penambahan ini melengkapi panduan implementasi Web dan tidak mengubah status persetujuan `UI-DESIGN-SYSTEM.md` (`v0.3` / `v0.5`) maupun `UI-IMPLEMENTATION-PLAN.md` (`v0.5`).

### A. `shadcn/ui` as Preferred Component Foundation

1. `shadcn/ui` merupakan pilihan utama untuk komponen UI Web AIVIS Sentinel apabila komponen yang tersedia sesuai dengan kebutuhan fungsional dan arsitektur.
2. Gunakan dan adaptasi komponen yang sudah tersedia di `aivis-web/resources/js/components/ui/` (saat ini terverifikasi `26` file primitif bergaya `new-york` telah tersedia di repositori).
3. Jangan membuat ulang komponen dasar (seperti tombol, dialog, input, select, badge, tabel dasar, sidebar, atau tooltip) apabila komponen yang sesuai sudah tersedia dan dapat digunakan kembali.
4. Komponen `shadcn/ui` boleh dan perlu disesuaikan dengan identitas visual AIVIS Sentinel — mencakup token warna, typography, spacing, radius, border, states, dan responsive behavior.
5. Jangan mempertahankan styling bawaan `shadcn/ui` apabila bertentangan dengan [UI-DESIGN-SYSTEM.md](./UI-DESIGN-SYSTEM.md).

### B. Custom Component Is Allowed

Komponen custom diperbolehkan apabila:
- `shadcn/ui` tidak menyediakan komponen yang dibutuhkan; atau
- kebutuhan domain industri AIVIS Sentinel memerlukan struktur, perilaku, atau integrasi visual khusus.

Contoh komponen domain khusus AIVIS Sentinel:
- `Evidence Viewer`
- `Manual Annotation Overlay`
- `Action Queue`
- `Finding Panel`
- `Technical Review Panel`
- `Inspection Task Card`
- `Sync Status` dan `Conflict Resolution`

Setiap komponen custom wajib mengikuti token warna, typography, spacing, radius, surface (`Pure Flat + 1px Hairline`), accessibility, dan responsive rules pada [UI-DESIGN-SYSTEM.md](./UI-DESIGN-SYSTEM.md), serta batasan implementasi pada [UI-IMPLEMENTATION-PLAN.md](./UI-IMPLEMENTATION-PLAN.md).

### C. Component Selection Principle

Pengembang Web dan AI agent wajib mengikuti urutan pengambilan keputusan berikut:
1. **Gunakan kembali** komponen yang sudah tersedia di `aivis-web/resources/js/components/ui/` atau komponen bersama proyek jika sesuai.
2. **Tambahkan atau adaptasi** komponen `shadcn/ui` apabila tersedia dan sesuai kebutuhan, tanpa memasang dependency baru secara sepihak.
3. **Buat komponen custom** yang patuh terhadap [UI-DESIGN-SYSTEM.md](./UI-DESIGN-SYSTEM.md) apabila komponen `shadcn/ui` tidak memadai atau tidak relevan dengan kebutuhan domain.
4. **Dilarang mengimpor library komponen UI besar baru** (misalnya Material UI, Ant Design, Chakra UI, atau sejenisnya) ke dalam `aivis-web/`.
5. **Persetujuan Dependency Terpisah:** Apabila penambahan komponen membutuhkan paket eksternal yang belum terpasang pada `aivis-web/package.json` (contoh terverifikasi: `@radix-ui/react-popover` belum terpasang), paket tersebut wajib mendapat persetujuan dependency terpisah sebelum diinstal.

---

## 5. Iconography Standard — Lucide `[Proposed — Awaiting Independent Review & User Approval]`

1. **Standar Resmi:** Gunakan `lucide-react` untuk seluruh ikon antarmuka Web. Paket `lucide-react` dengan rentang versi `^0.475.0` telah dideklarasikan pada `aivis-web/package.json`, dan `aivis-web/components.json` sudah mengatur `"iconLibrary": "lucide"`.
2. **Dilarang Mencampur Library Ikon:** Jangan menambahkan atau mencampur library ikon lain untuk ikon UI umum (seperti Heroicons, Font Awesome, Material Icons, atau icon pack eksternal lainnya).
3. **Konsistensi Ukuran Berdasarkan Konteks:**
   - `16px` (`size-4`) untuk kontrol ringkas, aksi inline, sel tabel padat, atau indikator badge.
   - `20px` (`size-5`) untuk item navigasi, tombol standar, dan header card/panel.
   - `24px` (`size-6`) untuk penekanan bagian utama atau ilustrasi ikon pada empty state.
4. **Konsistensi Stroke Width:** Konsistensi stroke merupakan standar utama pada seluruh permukaan Web. Gunakan `strokeWidth` default `2` sebagai nilai konsisten; nilai berbeda hanya dapat digunakan apabila memiliki alasan visual yang jelas dan tetap konsisten pada komponen terkait agar kepadatan garis selaras dengan `1px Hairline`.
5. **Semantic Color Tokens:** Gunakan warna ikon dari semantic token yang tepat pada [UI-DESIGN-SYSTEM.md](./UI-DESIGN-SYSTEM.md) — jangan memakai warna dekoratif acak, dan jangan memakai primary accent `Deep Industrial Vermilion` sebagai warna error, warning, corrosion, atau severity.
6. **Larangan Emoji:** Jangan mengganti ikon UI dengan emoji dalam antarmuka aplikasi.
7. **Aksesibilitas — Ikon Dekoratif:** Ikon yang mendampingi label teks yang sudah jelas atau bersifat dekoratif wajib memakai `aria-hidden="true"`.
8. **Aksesibilitas — Tombol Hanya-Ikon:** Setiap tombol atau kontrol interaktif yang hanya menampilkan ikon (`icon-only`) wajib memiliki `aria-label` (atau teks screen-reader yang setara) yang deskriptif dan jelas.
9. **Pemisahan dari Aset Brand:** Ikon Lucide hanya untuk ikon antarmuka; identitas brand resmi AIVIS Sentinel tetap menggunakan aset PNG resmi (`aivis-logo-symbol.png` dan `aivis-logo-horizontal.png`) sesuai ketentuan [UI-DESIGN-SYSTEM.md](./UI-DESIGN-SYSTEM.md) Bagian 11.

---

## 6. Hubungan dengan UI Design System & Status Dokumen `[Proposed — Awaiting Independent Review & User Approval]`

1. Standar pemilihan komponen pada **Bagian 4** dan standar ikonografi pada **Bagian 5** **tidak menggantikan dan tidak mengubah** baseline resmi [UI-DESIGN-SYSTEM.md](./UI-DESIGN-SYSTEM.md) (`v0.3` Approved Baseline Bagian 1–10; `v0.5` Approved Logo System Addendum Bagian 11) maupun [UI-IMPLEMENTATION-PLAN.md](./UI-IMPLEMENTATION-PLAN.md) (`v0.5`).
2. Seluruh komponen (`shadcn/ui` maupun custom) dan ikon pada `aivis-web/` wajib mematuhi baseline [UI-DESIGN-SYSTEM.md](./UI-DESIGN-SYSTEM.md), termasuk:
   - Primary accent `Deep Industrial Vermilion` (terpisah mutlak dari semantic status error, corrosion, warning, dan severity).
   - `Dark Mode Default` dengan dukungan penuh `Light Mode` yang dapat dipilih pengguna.
   - Surface `Pure Flat + 1px Hairline`.
   - Radius & border `Sharp Industrial` (`~4–8px`).
   - Typography `Instrument Sans` + `JetBrains Mono`.
   - Responsive foundation existing pada `aivis-web/resources/css/app.css` (`bp360`, `bp400`, `bp575`, serta breakpoint Tailwind standar).
   - Prinsip accessibility dan interaksi (kontras WCAG AA, `focus-visible` outline `2px` + offset `2px`, navigasi keyboard penuh, target sentuh memadai, serta pemisahan tegas status sesi `Submitted` dari status sinkronisasi `Synced` / `Pending` / `Conflict`).
3. **Prioritas Resolusi Konflik:** Apabila terjadi pertentangan antara styling bawaan `shadcn/ui` dengan ketentuan pada [UI-DESIGN-SYSTEM.md](./UI-DESIGN-SYSTEM.md), ketentuan pada [UI-DESIGN-SYSTEM.md](./UI-DESIGN-SYSTEM.md) selalu menjadi acuan yang menang.
4. **Status Revisi Bagian 4–6:** `Draft / Proposed — Menunggu Independent Review & Persetujuan Pengguna`.

---

## 7. Visual QA & Browser Automation Standard `[Draft / Proposed]`

> **Status Revisi Bagian 7:** `Draft / Proposed — Menunggu Independent Review & Persetujuan Pengguna`. Tidak ada tool browser automation atau server MCP yang diinstal maupun dikonfigurasi pada tahap ini.

1. **SSOT Strategi Visual QA:** Standar arsitektur, alur kerja 10 langkah, cakupan validasi 7 viewport Web & 14 state, format laporan bukti, kendala Windows PowerShell (`&` pada workspace path), serta kebijakan keamanan/privasi berada di [VISUAL-QA-AND-BROWSER-AUTOMATION.md](./VISUAL-QA-AND-BROWSER-AUTOMATION.md) (`v0.1-draft`).
2. **Shared Agent Skill:** Prosedur operasional lintas coding agent (**Google Antigravity**, **Kilo Code**, dan **OpenAI Codex**) dipusatkan pada satu shared skill di [.agents/skills/aivis-visual-qa/SKILL.md](../../.agents/skills/aivis-visual-qa/SKILL.md) (`Pending Runtime Validation`).
3. **Primary Tool — Playwright CLI (`@playwright/cli`):** Playwright CLI headless (named session reuse, accessibility snapshot, element reference, targeted screenshot, console/network diagnostics) ditetapkan sebagai jalur utama inspeksi UI Web setelah tahap setup disetujui terpisah.
4. **Optional Diagnostics — Chrome DevTools MCP:** Bersifat *on-demand* untuk investigasi network/console/rendering trace lanjutan dan menunggu persetujuan terpisah.
5. **Future Visual Regression — Playwright Test (`@playwright/test`):** Pengujian visual regression otomatis (`toHaveScreenshot()`) memerlukan persetujuan dependency terpisah sebelum diinstal pada `aivis-web/package.json`.
6. **Batasan Data & Keamanan:** Seluruh inspeksi browser UI hanya boleh berjalan pada local development URL (`localhost` / `127.0.0.1`) menggunakan synthetic local test data — tanpa Original Evidence klien, tanpa credential/secret, dan selaras dengan [ADR-001](../07-decisions/ADR-001-kilo-gateway-free-router-policy.md) serta [SECURITY-AND-PRIVACY.md](../04-quality/SECURITY-AND-PRIVACY.md).
7. **Larangan Duplikasi Prompt:** Seluruh agent wajib merujuk langsung pada dokumen strategi dan shared skill di atas daripada menduplikasi instruksi Visual QA panjang pada setiap prompt implementasi. Validasi UI Mobile Flutter (`aivis_mobile/`) tetap mengikuti [FLUTTER-ENGINEERING.md](./FLUTTER-ENGINEERING.md), bukan Playwright.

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
│   ├── staff/              # Komponen spesifik Staff Portal (WO, Evidence viewer, Annotation overlay, AI advisory panel)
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
2. **Evidence Viewer & Annotation Overlay (Non-Destruktif):**
   - Original Evidence selalu ditampilkan sebagai lapisan citra dasar read-only dengan indikator verifikasi integritas (`SHA-256 Verified`).
   - Overlay Annotation di-render terpisah dari `evidence_annotations` dengan kontrol toggle per `author_type` (`Inspector`, `Technical Reviewer`, `AI Advisory`).
3. **Pagar Visual UI untuk Visual Intelligence (Phase 4):**
   - Hasil AI Preliminary Analysis wajib menampilkan banner disclaimer non-sertifikasi yang mencolok (*"Advisory Only — Bukan Konfirmasi Finding, Bukan Severity Resmi, Bukan Sertifikasi Kelayakan Aset"*).
   - `confidence_score` ditampilkan dengan label terpisah dan tidak boleh memakai warna/badge yang identik dengan level `formal_severity` Technical Reviewer.
4. **Kejelasan Status Sync & Revisi:**
   - Pada review Session, tampilkan secara terpisah badge **Inspection Session Status** (`Submitted`) dan **Synchronization Status** (`Synced` / `Pending` / `Conflict`), serta penanda versi revisi (`BR-112`) bila pernah dikoreksi.
5. **Verifikasi Frontend Wajib:**
   - `npm run check` (`vp check`) tanpa warning.
   - `npm run types:check` (`tsc --noEmit`) tanpa error TypeScript.
   - `npm run build` lulus bersih tanpa error Vite manifest.

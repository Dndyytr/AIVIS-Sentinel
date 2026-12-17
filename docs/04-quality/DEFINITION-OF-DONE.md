# Definition of Done (DoD) — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Kriteria wajib kelulusan setiap task, Pull Request, dan Vertical Slice lintas Backend/Web (`aivis-web/`), Mobile (`aivis_mobile/`), dan Dokumentasi (`docs/`), dengan pemisahan tegas antara **gate rutin** dan **gate selektif Codex**.

---

## 1. Gate Rutin Wajib (Berlaku untuk Setiap PR / Task)

### A. Kepatuhan Lingkup & Invariant Bisnis
- [ ] Perubahan tetap berada dalam batas direktori kepemilikan owner (`Antigravity` di `aivis-web/` & `docs/`; `Kilo Code` di `aivis_mobile/`).
- [ ] Tidak melanggar batasan out-of-scope (no NDT/UT/RT/Structural Calculation/Pressure Testing/Maintenance Execution/ERP/Real-time IoT).
- [ ] Mematuhi penuh `BR-111`..`BR-114`, `INV-01`..`INV-11`, pagar AI (*advisory-only*), dan immutability Original Evidence.
- [ ] Tidak menggunakan bypass flag, mock approval, atau shortcut terhadap validasi bisnis (termasuk `Commercial Readiness`).
- [ ] Tidak ada API key, token, `.env`, atau secret yang ikut ter-stage, tercetak di log, atau tertulis di dokumentasi.

### B. Verifikasi Otomatis Backend & Web (`aivis-web/`)
- [ ] `composer ci:check` lulus 100% tanpa warning atau error:
  - `npm run check` (`vp check` — `denyWarnings: true`)
  - `npm run types:check` (`tsc --noEmit`)
  - `composer lint:check` (`pint --parallel --test`)
  - `composer types:check` (`phpstan analyse` Level 7)
  - `php artisan test` (PHPUnit 12.5)
- [ ] Jika kontrak API berubah, [API-CONTRACT.md](../02-architecture/API-CONTRACT.md) telah diperbarui & di-review lintas agent terlebih dahulu.

### C. Verifikasi Otomatis Mobile (`aivis_mobile/`)
- [ ] `flutter analyze` lulus dengan nol error/warning.
- [ ] `flutter test` lulus 100% termasuk skenario offline, `BR-111`, partial upload, timeout/idempotency, dan conflict (bila terkait).
- [ ] Tidak ada token autentikasi yang disimpan di `GetStorage` atau SQLite plaintext.

### D. Verifikasi Dokumentasi (`docs/`)
- [ ] Nol ID requirement (`FR`, `SR`, `NFR`, `BR`, `UC`) atau nama status bisnis yang dikarang.
- [ ] Seluruh tautan silang Markdown internal valid.
- [ ] [DOCUMENTATION-CHANGELOG.md](../99-project-control/DOCUMENTATION-CHANGELOG.md) diperbarui bila baseline dokumentasi berubah.

---

## 2. Gate Selektif Checkpoint Kritis Codex (Hemat Kredit — Tidak Wajib untuk Task Rutin)

> [!IMPORTANT]
> **Kebijakan Penggunaan Codex VS Code Extension:**
> Codex **tidak diwajibkan** pada setiap task. Tugas rutin (CRUD standar, perubahan UI kecil, penyesuaian format Markdown) cukup diverifikasi melalui **Gate Rutin (Bagian 1)** + review Antigravity/Kilo Code.

Codex dipanggil **hanya** apabila perubahan menyentuh salah satu dari **5 kategori trigger kritis** berikut:
1. **Security & Authorization:** Perubahan Fortify, penerapan kebijakan 2FA per role (`BD-04`), Sanctum PAT, RBAC Policy, isolasi tenant Client Portal, atau kebijakan account deactivation.
2. **Database Migration & Data Integrity:** Migration skema inti (`TD-01`/`BD-03`), constraint `Commercial Readiness`, struktur `reinspection_requests`, tabel revisi `BR-112`, atau pertahanan berlapis `audit_logs` `BR-114`.
3. **Offline Sync & Evidence Integrity:** Pemisahan Session vs Sync state, Local vs Server State Authority, partial sync, idempotency replay, `/finalize`, `409 Conflict`, atau integritas SHA-256 & immutability Original Evidence.
4. **AI Governance Firewall:** Perubahan pada rancangan adapter AI (contoh: `VisualScreeningService` `[Proposed]`) / integrasi `laravel/ai` yang menyentuh batas advisory vs Finding/severity atau batas privasi data.
5. **Critical Debugging:** Root-cause analysis bug race condition atau kerusakan integritas lintas stack yang tidak terselesaikan lewat alur standar.

Bila trigger terpenuhi, PR dinyatakan **Done** hanya setelah seluruh temuan kritis Codex diselesaikan dan diverifikasi ulang oleh automated tests.

# Backend Engineering Guide — AIVIS Sentinel (`aivis-web/`)

> **Single Source of Truth (SSOT):** Standar engineering backend Laravel 13 untuk `aivis-web/`, selaras penuh dengan Laravel Boost Guidelines di `aivis-web/AGENTS.md` (tanpa menduplikasi isi Boost).

---

## 1. Hubungan dengan Laravel Boost (`aivis-web/AGENTS.md`) `[Verified]`

- Direktori `aivis-web/` telah memiliki `aivis-web/AGENTS.md` (11 bagian panduan Laravel Boost) dan 7 Boost skills di `aivis-web/.agents/skills/` (`infer-conventions`, `fortify-development`, `laravel-best-practices`, `testing-best-practices`, `wayfinder-development`, `inertia-react-development`, `tailwindcss-development`).
- **Aturan Wajib:** Ketika mengerjakan `aivis-web/`, Antigravity membaca `aivis-web/AGENTS.md` dan mengaktifkan skill Boost relevan. Dokumen ini melengkapi aturan domain AIVIS Sentinel tanpa mengulang atau bertentangan dengan Boost Guidelines.
- **Jangan** memodifikasi atau menginstal ulang file hasil Boost tanpa alasan terverifikasi dan persetujuan pengguna.

---

## 2. Standar Kode PHP 8.4 & Laravel 13 `[Verified]` / `[Proposed]`

1. **Strict Typing & Static Analysis (PHPStan Level 7):**
   - Seluruh file PHP di `app/`, `bootstrap/app.php`, `config/`, `database/`, dan `routes/` wajib lolos `composer types:check` (`phpstan analyse` pada **Level 7** sesuai `aivis-web/phpstan.neon` `[Verified]`).
   - Wajib menggunakan explicit parameter type hints, explicit return types, constructor property promotion, array shape PHPDoc bila diperlukan, curly braces pada setiap control structure, serta TitleCase untuk key Enum.
2. **Code Formatting (Laravel Pint):**
   - Jalankan `vendor/bin/pint --dirty --format agent` (atau `composer lint`) setelah memodifikasi file PHP; `composer lint:check` wajib bersih.
3. **Pembuatan File & Struktur:**
   - Gunakan `php artisan make:* --no-interaction` dengan opsi tepat (termasuk factory & seeder untuk model baru).
   - Pertahankan struktur folder standar Laravel (lihat [SYSTEM-ARCHITECTURE.md](../02-architecture/SYSTEM-ARCHITECTURE.md#3-organisasi-modular-monolith-di-aivis-web-recommended)).

---

## 3. Pola Arsitektur Domain Wajib `[Proposed Implementation Design]`

> *Catatan Keberadaan Kode:* Seluruh nama class Action, Policy, Resource, dan Service di bawah (`CreateProjectAction`, `FinalizeSessionSyncAction`, `CreateResultRevisionAction`, `ConfirmFindingAction`, `AuditService`, dll.) merupakan **contoh rancangan konseptual (`[Proposed]`)** — **belum ada** di repository saat ini.

| Lapisan | Aturan Implementasi |
| :--- | :--- |
| **Controllers (`Web/Staff`, `Web/Client`, `Api/V1`)** | Tipis (*thin controllers*): hanya delegasi otorisasi (`Policy`), validasi (`FormRequest`), pemanggilan `Action`/`Service`, dan pengembalian `Inertia::render(...)` atau `V1 API Resource`. |
| **Form Requests** | Seluruh validasi input Web & API ditempatkan pada class `FormRequest` khusus (termasuk validasi `BR-111` pada payload sync dan validasi header usulan `Idempotency-Key` / `X-Content-SHA256` — `TD-11` `[Pending Decision]`). |
| **Actions & Services** | Aturan bisnis kritikal (contoh rancangan: `CreateProjectAction` menegakkan `Quotation = Accepted AND Commercial Readiness = Verified`, `FinalizeSessionSyncAction`, `CreateResultRevisionAction`, `ConfirmFindingAction`) dienkapsulasi di `app/Actions/<Domain>/` dalam transaksi `DB::transaction(...)`. |
| **Policies (`app/Policies/`)** | Wajib untuk setiap resource domain; menegakkan RBAC, otoritas eksklusif Technical Reviewer, kepemilikan Work Order oleh Field Inspector, dan isolasi tenant `client_id` pada Client Portal. |
| **API Resources (`app/Http/Resources/V1/`)** | Seluruh endpoint `/api/v1/*` mengembalikan Eloquent API Resources terstruktur sesuai [API-CONTRACT.md](../02-architecture/API-CONTRACT.md) — tidak pernah mengembalikan raw Eloquent model. |
| **Audit Trail (`AuditService`)** | Setiap perubahan status bisnis kritikal, pembuatan Project, finalisasi sync `/finalize`, revisi `BR-112`, konfirmasi Finding, penerbitan/revisi Report, verifikasi Payment, dan persetujuan `Reinspection Request` wajib menulis event ke `audit_logs` secara append-only (`BR-114`). |
| **Queues & Jobs** | Eksekusi AI Preliminary Screening (`laravel/ai`), pembuatan PDF Report, dan pengiriman Notification informasional (`BR-113`) wajib dijalankan asinkron melalui Laravel Queue (`ShouldQueue`) dengan retry policy & error handling terukur. |

---

## 4. Perintah Verifikasi Backend Wajib

Sebelum menyelesaikan perubahan backend di `aivis-web/`:
```powershell
composer ci:check
# Menjalankan berurutan:
# 1. npm run check (Vite Plus lint & format)
# 2. npm run types:check (tsc --noEmit)
# 3. pint --parallel --test
# 4. phpstan analyse (Level 7)
# 5. php artisan test (PHPUnit 12.5)
```

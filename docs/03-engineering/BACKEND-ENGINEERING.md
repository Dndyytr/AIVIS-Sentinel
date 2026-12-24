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
| **Form Requests** | Seluruh validasi input Web & API ditempatkan pada class `FormRequest` khusus (termasuk validasi `BR-111` pada payload sync dan validasi header wajib `Idempotency-Key` sesuai `TD-11` / [ADR-006](../07-decisions/ADR-006-offline-sync-finalization-and-conflict-recovery.md) `Approved`; **`sha256_checksum` Original Evidence dikirim di manifest `POST /api/v1/sync/sessions`, sedangkan transfer biner coursework memakai direct multipart ke private local staging per domain ([ADR-010](../07-decisions/ADR-010-local-evidence-storage-domain-separation-and-device-audit-recovery.md); route & schema masih `OPEN` pada `ES-OPEN-05`; alur `/upload` tanpa body signed `PUT` pada [ADR-007](../07-decisions/ADR-007-evidence-storage-signed-upload-and-annotation-policy.md) telah *superseded* untuk coursework scope)**). |
| **Actions & Services** | Aturan bisnis kritikal (contoh rancangan: `CreateProjectAction` menegakkan `Quotation = Accepted AND Commercial Readiness = Verified`, `FinalizeSessionSyncAction`, `CreateResultRevisionAction`, `ConfirmFindingAction`) dienkapsulasi di `app/Actions/<Domain>/` dalam satu **`DB::transaction(...)` InnoDB** bersama pencatatan `audit_logs` (`REPEATABLE READ`, `lockForUpdate()`, bounded retry maks. **`3`** percobaan untuk deadlock/lock timeout yang memenuhi syarat — `GAP-06`, tanpa mengulang side effect di luar transaksi; jangan ubah isolation level global). |
| **Policies (`app/Policies/`)** | Wajib untuk setiap resource domain; menegakkan RBAC, otoritas eksklusif Technical Reviewer, kepemilikan Work Order oleh Field Inspector, dan isolasi tenant `client_id` pada Client Portal. |
| **API Resources (`app/Http/Resources/V1/`)** | Seluruh endpoint `/api/v1/*` mengembalikan Eloquent API Resources terstruktur sesuai [API-CONTRACT.md](../02-architecture/API-CONTRACT.md) — tidak pernah mengembalikan raw Eloquent model. |
| **Audit Trail (`AuditService`)** | Setiap perubahan status bisnis kritikal, pembuatan Project, finalisasi sync `/finalize`, rekonsiliasi konflik (`GAP-01`: `CONFLICT_TECHNICAL_REVIEW_RECORDED` / `CONFLICT_RECONCILED`), event `OQ-11` (`ACCOUNT_DEACTIVATED`/`ACCOUNT_REACTIVATED` + `target_user_id`), revisi `BR-112`, konfirmasi Finding, penerbitan/revisi Report, verifikasi Payment, dan persetujuan `Reinspection Request` wajib menulis event ke unified `audit_logs` secara atomik & append-only (`BR-114`). `AuditService` hanya menyediakan operasi pencatatan dan pembacaan (`request_id` wajib utk event HTTP/API; `correlation_id` wajib utk rangkaian event berkorelasi; validasi `context_json` berdasarkan **`action` dan `schema_version`** wajib sebelum `INSERT` — kontrak JSON Schema per keluarga event masih `OPEN`, `CHECK (JSON_SCHEMA_VALID(...))` masih `PROPOSED` menunggu uji MySQL `8.4.3`; reader wajib kompatibel dengan payload historis; `update`/`delete`/`forceDelete` ditolak). |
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

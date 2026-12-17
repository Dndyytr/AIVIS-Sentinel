# Architecture Decision Record (ADR) Index — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Indeks seluruh keputusan arsitektur dan tata kelola formal (`ADR-*`) yang dipetakan dari Technical Decision Register (Grup A, B, C) pada Master Plan Revision 1.2 Final Candidate v2.
> **Aturan Keras:** Tidak ada keputusan berstatus `[Pending Decision]` yang diubah menjadi `Approved` tanpa persetujuan eksplisit pengguna.

---

## 1. Status Phase Gates (Grup B — Urutan Linear Tanpa Circular Dependency)

| Gate ID | Tahap | Topik | Status Saat Ini | Keterangan |
| :--- | :--- | :--- | :--- | :--- |
| **`BD-06`** | Sebelum Phase 2 | Persetujuan Master Plan Revision 1.2 Final Candidate v2 | **`[Approved by User]`** | Baseline perencanaan dibekukan; Phase 2 diotorisasi bertahap. |
| **`BD-01`** | Preflight Awal Phase 2 | Audit keamanan read-only Git existing & izin Repository Hygiene | **`[Approved with Conditions]`** | Preflight selesai; root `.gitignore` & untracking Gradle report di-commit lokal pada `6b77e58` (tanpa push). |
| **`BD-02`** | Selama Phase 2 — Wave 1 | Pemasokan sumber tertulis requirement (`approximately 42 historical baseline Use Cases; exact inventory pending source input`, `91+ FR`, `SR/NFR`, `BR-001..110`, `Verbatim Status`) | **`[Pending Source Input]` / `[Pending Decision]`** | Penanganan arsip 30 gambar UML lama (`Generated Draft / Incomplete — Non-authoritative`) telah diputuskan pengguna: tetap di lokasi asal, tidak disalin/diedit/dihapus, dan bukan sumber resmi; pemodelan ulang merupakan pekerjaan terpisah. |
| **`BD-05`** | Selama Phase 2 — Wave 4 | Checkpoint operasional Agent Engineering Setup (MCP Antigravity, audit Kilo Code precedence 5 level & jalur `A–J`, OpenRouter BYOK USD 0, fail-closed, opsi `.codex/config.toml` root) | **`[Pending Decision]`** | Verifikasi runtime/operasional belum dilakukan (`[Pending]`); di luar ruang lingkup Wave 0–3. |
| **`BD-03`** | Sebelum Phase 3 / Vertical Slice 1 | Persetujuan Grup A (`TD-01`..`TD-12`), evaluasi `DELETE /settings/profile` + FK, skema `Commercial Readiness`, & state transien `Syncing` server | **`[Pending Decision]`** | Gate mutlak sebelum instalasi dependency baru, perubahan DB lokal, dan migration final Phase 3. |
| **`BD-04`** | Sebelum Phase 3 / Vertical Slice 1 | Kebijakan kewajiban 2FA per role (role wajib, role opsional, enforcement & middleware) | **`[Pending Decision]`** | Terpisah dari konfigurasi Fortify `TD-03` (`[Approved]/[Verified]`). |

---

## 2. Daftar Keputusan Teknis Baseline (Grup A — `TD-01` s.d. `TD-12`)

| ADR / Decision ID | Topik Keputusan | Default Rekomendasi / Baseline | Klasifikasi | Gate Penutup | Dokumen SSOT Terkait |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **TD-01** | Database Utama Produksi | PostgreSQL 16+ (lokal saat ini SQLite; tidak diubah sebelum disetujui) | `[Recommended]` / `[Pending Decision]` | `BD-03` | [DATABASE-DESIGN.md](../02-architecture/DATABASE-DESIGN.md) |
| **TD-02** | Autentikasi Mobile API | Laravel Sanctum Personal Access Token (terikat perangkat) | `[Recommended]` / `[Pending Decision]` | `BD-03` | [AUTHENTICATION-AUTHORIZATION.md](../02-architecture/AUTHENTICATION-AUTHORIZATION.md) |
| **TD-03** | Autentikasi Web (Konfigurasi Fortify Terverifikasi) | Laravel Fortify `v1.45.0`: Email Verification aktif, fitur 2FA tersedia/aktif, Password Confirmation aktif, Reset Password aktif; Public Registration & Passkeys nonaktif | **`[Approved]` / `[Verified]`** *(khusus konfigurasi Fortify terverifikasi saja)* | Selesai *(2FA per role terpisah di `BD-04`)* | [AUTHENTICATION-AUTHORIZATION.md](../02-architecture/AUTHENTICATION-AUTHORIZATION.md) |
| **TD-04** | Arsitektur Role & Permission | Backed `Role` Enum + Laravel Policies + tenant scoping `client_id` | `[Recommended]` / `[Pending Decision]` | `BD-03` | [ACTORS-AND-PERMISSIONS.md](../01-product/ACTORS-AND-PERMISSIONS.md) |
| **TD-05** | Provisioning Akun Staff & Client | Controlled Account Invitation (tautan undangan bertanda tangan & berbatas waktu) | `[Recommended]` / `[Pending Decision]` | `BD-03` | [AUTHENTICATION-AUTHORIZATION.md](../02-architecture/AUTHENTICATION-AUTHORIZATION.md) |
| **TD-06** | Strategi API Versioning | URI Prefix `/api/v1/*` + `App\Http\Resources\V1\*` | `[Recommended]` / `[Pending Decision]` | `BD-03` | [API-CONTRACT.md](../02-architecture/API-CONTRACT.md) |
| **TD-07** | Database Offline Mobile | Drift (SQLite) sebagai Local State Authority untuk data domain & outbox | `[Recommended]` / `[Pending Decision]` | `BD-03` | [MOBILE-OFFLINE-SYNC.md](../02-architecture/MOBILE-OFFLINE-SYNC.md) |
| **TD-08** | Penyimpanan Kredensial Mobile | `flutter_secure_storage` (Android Keystore / iOS Keychain) | `[Recommended]` / `[Pending Decision]` | `BD-03` | [FLUTTER-ENGINEERING.md](../03-engineering/FLUTTER-ENGINEERING.md) |
| **TD-09** | Penggunaan `GetStorage` | Khusus preferensi ringan non-sensitif (tema, filter UI, cursor) — belum terpasang di `pubspec.yaml` | `[Recommended]` / `[Pending Decision]` | `BD-03` | [FLUTTER-ENGINEERING.md](../03-engineering/FLUTTER-ENGINEERING.md) |
| **TD-10** | Penyimpanan File Evidence | Private Evidence Storage (private `local` dev / private S3-compatible prod + signed URL) | `[Recommended]` / `[Pending Decision]` | `BD-03` | [EVIDENCE-STORAGE.md](../02-architecture/EVIDENCE-STORAGE.md) |
| **TD-11** | Outbox, Pemisahan Otoritas Evidence & Finalisasi | Idempotent Outbox + pemisahan Local State Authority (Mobile) vs Server State Authority (Backend: `evidence` immutable + `evidence_upload_states` + `evidence_upload_attempts`) + endpoint `/finalize` | `[Recommended]` / `[Pending Decision]` | `BD-03` | [MOBILE-OFFLINE-SYNC.md](../02-architecture/MOBILE-OFFLINE-SYNC.md) |
| **TD-12** | Pemisahan State Offline | `Inspection Session Status` terpisah dari `Synchronization Status` + partial sync | `[Confirmed]` / `[Recommended]` | `BD-03` | [STATE-TRANSITIONS.md](../01-product/STATE-TRANSITIONS.md) |

---

## 3. Daftar Keputusan Ditunda (Grup C — `DD-01` s.d. `DD-07`)

| Decision ID | Topik | Klasifikasi | Target Fase | Dokumen SSOT Terkait |
| :--- | :--- | :--- | :--- | :--- |
| **DD-01** | AI Provider (`laravel/ai` v1.6.0) | `[Pending Decision]` | Sebelum Phase 4 | [VISUAL-INTELLIGENCE.md](../02-architecture/VISUAL-INTELLIGENCE.md) |
| **DD-02** | Model AI Spesifik (multimodal vision / CV) | `[Pending Decision]` | Sebelum Phase 4 | [VISUAL-INTELLIGENCE.md](../02-architecture/VISUAL-INTELLIGENCE.md) |
| **DD-03** | Confidence Threshold & Disclaimer UI | `[Pending Decision]` | Phase 4 | [VISUAL-INTELLIGENCE.md](../02-architecture/VISUAL-INTELLIGENCE.md) |
| **DD-04** | PDF Engine untuk Inspection Report | `[Pending Decision]` | Sebelum Phase 5 | [SYSTEM-ARCHITECTURE.md](../02-architecture/SYSTEM-ARCHITECTURE.md) |
| **DD-05** | Pilihan Channel Teknis Notification (in-app, email, push FCM/APNs, atau kombinasi — terpisah dari kewajiban informasional `BR-113`) | `[Pending Decision]` | Phase 7 | [SYSTEM-ARCHITECTURE.md](../02-architecture/SYSTEM-ARCHITECTURE.md) |
| **DD-06** | Audit Trail Retention & Archival Policy | `[Pending Decision]` | Phase 7 | [SECURITY-AND-PRIVACY.md](../04-quality/SECURITY-AND-PRIVACY.md) |
| **DD-07** | Deployment Architecture, CI Root & Mobile Package ID | `[Pending Decision]` | Phase 3 (CI) / Phase 7 (Prod) | [IMPLEMENTATION-ROADMAP.md](../06-delivery/IMPLEMENTATION-ROADMAP.md) |

---

## 4. Prosedur Pembuatan File `ADR-NNN-*.md`

Ketika satu keputusan (`TD-*`, `BD-*`, atau `DD-*`) disetujui secara eksplisit oleh pengguna:
1. Buat file `docs/07-decisions/ADR-NNN-<slug>.md` dengan struktur standar: *Status*, *Konteks*, *Keputusan*, *Alternatif yang Dievaluasi*, *Konsekuensi*, dan *Referensi*.
2. Perbarui status pada tabel di dokumen ini dan catat perubahan di [DOCUMENTATION-CHANGELOG.md](../99-project-control/DOCUMENTATION-CHANGELOG.md).

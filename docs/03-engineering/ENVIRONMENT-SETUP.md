# Environment Setup — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Panduan onboarding lingkungan pengembangan lokal untuk `aivis-web/` dan `aivis_mobile/`, termasuk keamanan `.env` dan lokasi konfigurasi global agent di Windows.
> **Sumber:** Audit runtime & manifest aktual (`16/12/2026`).

---

## 1. Prasyarat Runtime Terverifikasi `[Verified]`

| Komponen | Versi Terverifikasi di Lingkungan Pengembangan | Catatan |
| :--- | :--- | :--- |
| **PHP** | `8.4.26` (CLI, Windows x64; `composer.json` mensyaratkan `^8.3`) | `aivis-web/.github/workflows/tests.yml` saat ini memakai PHP `8.3`; penyelarasan versi CI dijadwalkan pada `DD-07`. |
| **Composer** | v2 | Digunakan untuk dependensi PHP & script `composer ci:check`. |
| **Node.js & npm** | Node 22+ (`@types/node ^22.13.5`, `vite-plus 1.8.0`) | `aivis-web/package.json` menggunakan Vite Plus (`vp`). |
| **Flutter & Dart** | Flutter `3.50.2` (stable), Dart SDK constraint `^3.13.4` | Android compile memakai Java 17 (`aivis_mobile/android/app/build.gradle.kts`). |
| **Database** | Lokal starter: SQLite (`aivis-web/database/database.sqlite` + `phpunit.xml` `:memory:`) — **hanya solusi transisi lokal**, bukan target final | Canonical target AIVIS Web Backend: **MySQL 8.4 LTS (InnoDB)** (`TD-01` / [ADR-009](../07-decisions/ADR-009-canonical-backend-database-mysql-8-4-lts.md) **`Approved`**, menggantikan `ADR-002`; `Implementation Not Authorized`, `Not Yet Verified`); AIVIS Field tetap **Drift/SQLite** (`TD-07`). **Blocker lingkungan & CI terverifikasi (`2026-12-21`):** `PATH` `mysql` mengarah ke XAMPP **MariaDB `10.4.32`** (tidak kompatibel penuh dengan MySQL `8.4`); folder `C:\laragon\bin\mysql\mysql-8.4.3-winx64` tersedia tetapi status server **`NOT VERIFIED`**; PHP `8.4.26` sudah mengaktifkan `pdo_mysql`/`mysqli`; `aivis-web/.github/workflows/tests.yml` memakai PHP `8.3` tanpa service container MySQL `8.4` dan berada di luar root `.github/` (`DD-07`/`OQ-15`). Jangan mengubah `PATH`, `.env`, `phpunit.xml`, CI, atau DB lokal sebelum otorisasi terpisah. |

---

## 2. Setup Lokal `aivis-web/` (Laravel 13 + React 19 + Inertia v3)

Jalankan perintah dari direktori `aivis-web/`:

```powershell
# 1. Pasang dependensi PHP & JS (bila belum terpasang)
composer install
npm install

# 2. Pastikan .env lokal tersedia dari .env.example (JANGAN commit .env)
if (-not (Test-Path .env)) { Copy-Item .env.example .env }

# 3. Generate application key & bangun aset frontend
php artisan key:generate
npm run build

# 4. Menjalankan server pengembangan
composer run dev

# 5. Menjalankan seluruh pemeriksaan kualitas lokal
composer ci:check
```

### Checklist Keamanan `.env` & Secret `[Confirmed]`
- File `aivis-web/.env` dan root `.env*` (kecuali `.env.example`) dilindungi oleh root [.gitignore](../../.gitignore) dan `aivis-web/.gitignore`.
- **Dilarang keras** menyimpan API Key OpenRouter, kredensial AI provider, atau secret produksi pada file yang ter-track di Git, dokumentasi, maupun prompt.
- **Jangan** mempublikasikan `config/ai.php` atau menjalankan migration `laravel/ai` sebelum keputusan provider `DD-01` / `DD-02` (Phase 4).

---

## 3. Setup Lokal `aivis_mobile/` (Flutter 3.50 / Dart 3.13)

Jalankan perintah dari direktori `aivis_mobile/`:

```powershell
# 1. Periksa kesehatan toolchain Flutter
flutter doctor

# 2. Unduh dependensi pubspec.yaml
flutter pub get

# 3. Analisis statis & unit/widget test
flutter analyze
flutter test
```

- *Catatan:* Dependensi `get`, `get_storage`, `drift`/`sqflite`, dan `flutter_secure_storage` belum terpasang di `pubspec.yaml` (`[Verified]`) dan baru ditambahkan pada Phase 3 setelah keputusan `BD-03` disetujui.
- Android `applicationId` saat ini masih placeholder `com.example.aivis_mobile` dan akan ditetapkan sebelum build rilis produksi (`DD-07`).

---

## 4. Lokasi Konfigurasi Agent di Windows (Referensi Non-Secret)

| Tool | Lokasi Konfigurasi Global (Di Luar Repository) | Catatan Keamanan |
| :--- | :--- | :--- |
| **Antigravity** | `~/.gemini/config/mcp_config.json` (global) atau `<workspace>/.agents/mcp_config.json` (workspace — status `[Proposed]` hingga uji Wave 4 `BD-05`) | Jangan mengubah instalasi Laravel Boost di `aivis-web/`. |
| **Kilo Code VS Code Extension** | Windows XDG path: `C:\Users\<Username>\.config\kilo\kilo.jsonc` (`~/.config/kilo/kilo.jsonc`) | Simpan konfigurasi OpenRouter BYOK hanya di luar repository; jangan menyimpan API Key pada `kilo.jsonc` proyek; verifikasi aktual dilakukan pada Wave 4 (`BD-05`). |
| **Codex VS Code Extension** | `~/.codex/config.toml` & VS Code `settings.json` (`chatgpt.*`) | Gunakan secara selektif hanya pada 5 trigger kritis; jangan mengubah `aivis-web/.codex/config.toml`. |

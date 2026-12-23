# Flutter Mobile Engineering Guide — AIVIS Field (`aivis_mobile/`)

> **Single Source of Truth (SSOT):** Standar arsitektur dan engineering untuk aplikasi mobile offline-first **AIVIS Field** (`aivis_mobile/`), milik utama **Kilo Code** (VS Code Extension + OpenRouter BYOK USD 0).
> **Status Dependensi (`[Verified]` dari `aivis_mobile/pubspec.yaml`):** `aivis_mobile/pubspec.yaml` saat ini masih berupa template Flutter default (`Flutter 3.50.2`, Dart `^3.13.4`; hanya `cupertino_icons` dan `flutter_lints`). **`GetX` (`get`), `GetStorage` (`get_storage`), `Drift` (`drift`), dan `flutter_secure_storage` BELUM terpasang di `pubspec.yaml`**; pemasangan dependensi dilaksanakan pada **Phase 3** hanya setelah keputusan `TD-07`..`TD-09` & `BD-03` disetujui pengguna.

---

## 1. Pembagian Penyimpanan Lokal (*Local State Authority*) (`TD-07`..`TD-09` — `[Recommended]` / `[Pending Decision]`)

| Jenis Data | Paket / Media Rekomendasi | Klasifikasi & Status `pubspec.yaml` | Aturan Keras |
| :--- | :--- | :--- | :--- |
| **Token Autentikasi (Sanctum PAT) & Kunci Perangkat** | `flutter_secure_storage` (Android Keystore / iOS Keychain) | `[Recommended]` / `[Pending Decision]` (`TD-08`; belum terpasang) | **Dilarang** menyimpan bearer token di `GetStorage`, SQLite plaintext, atau mencetaknya ke log. |
| **Data Domain Terstruktur & Sync Outbox** | **Drift (SQLite)** *(Local State Authority)* | `[Recommended]` / `[Pending Decision]` (`TD-07`; belum terpasang) | Transaksi ACID untuk `local_work_orders`, `local_inspection_plans`, `local_inspection_points`, `local_inspection_sessions` (`business_status` + `local_sync_status` terpisah), `local_inspection_point_results`, `local_evidence_records`, `local_evidence_upload_states`, `local_evidence_upload_attempts`, `local_sync_outbox_jobs`. |
| **File Biner Original Evidence** | App-Private Filesystem (`path_provider`) | `[Recommended]` / `[Pending Decision]` (`TD-10` / `TD-11`; belum terpasang) | Disimpan immutable sejak ditangkap di perangkat dengan nama `{evidence_client_uuid}.{ext}` + hash SHA-256 dicatat di local DB; **jangan** encode base64 ke JSON/DB. |
| **Preferensi Ringan Non-Sensitif** | **`GetStorage`** | **`[Recommended]` / `[Pending Decision]` (`TD-09`; belum terpasang)** | Direkomendasikan **khusus** untuk preferensi ringan non-sensitif (tema UI, filter tampilan, timestamp cursor sync terakhir) — **bukan** untuk data inspeksi, token, maupun antrean outbox. |

---

## 2. Struktur Folder Feature-First (GetX + Clean Layering) `[Proposed]`

```text
aivis_mobile/lib/
├── app/
│   ├── bindings/           # Global DI bindings (SecureStorage, Drift DB, Dio/HTTP, SyncEngine)
│   ├── routes/             # GetX named routes & auth middleware
│   └── theme/              # Tema UI & komponen dasar
├── core/
│   ├── config/             # Base URL per flavor/env (tanpa hardcoded secret)
│   ├── database/           # Drift schema, DAO, migrations (Local State Authority)
│   ├── network/            # HTTP client + Bearer token interceptor + Idempotency-Key + error mapper
│   ├── security/           # Wrapper flutter_secure_storage & SHA-256 hasher
│   └── sync/               # OutboxWorker, backoff/jitter, timeout reconciler, /finalize client
├── features/
│   ├── auth/               # Login/logout terikat device_id + sesi lokal
│   ├── work_orders/        # Daftar & detail WO offline-cached
│   ├── inspection/         # Inspection Session form (validasi BR-111 offline, In Progress -> Submitted)
│   ├── evidence/           # Kamera, impor drone opsional, immutable local vault, SHA-256
│   └── sync_status/        # Monitor partial sync per entity/file, retry manual, tampilan Conflict
└── main.dart
```

---

## 3. Aturan Implementasi Kritis di AIVIS Field `[Confirmed]` / `[Proposed]`

1. **Validasi `BR-111` Offline:** Tombol Submit Session wajib memverifikasi secara lokal bahwa setiap `required` Inspection Point memiliki `result_value` ATAU (`exception_status` + `exception_reason` non-kosong).
2. **Pemisahan Status Bisnis & Sinkronisasi pada UI:**
   - Tampilkan secara terpisah status bisnis (`In Progress` / `Submitted`) dan status sinkronisasi (`Local Only` / `Pending` / `Syncing` / `Synced` / `Failed` / `Conflict`).
   - `Submitted` lokal **tidak pernah** diberi label `Synced` sebelum Backend mengembalikan respons sukses pada `POST /api/v1/sync/sessions/{clientUuid}/finalize`.
3. **Penanganan Timeout & Kegagalan Jaringan:**
   - Kegagalan sync/timeout **tidak pernah** mengubah `business_status` kembali menjadi `In Progress`.
   - Saat menerima `timeout` atau `503` pada upload Evidence, Mobile tidak menyimpulkan status Server; saat online kembali, panggil `GET /api/v1/sync/sessions/{clientUuid}/status` atau retry dengan `Idempotency-Key` yang sama.
4. **Kepatuhan Kontrak API & Kebijakan `ADR-006`/`ADR-007`/`ADR-008` (`Implementation Not Authorized`):** Seluruh DTO JSON, signed `PUT` upload (`15` menit, tanpa body, JPEG/PNG `<= 25 MB`), retry backoff (`2s` → `5m`, maks. `10` attempt/siklus, `429 Retry-After`, `409` stop), `SESSION_FINALIZATION_NOT_READY` retry key sama, PAT `90` hari / maks. `3` perangkat, Local Conflict Quarantine (`Resolved / Server Acknowledged` lokal saja), serta `result_outcome` Verbatim Title Case wajib sinkron 100% dengan [API-CONTRACT.md](../02-architecture/API-CONTRACT.md). Mobile annotation **deferred pasca-VS1** (`ADR-007`). Kilo Code tidak mengubah `aivis-web/` secara sepihak.

---

## 4. Perintah Verifikasi Mobile Wajib

Sebelum menyelesaikan perubahan di `aivis_mobile/`:
```powershell
flutter analyze
flutter test
```
Seluruh test wajib mencakup validasi `BR-111`, ketahanan data offline pasca restart, partial evidence upload & retry selektif, penanganan timeout tanpa asumsi Server state, dan skenario `409 Conflict`.

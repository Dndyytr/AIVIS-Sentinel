# Security & Privacy Policy — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Kebijakan keamanan aplikasi, privasi data terhadap model AI gratis (termasuk jalur dengan `mayTrainOnYourPrompts = true`), pertahanan berlapis Audit Trail (`BR-114`), keamanan kredensial & kontrol biaya Kilo Code ([ADR-001](../07-decisions/ADR-001-kilo-gateway-free-router-policy.md)), serta kontrol keamanan repository Git.

---

## 1. Keamanan Autentikasi, Akun & Isolasi Data

1. **Web Authentication (`TD-03` `[Approved]/[Verified]` vs. `BD-04` `[Pending Decision]`):**
   - Public Registration dan Passkeys tetap nonaktif; Email Verification, fitur 2FA, Password Confirmation, dan Password Reset aktif.
   - Kewajiban 2FA per role (role wajib vs opsional + middleware enforcement) diterapkan setelah keputusan `BD-04`.
2. **Account Deletion / Deactivation Policy (`OQ-11` / [ADR-004](../07-decisions/ADR-004-account-deactivation-and-restrictive-fk.md) — Arah Kebijakan `Approved`; Detail Terbuka; `Implementation Not Authorized`):**
   - Hard-delete melalui route starter `DELETE /settings/profile` **ditolak** sebagai mekanisme penghapusan akun yang berlaku untuk AIVIS Sentinel; arah kebijakan menggunakan **account deactivation** (mis. penanda `deactivated_at`) disertai pencabutan seluruh sesi Web dan token relevan (bukan hanya perangkat aktif).
   - Relasi historis yang memerlukan identitas pengguna diarahkan menggunakan **`ON DELETE RESTRICT`** atau **`NO ACTION`**, bukan cascade deletion.
   - **Belum diimplementasikan:** route `DELETE /settings/profile` **belum dinonaktifkan**, mekanisme deactivation dan pencabutan sesi/token **belum berjalan**, serta FK runtime **belum diubah**. Otoritas deactivation/reactivation, kebijakan reactivation, kebutuhan workflow permintaan deactivation, detail teknis pencabutan seluruh sesi/token, serta retensi/privasi/anonymization (`DD-06`) tetap terbuka.
3. **Tenant Isolation Client Portal:** Seluruh akses Client wajib disaring berdasarkan `client_id` milik user pada level query **dan** Policy.
4. **Keamanan Mobile, Token, Undangan & Evidence (`ADR-007`, `ADR-008` — `Approved`; `Implementation Not Authorized`):**
   - Token Sanctum PAT (`TD-02` / `ADR-008`): TTL absolut **`90` hari** (no auto-extend), maks. **`3`** perangkat aktif/akun, logout mencabut perangkat aktif, deactivation mencabut seluruh token relevan; disimpan terenkripsi pada `flutter_secure_storage` (`TD-08`, belum terpasang di `pubspec.yaml`), **tidak** dicatat ke logs, dan bukan `GetStorage` plaintext (`TD-09` khusus preferensi ringan non-sensitif).
   - Controlled Account Invitation (`TD-05` / `ADR-008`): signed URL terikat email, TTL **`72` jam**, **single-use**, tanpa public signup.
   - Original Evidence (`TD-10` / `ADR-007`): immutable sejak ditangkap di perangkat dan saat diverifikasi di server; penyimpanan privat (`storage/app/private` lokal / S3 privat prod), maks. **`25 MB/file`**, JPEG & PNG saja untuk VS1 (validasi ekstensi, MIME aktual, magic bytes, ukuran, SHA-256); signed URL **`GET 5` menit / `PUT 15` menit** (**tidak** dicatat utuh ke logs atau dikirim ke AI provider); staging yatim dibersihkan `24` jam pasca expired, binary gagal verifikasi di private quarantine maks. `7` hari (kanonis terlindungi).

---

## 2. Pertahanan Berlapis Audit Trail (`BR-114`) `[Confirmed]` / `[Proposed]`

Database RDBMS (termasuk **MySQL `8.4` LTS** / `ADR-009`) tidak otomatis membuat tabel bersifat append-only, dan guard Eloquent Model saja tidak memadai. AIVIS Sentinel menerapkan **empat lapis perlindungan (`BR-114`)**:
1. **API & Web Layer:** Tidak ada route/controller `PUT`/`PATCH`/`DELETE` untuk `audit_logs`; hanya endpoint baca `GET /api/v1/audit-logs` terotorisasi (`GAP-07`: `system_administrator` global; `project_coordinator` & `technical_reviewer` audit konflik job berwenang; `client_representative` & role lain ditolak).
2. **Application Layer:** Model `AuditLog` dan `AuditService` hanya menyediakan pencatatan dan pembacaan; `update()`, `delete()`, dan `forceDelete()` ditolak.
3. **Database Privilege Layer:** Akun runtime **`aivis_runtime`** hanya diberi hak **`SELECT`** dan **`INSERT`** pada `audit_logs` — **tanpa `UPDATE`, `DELETE`, `DROP`, `TRUNCATE`, atau `TRIGGER`**. Akun **`aivis_migrator`** terpisah khusus DDL/deploy. *(Trigger `BEFORE UPDATE/DELETE` tidak diwajibkan pada baseline — `GAP-05`. Privilege **DBA/root** berada di luar batas perlindungan akun runtime dan memerlukan tata kelola operasional tersendiri.)*
4. **Referential Integrity Layer:** FK historis (`actor_user_id`, `target_user_id`, `client_id`, `causation_event_id`) memakai **`ON DELETE RESTRICT`** / **`NO ACTION`**. Koreksi event wajib berupa event baru, bukan mengubah histori.
- **Larangan Konten Audit:** Dilarang menyimpan Original Evidence, turunan gambar, signed URL penuh, PAT, password, atau rahasia industri di `audit_logs`. Retensi/anonimisasi tetap **`OPEN`** (`DD-06` / `GAP-08`).

---

## 3. Kebijakan Privasi Penggunaan AI & AI Privacy Firewall `[Confirmed]`

> [!CAUTION]
> **Harga gratis tidak berarti pemrosesan data otomatis bersifat privat — dan larangan pengiriman Evidence klien berlaku untuk seluruh provider AI (gratis maupun berbayar).** Pemeriksaan katalog saat audit (`2026-12-17`) mencatat `openrouter/free` memiliki metadata `isFree = true`, `Prompt = 0`, `Completion = 0`, dan **`mayTrainOnYourPrompts = true`**. Tidak semua provider di balik OpenRouter memiliki kebijakan data atau retensi yang sama. **Jangan melemahkan kebijakan privasi hanya karena suatu model berharga USD 0.**

**Pemisahan Cakupan Kebijakan (Wajib Dibedakan):**
- **(A) Visual Intelligence Aplikasi (`laravel/ai` v1.6.0):** Keputusan provider, model, dan confidence threshold berada pada **`DD-01`–`DD-03` (`[Pending Decision]`)**. Persetujuan pada `ADR-001` **tidak** menyetujui provider/model runtime Visual Intelligence.
- **(B) Provider/Model Agent Pengembang (Antigravity, Kilo Code):** Jalur Kilo Code diatur oleh [ADR-001](../07-decisions/ADR-001-kilo-gateway-free-router-policy.md) (`Accepted — User Approved`, `2026-12-17`); verifikasi operasional `BD-05` tetap **`[Pending Decision]`**.

Aturan keras yang berlaku mutlak untuk seluruh pengembang, agent (Antigravity, Kilo Code, Codex), dan modul Visual Intelligence — pada **seluruh provider AI, baik gratis maupun berbayar, termasuk eksperimen, debugging, evaluasi, dan inferensi produksi**:
1. **Dilarang keras** mengirim API Key, token, credentials, file `.env`, secrets, maupun data kredensial pengujian (mis. `WEB!G2:G5` historis pada Google Sheets) ke provider/model AI mana pun.
2. **Dilarang keras** mengirim data pribadi (PII) Client maupun Staff.
3. **Dilarang keras** mengirim dump database produksi.
4. **Dilarang keras** mengirim **Original Evidence milik klien** **serta seluruh turunannya** — termasuk `thumbnail`, `preview`, `compression`, `redaction`, `crop`, `transformed image`, hasil pemrosesan lainnya, maupun salinan lain yang tetap dapat merepresentasikan atau ditelusuri kembali ke Evidence klien — kepada **provider/model AI mana pun (gratis maupun berbayar)** untuk **eksperimen, debugging, evaluasi, maupun inferensi produksi**. **Tidak boleh ada pengecualian** melalui persetujuan pengguna maupun penilaian privasi; Original Evidence klien dan seluruh turunannya **tidak pernah** dapat direklasifikasi sebagai "data internal non-sensitif". *(Jalur AI historis pada `UC-23`, `UC-24`, dan `UC-27` yang mengirim Evidence klien ke AI atau menautkan hasil AI ke `evidence_id` klien berstatus **`Not Applicable` / Dilarang**; lihat [VISUAL-INTELLIGENCE.md](../02-architecture/VISUAL-INTELLIGENCE.md) dan [USE-CASES.md](../01-product/USE-CASES.md).)*
5. **Dilarang keras** mengirim **data rahasia industri** *(tanpa pengecualian di dalam [ADR-001](../07-decisions/ADR-001-kilo-gateway-free-router-policy.md) maupun kebijakan ini)*.
6. **Source Code Privat:** Perlakukan **source code privat AIVIS Sentinel sebagai non-public** sampai pengguna secara terpisah menyetujui risiko privasi melalui provider/model yang terbukti memiliki kebijakan training dan retensi yang dapat diterima. `kilo/openrouter/free` hanya digunakan untuk tugas umum dengan informasi publik atau sintetis.
7. **Dataset Evaluasi & Pengujian AI:** Pengembangan, pengujian, dan evaluasi Visual Intelligence (serta pengujian otomatis QA sesuai [TEST-AUTOMATION-AND-REGRESSION-POLICY.md](./TEST-AUTOMATION-AND-REGRESSION-POLICY.md)) hanya boleh menggunakan: **(a) data sintetis**, **(b) data publik yang memenuhi ketentuan penggunaan**, atau **(c) dataset terisolasi yang disetujui secara eksplisit** dengan **tanpa relasi ke `evidence_id` klien** (tidak dapat diperlakukan sebagai analisis atas Evidence klien dan tidak dapat memengaruhi `Finding` produksi). Pada jalur agent/provider dengan `mayTrainOnYourPrompts = true`, **hanya data sintetis atau publik** yang boleh digunakan; label "non-sensitif" saja tidak cukup untuk mengizinkan data internal. *Data policy*, retensi, dan ketentuan training wajib dapat diverifikasi sebelum penggunaan; jika tidak dapat diverifikasi atau tidak jelas, terapkan *fail-closed* dan hentikan penggunaan jalur tersebut.
8. **Pencatatan Data Policy (Kewajiban Audit Provider):** Sebelum dan selama pemakaian provider/model AI, rancangan audit wajib mencatat dan dapat mengidentifikasi minimal enam butir berikut untuk setiap provider/model yang dipakai: **(a) provider efektif**, **(b) *underlying model***, **(c) status training (`mayTrainOnYourPrompts`)**, **(d) *data policy* yang diperiksa**, **(e) *retention policy***, dan **(f) waktu atau versi kebijakan yang diverifikasi**.
   - **Lokasi & Mekanisme Pencatatan:** Untuk jalur agent **Kilo Code** (`ADR-001`), hasil pemeriksaan dicatat pada **log audit operasional sesi/checkpoint (`BD-05` — `[Pending Decision]`)**; untuk jalur **Visual Intelligence**, mekanisme/lokasi pencatatan pada rancangan audit evaluasi AI tetap berstatus **`[Pending Decision]` (`DD-01`/`DD-02`)** tanpa mengunci nama tabel atau kolom fisik baru (lihat [VISUAL-INTELLIGENCE.md](../02-architecture/VISUAL-INTELLIGENCE.md) dan [DATA-DICTIONARY.md](../02-architecture/DATA-DICTIONARY.md)). Jika salah satu butir tidak dapat diverifikasi, terapkan *fail-closed* dan hentikan penggunaan jalur tersebut.

---

## 4. Keamanan Kredensial & Kontrol Biaya Kilo Code ([ADR-001](../07-decisions/ADR-001-kilo-gateway-free-router-policy.md)) `[Confirmed]` / `[Proposed]`

*(Status kebijakan provider: **`Accepted — User Approved`** melalui [ADR-001](../07-decisions/ADR-001-kilo-gateway-free-router-policy.md), menggantikan ketentuan BYOK-only Master Plan Rev 1.2. Status verifikasi runtime/operasional `BD-05`: tetap **`[Pending]`** hingga audit operasional selesai — tidak diklaim sudah aktif.)*

1. **Klasifikasi Provider & Pemisahan Router (`ADR-001`):**
   - **Allowed:** **`kilo/openrouter/free`** (model `openrouter/free` melalui Kilo Gateway) serta **OpenRouter BYOK langsung** sebagai opsi tambahan bila harga USD 0, routing, dan data policy terverifikasi.
   - **Not Approved (Dilarang):** `kilo-auto/free`, `kilo-auto/small`, Kilo Auto Efficient, Kilo Auto Frontier, dan seluruh model berbayar atau *paid fallback*.
   - **Optional (Bukan Fallback Otomatis):** **NVIDIA NIM** (`moonshotai/kimi-k3.1-pro` tercatat di config global sebelumnya): NVIDIA mencantumkan **Free Endpoint** (*endpoint trial*) **hanya untuk *internal testing and evaluation*** dan **tidak boleh digunakan untuk produksi tanpa subscription yang sesuai ketentuan NVIDIA** (jangan menyimpulkan endpoint trial bebas dipakai produksi karena harga awalnya USD 0). `User Content` dan `Generated Content` dapat digunakan untuk peningkatan produk NVIDIA, termasuk *AI models*; penggunaan dapat dicatat untuk keamanan, *fraud*, dan *abuse monitoring*; serta **data pribadi, *confidential information*, dan data sensitif dilarang dikirim** ke endpoint trial tersebut. NVIDIA NIM tetap **opsional**, **bukan fallback otomatis**, **bukan main provider otomatis disetujui**, entri config tidak membuktikan aktif/dipilih, serta memerlukan verifikasi ulang harga, *data handling*, *terms*, **audit, dan persetujuan terpisah**.
   - **Larangan Penyamakan Router:** `kilo/openrouter/free`, `kilo-auto/free`, dan `openrouter/free` BYOK langsung adalah tiga mekanisme routing berbeda dan tidak boleh disamakan.
2. **Syarat Zero-Cost (8 Ketentuan) & Audit Precedence 5 Level + 10 Jalur Inference (`A–J`):**
   - Sebelum model digunakan, wajib memverifikasi: (1) prompt = USD 0, (2) completion = USD 0, (3) biaya tambahan (request, image, web search, modality lain), (4) dukungan tool calling untuk agentic workflow, (5) context window & structured output, (6) provider & underlying model, (7) tidak ada fallback berbayar, serta (8) **fail-closed** jika tarif/provider/model efektif tidak dapat diverifikasi. Jangan mengunci nama underlying model sebagai konfigurasi permanen.
   - Precedence resmi: `1. Session Override -> 2. Last Picked per Agent -> 3. Per-Agent Model Config -> 4. Global Model Config -> 5. Auto Free [TIDAK DISETUJUI]`.
   - Jalur yang wajib diaudit pada `BD-05` (`A–J`): Main/Agentic & Session Override, `small_model` (tidak disetujui menggunakan `kilo-auto/small` terlepas dari resolusi harga underlying mengikuti akun/saldo Gateway), `subagent_model`, `memory_model`, `agent.compaction.model`, Per-Agent override, Per-Task/Subagent/Workflow override, Autocomplete *(catatan audit statis `BD-05B` `2026-12-20`: telah **dihapus** di Kilo Code `7.8.43`, PR `#16698`)*, Speech-to-Text (`experimental.speech_to_text_*` tetap nonaktif sampai lolos biaya & privasi), serta Provider/Model Fallback & Rate Limit (Kilo Gateway Free Models `200 req/jam/IP` vs OpenRouter Direct `20 RPM` & `50/1.000 RPD` per `2026-12-17`; stop pada HTTP `429` / provider unavailable tanpa paid fallback). *(Audit `2026-12-17` mengamati versi `7.9.0`; pemeriksaan `BD-05`/`BD-05B` `2026-12-20` memverifikasi versi aktif **`kilocode.kilo-code@7.10.0`** dengan folder residu `7.9.0` masih ada, `kilo-auto/free` akses anonim dipulihkan pada `7.9.1` PR `#17203`, serta `BD-05C` mengisolasi sementara 3 MCP lokal `context7`, `playwright`, `dbhub` dengan `"enabled": false`; verifikasi live UI tetap **`NOT VERIFIED`** dan `BD-05` tetap `[Pending Decision]`.)*
3. **Penyimpanan Kredensial:** Prioritaskan konfigurasi global di luar repository (Windows: `C:\Users\<Username>\.config\kilo\kilo.jsonc`) atau mekanisme kredensial eksternal extension; **dilarang keras** menyimpan API Key/token pada file proyek (`kilo.jsonc`, `.kilo/kilo.jsonc`, `.env` ter-commit), mencetaknya ke terminal/log, atau memasukkannya ke prompt/PRD.

---

## 5. Keamanan Repository Git & Hygiene

- Root [.gitignore](../../.gitignore) (di-commit pada `6b77e58` dan telah di-push hingga HEAD `6961261` pada `main` / `origin/main`) melindungi `.env`, `.env.*` (kecuali `.env.example`), `*.sqlite*`, `*.db`, `*.pem`, `*.key`, `*.p12`, `*.pfx`, `*.jks`, `*.keystore`, `key.properties`, `*credentials*.json`, `vendor/`, `node_modules/`, build output Laravel/Flutter termasuk `/aivis_mobile/android/build/`, `storage/app/private/*`, dan `*.log`.
- Dilarang melakukan history rewrite, force push, atau menghapus riwayat commit baseline (`5fb22aa` → `827c9cc` `aivis-web/resources/css/app.css` → `6b77e58` → `b6ed9b6` → `6961261`).
- Sebelum Phase 3, pertimbangkan mengaktifkan GitHub Secret Scanning atau scanner entropi (`gitleaks`) dengan persetujuan terpisah (`R-01`).

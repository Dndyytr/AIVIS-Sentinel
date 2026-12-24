# API Contract — AIVIS Sentinel (`/api/v1/*`)

> **Single Source of Truth (SSOT):** Kontrak REST API versi 1 antara **AIVIS Web Backend (`aivis-web/`)** dan **AIVIS Field Mobile (`aivis_mobile/`)**.
> **Status:** Kontrak `/api/v1/*` tetap **`Approved`** melalui ADR-006 dan ADR-008 (`2026-12-21`) serta ADR-010 (`2026-12-23`, *partially superseding* ketentuan transfer/S3/signed-URL ADR-007 untuk coursework scope; ketentuan non-conflicting ADR-007 tetap dipertahankan). **Implementation Authorization: PARTIAL — Expanded Mobile Authentication VS1 Scope approved `2026-12-23`; documentation review gate remains active.** Cakupan yang disetujui terbatas pada `POST /api/v1/auth/login`, `POST /api/v1/auth/two-factor-challenge`, `POST /api/v1/auth/logout`, `GET /api/v1/auth/me`, fondasi Sanctum PAT, pemetaan role khusus autentikasi mobile, pemeriksaan status akun/kelayakan mobile, middleware PAT `field:mobile`, challenge 2FA, limiter API, serta satu event `auth.logout` pada unified `audit_logs`. **Source-code execution remains on hold until this documentation reconciliation passes independent review.** Work Orders, sync, Evidence, Controlled Account Invitation, full RBAC, administrasi deactivation/reactivation, global session/token revocation, general Audit Log module, dan endpoint lain tetap di luar cakupan. Fondasi device-binding/TTL/device-cap PAT sudah diuji terpisah; verifikasi kode aktual `MobilePersonalAccessTokenIssuer.php:80` menunjukkan issuer **sudah** menerbitkan `'abilities' => ['field:mobile']` (catatan wildcard `*` sebelumnya sudah usang). Endpoint autentikasi lain (mis. `/logout`) belum selesai diimplementasikan atau diverifikasi. `OQ-07`, `BD-04`/`OQ-10`, `OQ-11`, serta detail fisik/schema Audit Log yang disebut pada dokumen terkait tetap terbuka.

---

## 1. Konvensi Umum API (`ADR-006`, `ADR-008`, `ADR-010` / non-conflicting `ADR-007` — Contract Approved; Implementation Authorization Partial)

- **Base Path:** `/api/v1` (`TD-06`; JSON exception rendering `api/*` aktif di `aivis-web/bootstrap/app.php` `[Verified]`).
- **Header Wajib:**
  - `Accept: application/json`
  - `Authorization: Bearer <token>` *(seluruh endpoint selain `/auth/login`; Sanctum PAT TTL absolut **`90` hari**, no auto-extend, maks. **`3`** perangkat aktif/akun — `ADR-008`)*
  - `Idempotency-Key: <uuid-v4>` *(wajib pada endpoint mutasi `/sync/*` dan `/evidence/*`; unik per `(client_id, endpoint, idempotency_key)`, fingerprint `method + resource/path + payload hash`, auth/authz/tenant check sebelum replay, retensi **`90` hari pasca status terminal** — `ADR-006`)*
- **Common Success Response Envelope (`ADR-008`):**
  ```json
  {
    "data": {},
    "meta": {
      "request_id": "<uuid>",
      "server_time": "ISO-8601"
    }
  }
  ```
  *Untuk respons koleksi (list), `meta` menyertakan `pagination`:* `{"current_page": 1, "per_page": 20, "total": 100, "last_page": 5}` (default `page_size = 20`, maks. **`100`**, halaman awal `1`, `page_size > 100` → **`422`**).
- **Common Error Response Envelope (`ADR-008`):**
  ```json
  {
    "message": "Pesan ringkas yang aman.",
    "error_code": "ERROR_CODE",
    "errors": {},
    "meta": {
      "request_id": "<uuid>",
      "server_time": "ISO-8601"
    }
  }
  ```
  *Tidak pernah membocorkan token, password, secret, stack trace, atau detail internal sensitif.* Pada HTTP `409`, `meta` menyertakan `reconciliation_required: true|false`; pada HTTP `422` finalization, `meta` dapat menyertakan `missing_evidence_uuids` bila aman terhadap tenant isolation.
- **Semantik Kode HTTP (`ADR-008`):**
  - `400`: Request atau header tidak valid.
  - `401`: Token invalid, expired, revoked, atau akun nonaktif (`ADR-004`).
  - `403`: Pengguna terautentikasi tetapi tidak memiliki permission.
  - `404`: Resource tidak ditemukan atau disembunyikan untuk isolasi tenant.
  - `409 Conflict`: Konflik termasuk idempotency mismatch (**bukan** transient failure; **hentikan retry otomatis**).
  - `413`: Ukuran file melebihi batas (`25 MB` Original Evidence VS1).
  - `422 Unprocessable Entity`: Validasi bisnis/payload gagal (`BR-111`, MIME/signature/SHA-256, atau `SESSION_FINALIZATION_NOT_READY` non-terminal).
  - `429`: Rate limit dengan header `Retry-After` bila relevan.
  - `500`/`502`/`503`: Gangguan sementara internal server/storage (aman untuk retry backoff dengan `Idempotency-Key` sama).
- **Kebijakan Otorisasi, Tenant Boundary, & SoD (`Stage A3 Group A3, B, C, F`, `2026-12-21` — Tingkat Kontrak Kebijakan; Belum Diimplementasikan):**
  - **Tenant boundary *fail-closed*:** seluruh akses resource Client Portal dibatasi pada tenant key aktif **`client_id`** (bukan `client_company_id`); `client_id` `null`/tidak dapat diverifikasi ditolak (`403`/`404`) atau mengembalikan hasil kosong.
  - **Server-side rejection untuk role campuran & SoD:** pemberian/perubahan role yang menggabungkan `client_representative` dengan salah satu dari `7` role internal **wajib ditolak di sisi server** (`Group C`); pelanggaran `5` aturan SoD berbasis identitas user pada transaksi atau `Report` yang sama **wajib ditolak di sisi server** (`Group F`).
  - **Pemetaan permission workflow (`Group B`):** `commercial_readiness.verify`, `report.prepare`, `report.review`, `report.approve`, `report.issue` (tanpa menambah endpoint, HTTP method, payload, atau error code baru pada tahap `v1.31` ini).
- **Conflict Error Codes & `meta.reconciliation_required` (`ADR-006`):**

| `error_code` | `meta.reconciliation_required` | Makna |
| :--- | :---: | :--- |
| `IDEMPOTENCY_KEY_PAYLOAD_MISMATCH` | `false` | Key sama dengan payload/fingerprint berbeda. |
| `WORK_ORDER_CANCELLED` | `true` | Work Order telah dibatalkan di server. |
| `WORK_ORDER_REASSIGNED` | `true` | Work Order telah dialihkan ke inspector lain. |
| `SESSION_ALREADY_SYNCED_PAYLOAD_MISMATCH` | `true` | Server sudah `Synced` tetapi payload lokal berbeda. |
| `SESSION_CLIENT_UUID_PAYLOAD_MISMATCH` | `true` | `client_uuid` sama tetapi payload berbeda saat `POST /sync/sessions`. |

*(Session server `Synced` dengan payload identik merupakan **successful reconciliation**, bukan `409`.)*

---

## 2. Daftar Endpoint Vertical Slice 1 (`/api/v1/*`) `[Proposed]`

| Method & Path | Tujuan | Auth & Policy | Idempotency |
| :--- | :--- | :--- | :---: |
| `POST /api/v1/auth/login` | Login Field; sukses `200` dengan PAT atau `202` challenge jika 2FA enabled+confirmed | Public (throttled) | Tidak |
| `POST /api/v1/auth/two-factor-challenge` | Verifikasi TOTP/recovery code untuk challenge login mobile; PAT hanya diterbitkan setelah sukses | Public challenge (throttled; challenge-bound) | Tidak |
| `POST /api/v1/auth/logout` | Cabut current PAT (`data.revoked = true`) + event `auth.logout`; wajib `auth:sanctum` dan ability `field:mobile`, dikecualikan dari dynamic eligibility guard (DP-AUTH-17) | Bearer + `auth:sanctum` + `abilities:field:mobile` | Tidak |
| `GET /api/v1/auth/me` | Profil & role dari server (tanpa kembalikan PAT; `ADR-008`) | Bearer | Tidak |
| `GET /api/v1/work-orders` | Daftar WO (`?updated_since=`, pagination `20`/`100`, filter server user/assignment/tenant) | Bearer + `WorkOrderPolicy` | Tidak |
| `GET /api/v1/work-orders/{id}` | Detail WO read-only (`404` bila tak ada/disembunyikan) | Bearer + `WorkOrderPolicy` | Tidak |
| `POST /api/v1/sync/sessions` | Submit metadata Session + Point Results + manifest Evidence (`201 Created`+`Location` / `200 OK` replay) | Bearer + `WorkOrderPolicy` | **Wajib** |
| *(Domain-specific Inspection upload — route/schema `OPEN` `ES-OPEN-05`)* | Upload biner **direct multipart** ke private staging lokal per domain (menggantikan no-body signed `PUT` URL `ADR-007` untuk coursework scope — **`ADR-010`**) | Bearer + `InspectionSessionPolicy` | **Wajib** (`ES-OPEN-15`) |
| **`POST /api/v1/sync/sessions/{clientUuid}/finalize`** | **Tanpa body:** validasi penuh + InnoDB row lock + satu-satunya penerbit official `sync_receipts` (`1:1`) | Bearer + `InspectionSessionPolicy` | **Wajib (UUID-v4)** |
| `GET /api/v1/sync/sessions/{clientUuid}/status` | Status persisten aktual server (`Pending`/`Synced`/`Failed`/`Conflict`, read-only) | Bearer + `InspectionSessionPolicy` | Tidak |
| `GET /api/v1/audit-logs` | Read-only query `audit_logs` terpadu (`GAP-07`: `system_administrator` global; `project_coordinator` & `technical_reviewer` audit konflik job berwenang; `client_representative` & lainnya ditolak) | Bearer + `AuditLogPolicy` (server-side role/perm/tenant/job) | Tidak |
| *(Read/download streaming — `ES-003`, route `OPEN` `ES-OPEN-05`)* | **Authenticated Backend Streaming** dengan `Cache-Control: private, no-store`, `X-Content-Type-Options: nosniff`, `Content-Disposition: attachment` (tanpa signed/public URL atau path filesystem) | Web session / Bearer + domain Policy + `client_id` fail-closed | Tidak |
| *(Payment Proof, Completion Evidence, Device Audit Events, Admin Recovery — route/schema `OPEN` `ES-OPEN-05`/`08`/`11`)* | Workflow independen di luar Inspection `/finalize` dan di luar `sync_receipts` (`ADR-010`) | Auth + domain Policy + `ES-OPEN-10` | Per-domain (`ES-OPEN-08`/`15`) |

*(Catatan: `evidence_annotations` mobile sync **ditunda pasca-VS1** per `ADR-007` — tidak termasuk endpoint VS1 di atas.)*

---

## 3. Spesifikasi Request/Response Endpoints (Contract Approved; Implementation Status Is Scoped Separately)

### 3.1 Authentication & Work Orders (`ADR-008` — Ratified VS1 Mobile Auth)

#### `POST /api/v1/auth/login`
- **Request:** `email`, `password`, `device_id` (UUID v4), `device_name` (setelah trim 1–255 karakter).
- Backend memverifikasi kredensial, status akun, email terverifikasi, dan kelayakan akun Field. Respons tidak boleh mengungkap keberadaan email atau konfigurasi 2FA akun.
- Hanya akun `staff` yang memiliki role `field_inspector` dan tidak memiliki role `client_representative` yang eligible. Multi-role internal diperbolehkan; role efektif pada AIVIS Field tetap `field_inspector`. Resolusi role membaca pivot `user_roles` dengan nilai `role_slug` yang divalidasi oleh PHP Backed Enum delapan `RoleSlug` resmi. `account_type` diturunkan dari klasifikasi role (`staff`/`client`), bukan disimpan sebagai nilai otoritatif terpisah.
- Jika 2FA belum diaktifkan, login sukses mengembalikan `200 OK` dengan PAT. Jika 2FA sudah diaktifkan dan dikonfirmasi, login mengembalikan `202 Accepted` dan **tidak** mengeluarkan PAT.
- Login API memiliki rate limit terpisah `5` request/menit berdasarkan email ternormalisasi + IP. Rate limit Fortify/Web tidak berubah.
- **Pemeriksaan batas perangkat sebelum challenge/issuance:** sebelum mengembalikan `202` challenge 2FA, backend memeriksa jumlah PAT aktif per akun. Jika terdapat PAT aktif untuk kombinasi akun dan `device_id` yang sama, login diperlakukan sebagai rotasi perangkat yang sama. Jika tidak ada PAT aktif untuk perangkat tersebut dan sudah ada `3` perangkat aktif, tolak dengan `400 DEVICE_LIMIT_REACHED` dan jangan menerbitkan challenge. Pada jalur tanpa 2FA, pemeriksaan awal yang sama harus dilakukan sebelum proses penerbitan PAT.
- **Pemeriksaan final sebelum PAT:** tepat sebelum penerbitan PAT, hitung ulang dalam transaksi dengan row lock pada user dan data token yang relevan. Saat rotasi, kecualikan PAT aktif perangkat yang sama dari hitungan sebelum menggantinya; untuk perangkat baru, pastikan jumlah setelah penerbitan tidak melebihi `3`. Jika batas tidak lagi tersedia, kembalikan `400 DEVICE_LIMIT_REACHED`; pada alur challenge, konsumsi/invalidate challenge tanpa menerbitkan PAT. Rotasi perangkat yang sama tidak mencabut PAT perangkat lain.

**Contoh Request:**
```json
{
  "email": "user@example.com",
  "password": "<redacted>",
  "device_id": "<uuid-v4>",
  "device_name": "Nama Perangkat"
}
```

**Respons `200 OK` (tanpa 2FA aktif):** envelope standar `ADR-008`; `data` berisi `token`, `token_type: "Bearer"`, `expires_at` (`+90` hari), dan `user` (`id`, `name`, `email`, `role: "field_inspector"`, `account_type: "staff"`). PAT yang akan diterbitkan sesuai baseline baru harus memiliki Sanctum ability `field:mobile` (tepat satu ability; tanpa wildcard `*`). **Catatan kondisi source saat ini (terverifikasi):** `aivis-web/app/Services/MobilePersonalAccessTokenIssuer.php:80` **sudah** menetapkan `'abilities' => ['field:mobile']` (tepat satu ability, tanpa wildcard `*`); catatan lama tentang wildcard `*` telah dikoreksi.

**Respons `202 Accepted` (2FA aktif dan terkonfirmasi):**
```json
{
  "data": {
    "challenge_id": "<opaque-random-value>",
    "verification_methods": ["totp", "recovery_code"],
    "expires_at": "ISO-8601 (+5m)"
  },
  "meta": {
    "request_id": "<uuid>",
    "server_time": "ISO-8601"
  }
}
```
Respons `202` tidak boleh berisi PAT atau token bearer.

#### `POST /api/v1/auth/two-factor-challenge`
- **Request:** `challenge_id`, `method` (`totp` atau `recovery_code`), dan `code`.
- Challenge tersimpan di `mobile_auth_challenges`; hanya hash SHA-256 dari nilai challenge yang disimpan. Challenge terikat server-side pada `user_id`, `device_id`, dan `device_name` saat login; identitas perangkat tidak dikirim ulang.
- Challenge berlaku `5` menit, sekali pakai, maksimal `5` percobaan gagal per challenge, serta rate limit endpoint terpisah `5` request/menit berdasarkan `user_id` yang di-resolve server dari record challenge + IP. Untuk `challenge_id` yang tidak valid atau tidak dapat di-resolve server, gunakan **IP-only fallback** (bucket berbasis IP saja); jangan memakai raw `challenge_id` sebagai identitas pengguna atau membocorkan hasil resolusi. Menunggu jendela rate limit berikutnya tidak mereset hitungan gagal challenge.
- `totp` diverifikasi menggunakan secret 2FA pengguna; `recovery_code` harus diperlakukan single-use. Kode TOTP/recovery code tidak disimpan di challenge table, application log, atau audit log.
- Sesaat sebelum PAT diterbitkan, backend mengunci/memeriksa ulang email terverifikasi, akun aktif (`deactivated_at IS NULL`), role efektif/klasifikasi akun, larangan role campuran, status 2FA masih enabled+confirmed, dan kesesuaian identitas perangkat. Jika pemeriksaan gagal, PAT tidak diterbitkan dan challenge diinvalidasi.
- PAT baru hanya diterbitkan setelah faktor kedua valid. Respons sukses `200 OK` memakai format respons login normal.
- Challenge invalid, salah kode, expired, consumed, atau sudah mencapai `5` kegagalan menghasilkan `401`; format request tidak valid `422`; rate limit `429`; kegagalan internal `500`. Respons aman tidak boleh membocorkan keberadaan akun atau konfigurasi 2FA.

**Contoh Request:**
```json
{
  "challenge_id": "<opaque-random-value>",
  "method": "totp",
  "code": "<redacted>"
}
```

#### `POST /api/v1/auth/logout`
- Bearer PAT; tanpa request body. Route tetap melewati `auth:sanctum` dan pemeriksaan ability `field:mobile`, tetapi **dikecualikan hanya dari dynamic eligibility guard DP-AUTH-16** (status aktif, email terverifikasi, dan role `field_inspector`). Ini memungkinkan pemilik token mencabut current PAT sendiri walaupun akun dinonaktifkan, email tidak lagi terverifikasi, atau role telah dicabut. Tidak ada akses ke endpoint mobile lain yang diberikan oleh pengecualian ini. Logout hanya mencabut PAT perangkat yang sedang digunakan; token perangkat lain tidak dicabut.
- Dalam satu transaksi database, backend mencabut PAT saat ini dan menulis satu event `auth.logout` ke unified `audit_logs`. Kegagalan insert audit harus membatalkan transaksi pencabutan; server tidak boleh melaporkan logout berhasil tanpa catatan.
- Event minimal: `actor_user_id`, `actor_type = user`, `action = auth.logout`, `entity_type = personal_access_token`, `entity_id` = ID record PAT yang dicabut, `request_id` HTTP/API, `context_json.channel = mobile_api`, `ip_address`, `user_agent`, dan `created_at` server UTC.
- Dilarang mencatat raw PAT, token hash, password, TOTP secret/code, recovery code, maupun secret lain. Event ini **tidak** mengotorisasi general Audit Log module, viewer `GET /api/v1/audit-logs`, taxonomy audit lain, atau kebijakan retensi.
- Sukses `200 OK`: `data.revoked = true` dengan envelope standar. Token yang dicabut tidak dikembalikan.

#### `GET /api/v1/auth/me`
- Bearer PAT; mengembalikan profil dan identitas efektif dari server (`id`, `name`, `email`, `role: field_inspector`, `account_type: staff`); PAT tidak dikembalikan.
- Token invalid/expired/revoked, akun nonaktif, atau email tidak lagi terverifikasi menghasilkan `401`. Role tidak lagi memenuhi kelayakan Field atau ability tidak ada menghasilkan `403`.

#### Protected Mobile API Guard (DP-AUTH-16)
- Setiap permintaan ke endpoint mobile terlindungi **selain logout** memverifikasi PAT Sanctum dan ability `field:mobile`, status aktif, email terverifikasi, kelayakan role `field_inspector`, dan ketiadaan kombinasi role internal + `client_representative`. Logout memiliki komposisi route guard tersendiri sesuai DP-AUTH-17: `auth:sanctum` + ability `field:mobile`, tanpa dynamic eligibility checks.
- Status akun/email gagal: `401`; role tidak eligible atau ability hilang: `403`.
- Pemeriksaan ini tidak menjalankan workflow deaktivasi/reaktivasi, tidak mencabut semua PAT/sesi web, dan tidak menutup `OQ-11`.

**Catatan kontrak terbuka sebelum source implementation:** pemetaan HTTP/error code spesifik untuk setiap alasan penolakan saat login sambil menjaga non-disclosure; serta rincian fisik/schema event `auth.logout` pada unified `audit_logs` (termasuk panjang kolom action/type, semantik fisik `client_id`, korelasi standalone event, dan schema `context_json`). Pengecualian logout dari dynamic eligibility guard telah diputuskan pada DP-AUTH-17; timing device-cap telah diputuskan pada DP-AUTH-18.

#### Work Orders (tetap di luar otorisasi tahap ini)
- **`GET /api/v1/work-orders`:** Query `?updated_since=ISO8601&page=1&per_page=20` (`per_page` default `20`, maks. `100`, `>100` → `422`). Server memfilter user/assignment/tenant (mengabaikan `client_id` dari client). Sukses `200`: envelope standar dengan pagination. Error: `401`, `403`, `422`.
- **`GET /api/v1/work-orders/{id}`:** Read-only detail sesuai SSOT; tidak mengubah status WO. Sukses `200`: `data` resource dan `meta`. Error: `401`, `403`, `404` (tidak ditemukan/disembunyikan).

### 3.2 Submit Metadata Session + Manifest Evidence (`POST /api/v1/sync/sessions`)

> [!NOTE]
> - **`result_outcome` menggunakan Verbatim Title Case (`UDQ-04A`/`D3.4`):** `"Normal"`, `"Finding"`, `"Not Accessible"`, `"Not Applicable"`.
> - **`exception_status`** wajib untuk `Not Accessible`/`Not Applicable` dan terpisah dari `result_outcome` maupun `exception_reason` (**Approved Forward Baseline `Stage A3 Group D`, `2026-12-21`:** `"Pending Review"`, `"Accepted"`, `"Rejected"`, `"Resolved"`; tidak otomatis mengubah `result_outcome`). **`result_value`** wajib untuk `Normal`/`Finding`, boleh `null` untuk `Not Accessible`/`Not Applicable`.
> - **`formal_severity`** *(relevan pada domain keputusan `Technical Reviewer`, bukan field yang ditetapkan Mobile/AI)*: **Approved Forward Baseline `Stage A3 Group E` (`2026-12-21`)** — `"Low"`, `"Medium"`, `"High"`, `"Critical"` (ambang teknis & payload keputusan penuh domain non-sync tetap terbuka).
> - Nilai `source_type: "mobile_camera"` dan placeholder `<sha256-computed-from-exact-binary-file>` bersifat ilustratif; format VS1 hanya **JPEG/PNG** maks. **`25 MB`** (`ADR-007`).

```json
{
  "client_uuid": "0195f7c2-9b10-7c21-9b34-61a8e41b2c01",
  "work_order_id": 42,
  "status": "Submitted",
  "submitted_at_device": "2026-12-17T08:15:00Z",
  "point_results": [
    {
      "client_uuid": "0195f7c2-9b10-7c21-9b34-61a8e41b2c10",
      "inspection_point_id": 101,
      "result_outcome": "Normal",
      "result_value": "Surface coating intact; minor staining observed",
      "exception_status": null,
      "exception_reason": null
    },
    {
      "client_uuid": "0195f7c2-9b10-7c21-9b34-61a8e41b2c11",
      "inspection_point_id": 102,
      "result_outcome": "Not Accessible",
      "result_value": null,
      "exception_status": "Pending Review",
      "exception_reason": "Area diblokir scaffolding perawatan eksternal saat inspeksi"
    }
  ],
  "evidence_manifest": [
    {
      "client_uuid": "0195f7c2-9b10-7c21-9b34-61a8e41b2c20",
      "inspection_point_id": 101,
      "source_type": "mobile_camera",
      "mime_type": "image/jpeg",
      "byte_size": 1843200,
      "sha256_checksum": "<sha256-computed-from-exact-binary-file>",
      "captured_at": "2026-12-17T08:10:12Z"
    }
  ]
}
```

- **Session Baru (`201 Created` + Header `Location: /api/v1/sync/sessions/{clientUuid}`):** `server_sync_status = "Pending"`, tanpa official `sync_receipts`.
- **Idempotent Replay Identik (`200 OK`):** mengembalikan resource yang ada tanpa overwrite atau duplikasi.
- **UUID Sama, Payload Berbeda (`409 Conflict`):** `error_code: "SESSION_CLIENT_UUID_PAYLOAD_MISMATCH"`, `meta.reconciliation_required: true` (butuh human-approved reconciliation).
- **Error lain:** `400`, `401`, `403`, `409` (`WORK_ORDER_CANCELLED`, `WORK_ORDER_REASSIGNED`, `IDEMPOTENCY_KEY_PAYLOAD_MISMATCH`, `SESSION_ALREADY_SYNCED_PAYLOAD_MISMATCH`), `422` (`BR-111`), `429`, `5xx`.

```json
{
  "data": {
    "client_uuid": "0195f7c2-9b10-7c21-9b34-61a8e41b2c01",
    "business_status": "Submitted",
    "server_sync_status": "Pending",
    "missing_evidence_uuids": ["0195f7c2-9b10-7c21-9b34-61a8e41b2c20"]
  },
  "meta": {
    "request_id": "<uuid>",
    "server_time": "2026-12-21T08:20:01Z"
  }
}
```

### 3.3 Upload Biner & Authenticated Streaming Evidence (`ADR-010`, `ES-OPEN-05`/`13`/`15`)
- **Penggantian Alur Transfer (`ADR-010` — coursework scope):** Alur lama `POST /api/v1/evidence/{clientUuid}/upload` tanpa body yang menerbitkan signed `PUT` URL (`15` menit) dan signed `GET` URL (`5` menit) **digantikan** oleh **direct multipart upload ke private local staging** per domain serta **Authenticated Backend Streaming** untuk baca/download.
- **Batas Terbuka (`ES-OPEN-05`, `ES-OPEN-08`, `ES-OPEN-11`, `ES-OPEN-15`):** Nama route final, schema multipart, detail range-request/header tambahan, payload device-reported audit delivery, payload Administrative Recovery, serta komponen fingerprint idempotency per domain **tetap terbuka** dan tidak dikarang di sini.
- **Kebijakan File & Validasi (`ES-009`–`ES-013`):** Inspection Original Evidence (`JPEG`/`PNG`, maks. `25 MB`, tanpa PDF); Payment Proof (`JPEG`/`PNG`/`PDF`, maks. `10 MB`); Completion Evidence (`JPEG`/`PNG`/`PDF`, maks. `25 MB`). Interpretasi byte `MB` vs `MiB` tetap terbuka (`ES-OPEN-02`). Semua domain wajib cek ekstensi, MIME aktual, magic bytes, ukuran aktual, dan SHA-256 dari byte eksak. PDF khusus Payment/Completion wajib parser + antivirus lokal *fail-closed* (`ES-OPEN-03`/`04`).
- **Header Proteksi Streaming (`ES-003`):** `Cache-Control: private, no-store`, `X-Content-Type-Options: nosniff`, `Content-Disposition: attachment` (kecuali kebijakan inline preview disetujui terpisah). Tidak pernah mengekspos path filesystem atau URL publik/langsung.
- **Aturan Integritas & Cleanup (`ES-014`, `ES-020`, `ES-OPEN-13`):** Canonical binary immutable (*first-valid-write-wins* untuk Inspection). Gagal verifikasi → `Failed` + private quarantine (maks. `7` hari). Orphan staging tetap `24` jam (**pemicu baru terbuka di `ES-OPEN-13`** setelah penghapusan signed URL expiry). Penghapusan otomatis canonical Evidence dinonaktifkan hingga retensi numerik disetujui (`ES-OPEN-01`).

### 3.4 Permintaan Finalisasi & Official Acknowledgement (`POST /api/v1/sync/sessions/{clientUuid}/finalize` — `ADR-006`)
- **Tanpa request body**; Bearer PAT; `Idempotency-Key` wajib (**UUID-v4**).
- Backend memvalidasi `BR-111`, Session, Point Results, seluruh manifest Evidence, keberadaan objek, ukuran, MIME, magic bytes, dan SHA-256 **di luar transaksi DB panjang**; lalu mengambil **MySQL `8.4` LTS InnoDB row-level lock** (`REPEATABLE READ`, `SELECT ... FOR UPDATE`, bounded retry maks. `3` percobaan untuk deadlock/lock timeout yang memenuhi syarat — `GAP-06`, tanpa mengulang side effect eksternal) pada Inspection Session, memeriksa ulang status pasca lock, menulis `sync_receipts` (`UNIQUE inspection_session_id`, strict `1:1`), auto-membuat maks. `1` draft `preliminary_finding` per `result_outcome = Finding`, menulis `audit_logs`, dan commit transaksi DB singkat.
- **Response `200 OK` (Hanya Jika 100% Lengkap & Valid):**
```json
{
  "data": {
    "sync_receipt_id": 1,
    "client_uuid": "0195f7c2-9b10-7c21-9b34-61a8e41b2c01",
    "business_status": "Submitted",
    "server_sync_status": "Synced",
    "verified_evidence_count": 1,
    "declared_evidence_count": 1,
    "server_ack_at": "2026-12-21T08:21:14Z"
  },
  "meta": {
    "request_id": "<uuid>",
    "server_time": "2026-12-21T08:21:14Z"
  }
}
```
- **Response `422 SESSION_FINALIZATION_NOT_READY` (Non-Terminal):** tidak membuat official receipt; retry memakai `Idempotency-Key` sama dan backend mengevaluasi ulang kondisi terbaru.
```json
{
  "message": "Sesi belum siap difinalisasi; sebagian bukti belum terverifikasi.",
  "error_code": "SESSION_FINALIZATION_NOT_READY",
  "errors": {},
  "meta": {
    "request_id": "<uuid>",
    "server_time": "2026-12-21T08:20:30Z",
    "missing_evidence_uuids": ["0195f7c2-9b10-7c21-9b34-61a8e41b2c20"]
  }
}
```
- **Error lain:** `400`, `401`, `403`, `404`, `409` (`IDEMPOTENCY_KEY_PAYLOAD_MISMATCH`, `WORK_ORDER_CANCELLED`, `WORK_ORDER_REASSIGNED`, `SESSION_ALREADY_SYNCED_PAYLOAD_MISMATCH`), `429`, `5xx`. Replay sukses mengembalikan `sync_receipt_id` & `server_ack_at` yang sama.

### 3.5 Rekonsiliasi Status Server (`GET /api/v1/sync/sessions/{clientUuid}/status` — `ADR-005`, `ADR-006`)
Read-only; tidak memicu retry atau finalisasi; tidak pernah mengembalikan `Syncing` persisten atau `Local Only`. `404` bila tidak ada/disembunyikan.
```json
{
  "data": {
    "client_uuid": "0195f7c2-9b10-7c21-9b34-61a8e41b2c01",
    "business_status": "Submitted",
    "server_sync_status": "Pending",
    "declared_evidence_count": 3,
    "verified_evidence_count": 1,
    "missing_evidence_uuids": ["0195f7c2-9b10-7c21-9b34-61a8e41b2c21", "0195f7c2-9b10-7c21-9b34-61a8e41b2c22"],
    "evidence_states": [
      {
        "client_uuid": "0195f7c2-9b10-7c21-9b34-61a8e41b2c20",
        "status": "Synced",
        "verified_at": "2026-12-21T08:20:45Z",
        "last_error_code": null
      }
    ],
    "server_ack_at": null
  },
  "meta": {
    "request_id": "<uuid>",
    "server_time": "2026-12-21T08:20:50Z"
  }
}
```

### 3.6 Pembacaan Audit Log Terpadu (`GET /api/v1/audit-logs` — `GAP-07`, `Planned / Not Implemented`)
- **Read-only (`BR-114`):** tidak ada endpoint `POST`/`PUT`/`PATCH`/`DELETE` untuk mutasi atau penghapusan `audit_logs`.
- **Otorisasi Server-Side (bukan pembatasan UI):**
  - `system_administrator`: audit global.
  - `project_coordinator`: audit konflik dalam cakupan job yang menjadi kewenangannya.
  - `technical_reviewer`: audit konflik dalam cakupan job yang menjadi kewenangannya.
  - `client_representative` dan role lain: **tidak memperoleh akses** ke raw audit log secara otomatis (`403`).
- Menggunakan common success envelope (`meta.pagination` default `20`, maks. `100`, `>100` → `422`) dan tidak pernah membocorkan Original Evidence, turunan gambar, path filesystem privat, PAT, password, atau rahasia industri. *(Daftar filter query tambahan & skema respons final tetap dilengkapi saat otorisasi implementasi.)*

---

## 4. Aturan Perubahan Kontrak API
- Setiap perubahan endpoint, field payload, atau error code wajib diperbarui terlebih dahulu di dokumen ini dan di-review lintas agent (Antigravity + Kilo Code) sebelum diimplementasikan di `aivis-web/` dan `aivis_mobile/`.

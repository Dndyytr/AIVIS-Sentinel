# API Contract — AIVIS Sentinel (`/api/v1/*`)

> **Single Source of Truth (SSOT):** Kontrak REST API versi 1 antara **AIVIS Web Backend (`aivis-web/`)** dan **AIVIS Field Mobile (`aivis_mobile/`)**.
> **Status:** `[Proposed]` — Versioning `/api/v1/*` (`TD-06`) dan Sanctum PAT (`TD-02`) menunggu persetujuan final pada `BD-03` sebelum fase implementasi paralel Web ↔ Mobile dimulai.

---

## 1. Konvensi Umum API `[Proposed]`

- **Base Path:** `/api/v1` (dimount lewat `routes/api.php` pada Phase 3; JSON exception rendering untuk `api/*` sudah aktif di `aivis-web/bootstrap/app.php` `[Verified]`).
- **Header Wajib (`[Proposed]` / `[Pending Decision]` pada `TD-11` & `BD-03`):**
  - `Accept: application/json`
  - `Authorization: Bearer <token>` *(seluruh endpoint selain `/auth/login`; skema Sanctum PAT `TD-02` `[Recommended] / [Pending Decision]`)*
  - `Idempotency-Key: <uuid-v4>` *(wajib pada seluruh endpoint mutasi `/sync/*` dan `/evidence/*` — `TD-11` `[Recommended] / [Pending Decision]`)*
  - `X-Content-SHA256: <64-char-hex>` *(wajib pada endpoint upload biner Evidence — `[Proposed]`)*
- **Envelope Respons Standar:**
  - Sukses: `{"data": ..., "meta": {"server_time": "ISO-8601"}}`
  - Error: `{"message": "...", "error_code": "...", "errors": {...}}`
- **Semantik Kode HTTP:**
  - `200`/`201`: Berhasil diproses (atau replay idempoten sukses dengan respons konsisten).
  - `401`: Token tidak valid / kedaluwarsa / dicabut (Mobile wajib menghentikan sync loop & meminta re-auth).
  - `403`: Pelanggaran RBAC Policy atau akses Work Order milik inspector lain.
  - `409 Conflict`: Konflik versi/status (mis. `server aggregate Synchronization Status = Synced` pada Session tersebut, atau WO sudah dibatalkan/dialihkan) — Mobile wajib menandai `Conflict`, **dilarang menimpa data dengan Business Status `Submitted` maupun data yang sudah memperoleh acknowledgment `Synced`**.
  - `422 Unprocessable Entity`: Gagal validasi bisnis (mis. **BR-111** ada required Inspection Point kosong tanpa exception+alasan, atau checksum SHA-256 tidak cocok).
  - `429` / `5xx`: Error sementara — aman untuk retry dengan exponential backoff & `Idempotency-Key` yang sama.

---

## 2. Daftar Endpoint Vertical Slice 1 (`/api/v1/*`) `[Proposed]`

| Method & Path | Tujuan | Auth & Policy | Idempotency |
| :--- | :--- | :--- | :---: |
| `POST /api/v1/auth/login` | Login Field Inspector & terbitkan Sanctum PAT terikat `device_id` | Public (throttled) | Tidak |
| `POST /api/v1/auth/logout` | Mencabut token perangkat aktif + tulis Audit Log | Bearer (`auth:sanctum`) | Tidak |
| `GET /api/v1/auth/me` | Profil akun aktif, tipe akun, role, status perangkat — **`[Proposed — Optional Extension]`** *(tidak termasuk daftar baseline endpoint H.3 Master Plan)* | Bearer | Tidak |
| `GET /api/v1/work-orders` | Daftar Work Order milik inspector (`?updated_since=ISO8601`) | Bearer + `WorkOrderPolicy` | Tidak |
| `GET /api/v1/work-orders/{id}` | Detail WO, Asset, Inspection Plan, dan daftar required Inspection Points | Bearer + `WorkOrderPolicy` | Tidak |
| `POST /api/v1/sync/sessions` | Mengirim metadata Inspection Session + seluruh Point Results + manifest Evidence UUID | Bearer + `WorkOrderPolicy` | **Wajib** |
| `POST /api/v1/evidence/{clientUuid}/upload` | Mengunggah 1 file biner Original Evidence beserta `X-Content-SHA256` | Bearer + `InspectionSessionPolicy` | **Wajib** |
| **`POST /api/v1/sync/sessions/{clientUuid}/finalize`** | **Mobile meminta finalisasi Session; Backend satu-satunya penerbit official ack `Synced`** | Bearer + `InspectionSessionPolicy` | **Wajib** |
| `GET /api/v1/sync/sessions/{clientUuid}/status` | Memeriksa status penerimaan aktual di Server State Authority per entity & per file (rekonsiliasi pasca timeout/crash) | Bearer + `InspectionSessionPolicy` | Tidak |

---

## 3. Contoh Payload & Respons Kontrak Inti

### 3.1 Submit Metadata Session + Manifest Evidence (`POST /api/v1/sync/sessions`)

**Request (Contoh Ilustratif — `[Proposed]`):**

> [!NOTE]
> **Peringatan Nilai Contoh & Checksum:**
> - Nilai `exception_status: "inaccessible"` dan `source_type: "mobile_camera"` pada contoh di bawah berstatus **`[Proposed Example — Not Official Enum]`**. Daftar resmi `exception_status` dan `source_type` tetap menunggu sumber tertulis / keputusan pengguna (`BD-02` / `BD-03`).
> - Placeholder `<sha256-computed-from-exact-binary-file>` bukan checksum SHA-256 valid dan **tidak boleh** dipakai untuk upload produksi; pada implementasi nyata nilai wajib dihitung persis dari file biner aktual yang diunggah.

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
      "result_value": "Surface coating intact; minor staining observed",
      "exception_status": null,
      "exception_reason": null
    },
    {
      "client_uuid": "0195f7c2-9b10-7c21-9b34-61a8e41b2c11",
      "inspection_point_id": 102,
      "result_value": null,
      "exception_status": "inaccessible",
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

**Response (`200 OK` — Partial Sync: Metadata Diterima, Evidence Belum Terunggah):**
*(Catatan pemetaan field: `server_sync_status` adalah **API response field** yang dikomputasi dari sumber server otoritatif `evidence_upload_states` dan `sync_receipts`, bukan otomatis nama kolom fisik database.)*
```json
{
  "data": {
    "client_uuid": "0195f7c2-9b10-7c21-9b34-61a8e41b2c01",
    "business_status": "Submitted",
    "server_sync_status": "Pending",
    "missing_evidence_uuids": [
      "0195f7c2-9b10-7c21-9b34-61a8e41b2c20"
    ]
  },
  "meta": {
    "server_time": "2026-12-17T08:20:01Z"
  }
}
```

### 3.2 Upload Biner Evidence (`POST /api/v1/evidence/{clientUuid}/upload`)
- **Content-Type:** `multipart/form-data` (`file` = biner Original Evidence) + header `Idempotency-Key` dan `X-Content-SHA256`.
- **Perilaku Idempotency:** Jika `Idempotency-Key` sama dikirim ulang pasca timeout dan file sudah tersimpan & terverifikasi SHA-256 di Server State Authority, Backend **tidak** membuat duplikasi file/record melainkan mengembalikan `200 OK` dengan `evidence_upload_state: "Synced"` dan `verified_at` asli.
- **Perilaku Checksum Mismatch:** Jika SHA-256 hasil komputasi server ≠ `X-Content-SHA256` ≠ manifest, Backend mencatat kegagalan di `evidence_upload_attempts`, memperbarui `evidence_upload_states.status = "Failed"`, dan mengembalikan `422 Unprocessable Entity` (`error_code: "EVIDENCE_CHECKSUM_MISMATCH"`).

### 3.3 Permintaan Finalisasi & Acknowledgment Resmi Backend (`POST /api/v1/sync/sessions/{clientUuid}/finalize`) `[Recommended]` / `[Pending Decision]` (`TD-11`)
- **Makna Tanggung Jawab:** Mobile meminta finalisasi; **Backend** memverifikasi kelengkapan metadata Session, seluruh Point Results (`BR-111`), seluruh file Evidence pada manifest, dan kecocokan SHA-256.
- **Response `200 OK` (Hanya Jika 100% Lengkap & Terverifikasi):**
```json
{
  "data": {
    "client_uuid": "0195f7c2-9b10-7c21-9b34-61a8e41b2c01",
    "business_status": "Submitted",
    "server_sync_status": "Synced",
    "verified_evidence_count": 1,
    "declared_evidence_count": 1,
    "server_ack_at": "2026-12-17T08:21:14Z"
  },
  "meta": {
    "server_time": "2026-12-17T08:21:14Z"
  }
}
```
- **Response `422` (Jika Masih Ada Evidence Belum `Synced`):** Mengembalikan API response field `server_sync_status: "Pending"` beserta daftar `missing_evidence_uuids` sehingga agregat `Synchronization Status` Session **tidak pernah** dinyatakan `Synced` secara prematur *(sementara `business_status` tetap `Submitted`; `server_ack_at` hanya ditulis pada `sync_receipts` saat `/finalize` sukses `200 OK`)*.

### 3.4 Rekonsiliasi Status Server (`GET /api/v1/sync/sessions/{clientUuid}/status`)
Digunakan Mobile pasca `timeout`, `503`, atau app crash untuk mengetahui status aktual di Server State Authority per Session dan per file Evidence tanpa menebak status dari timeout.

---

## 4. Aturan Perubahan Kontrak API
- Setiap perubahan endpoint, field payload, atau error code wajib diperbarui terlebih dahulu di dokumen ini dan di-review lintas agent (Antigravity + Kilo Code) sebelum diimplementasikan di `aivis-web/` dan `aivis_mobile/`.

# Evidence Storage Architecture — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Desain penyimpanan **Original Evidence immutable**, pemisahan objek **Annotation**, verifikasi integritas **SHA-256**, pengendalian akses privat, serta dukungan sumber media **drone opsional**.

---

## 1. Invariant & Prinsip Utama `[Confirmed]`

1. **Immutability Original Evidence Sejak Pengambilan:** Original Evidence bersifat **immutable sejak pertama kali ditangkap di perangkat lapangan**, dan salinan yang diterima serta diverifikasi di Server juga bersifat **immutable** (*write-once*). Proses verifikasi di server (termasuk pengecekan SHA-256) **tidak pernah** memberi izin untuk memodifikasi, menimpa, mengompresi ulang di tempat, atau menggambar coretan pada file biner asli.
2. **Pemisahan Objek Annotation:** Seluruh markup visual (bounding box, pin, callout, catatan inspector/reviewer, maupun indikasi awal advisory dari AI) disimpan sebagai objek terpisah (rancangan tabel `evidence_annotations`) dengan referensi `evidence_id`.
3. **Dukungan Drone Opsional:** Akuisisi gambar dari drone diperlakukan sebagai sumber opsional — contoh nilai ilustratif `source_type`: `"mobile_camera"`, `"drone"`, `"upload"` (`[Proposed Example — Not Official Enum]`, bukan kapabilitas inti yang wajib ada pada setiap inspeksi).
4. **Privasi Data Klien:** Original Evidence milik klien bersifat privat dan **tidak boleh dikirim ke provider AI gratis** tanpa penilaian privasi formal dan izin yang sesuai (lihat [SECURITY-AND-PRIVACY.md](../04-quality/SECURITY-AND-PRIVACY.md)).

---

## 2. Arsitektur Penyimpanan Privat (`TD-10` — `[Recommended]` / `[Pending Decision]`)

| Lingkungan | Disk Laravel (`aivis-web/config/filesystems.php` `[Verified]`) | Strategi Path & Akses |
| :--- | :--- | :--- |
| **Local Development** | Disk `local` (`storage/app/private`, sudah terkonfigurasi `[Verified]` dan terabaikan oleh `storage/app/private/.gitignore` + root `.gitignore`) | Path deterministik non-predictable: `evidence/{project_id}/{session_client_uuid}/{evidence_client_uuid}.{ext}`; disajikan hanya melalui controller berotorisasi Policy. |
| **Staging / Production** | Disk `s3` (S3-compatible privat: AWS S3 / Cloudflare R2 / MinIO — template driver `s3` sudah tersedia di `filesystems.php` `[Verified]`) | Bucket **private** (blokir akses publik), enkripsi at-rest (SSE), write-once key berdasarkan `evidence_client_uuid`, diakses oleh Staff/Client Portal melalui **short-lived signed URL** setelah validasi Policy & tenant `client_id`. |

---

## 3. Pipeline Pengambilan, Hashing & Upload Evidence (`[Proposed]` / `[Pending Decision]` pada `TD-10`, `TD-11`)

1. **Di AIVIS Field (Local Vault):**
   - Kamera (atau impor foto drone) menyimpan file asli ke direktori privat aplikasi (`path_provider` application support directory) dengan nama `{evidence_client_uuid}.{ext}` — **tidak pernah** disisipkan sebagai base64 ke JSON/SQLite.
   - Mobile segera menghitung **`sha256_checksum`** (64 karakter hex lowercase), ukuran byte (`byte_size`), `mime_type`, dan `captured_at`, lalu mencatatnya pada `local_evidence_records` dan `local_evidence_upload_states = Pending`.
2. **Saat Upload (`POST /api/v1/evidence/{clientUuid}/upload`):**
   - Mobile mengirim file biner multipart beserta header `Idempotency-Key` dan `X-Content-SHA256`.
   - Strategi upload dibungkus di belakang antarmuka `MediaUploadStrategy` sehingga tahap awal memakai multipart langsung ke Laravel (sederhana untuk dev/MVP) dan dapat ditingkatkan ke S3 presigned URL tanpa mengubah domain logic (`[Recommended]`).
3. **Di AIVIS Web Backend (Verifikasi & Immutability):**
   - Validasi otorisasi kepemilikan Session/WO, tipe MIME yang diizinkan (`image/jpeg`, `image/png`, `image/webp` — batas ukuran final mengikuti NFR `BD-02`), dan kecocokan antara `hash_file('sha256', ...)`, header `X-Content-SHA256`, serta `evidence.sha256_checksum` pada manifest.
   - Tulis file ke private vault tanpa opsi overwrite bila object key sudah terverifikasi sebelumnya.
   - Perbarui Server SSOT `evidence_upload_states.status = Synced` dan catat riwayat pada `evidence_upload_attempts`.

---

## 4. Model Pemisahan Original Evidence vs. Annotation `[Confirmed]` / `[Proposed]`

```mermaid
flowchart LR
    Bin["Original Evidence Binary<br/>(Private Vault — Immutable<br/>SHA-256 Verified)"] --- Meta["evidence<br/>(Identitas & Metadata Akuisisi<br/>Immutable)"]
    Meta --- State["evidence_upload_states<br/>(Server SSOT Status Penerimaan)"]
    State --- Att["evidence_upload_attempts<br/>(Riwayat Percobaan Upload)"]
    Meta --- Ann["evidence_annotations<br/>(Overlay Terpisah — contoh author_type [Proposed Example]:<br/>inspector | reviewer | ai_advisory)"]
```

- **Rendering di UI (Web & Mobile — `[Proposed]`):** Aplikasi me-render Original Evidence sebagai lapisan dasar read-only, lalu menggambar overlay vector/JSON dari `evidence_annotations` di atasnya secara non-destruktif (dapat di-toggle per `author_type`; nilai `inspector`, `reviewer`, `ai_advisory` adalah **`[Proposed Example — Not Official Enum]`**).

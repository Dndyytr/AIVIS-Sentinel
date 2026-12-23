# Evidence Storage Architecture — AIVIS Sentinel

> **Revision:** `RECONCILIATION v2.2.1` — metadata-only correction following application of the v2.2 content to the repository on `2026-12-22`. Technical content is unchanged from v2.2.

> **Status Dokumen:** `RECONCILED — APPLIED TO REPOSITORY (2026-12-22)`
>
> **Keputusan Otoritatif:** `ADR-007` (`TD-10`, approved 2026-12-21), dengan batas domain dari `ADR-001`, state model dari `ADR-005`, sinkronisasi/finalisasi dari `ADR-006`, dan acuan database backend kanonis dari `ADR-009` (MySQL `8.4` LTS / InnoDB; menggantikan `ADR-002`).
>
> **Implementation Authorization:** `NOT AUTHORIZED`
> **Verification Status:** `NOT YET VERIFIED`
> **BD-03:** `PARTIAL — not closed`
>
> Dokumen ini merupakan hasil rekonsiliasi dokumentasi yang telah diterapkan pada `docs/02-architecture/EVIDENCE-STORAGE.md` pada `2026-12-22`. Pembaruan ini tidak menyatakan bahwa storage, endpoint, migration, signed URL, atau kontrol keamanan telah diimplementasikan; implementasi tetap memerlukan otorisasi terpisah dan verifikasi.

---

## 1. Invariant & Prinsip Utama `[Approved]`

1. **Original Evidence immutable sejak pengambilan.** File asli yang ditangkap di perangkat lapangan harus dipertahankan tanpa perubahan in-place. Salinan kanonis yang diterima Backend juga bersifat immutable (*write-once*). Pemeriksaan, preview, pan/zoom, anotasi, kompresi tampilan, thumbnail, atau proses lain tidak boleh menimpa atau mengubah binary Original Evidence.
2. **Integritas berbasis SHA-256.** SHA-256 dihitung dari byte file yang sebenarnya. Backend memverifikasi checksum terhadap nilai `sha256_checksum` pada manifest sebelum Evidence dinyatakan valid. Placeholder checksum, checksum dari file turunan, atau checksum yang tidak berasal dari binary persis yang diunggah tidak sah untuk verifikasi.
3. **Penyimpanan privat dan akses terotorisasi.** Original Evidence tidak ditempatkan pada public disk/bucket atau jalur yang dapat diakses langsung tanpa otorisasi. Setiap akses baca harus melalui pemeriksaan autentikasi, Policy, dan tenant/client scope sebelum URL baca sementara diterbitkan.
4. **Annotation adalah objek terpisah.** Markup visual (misalnya bounding box, pin, callout, dan catatan) disimpan sebagai objek terpisah. Annotation tidak pernah mengubah binary Original Evidence.
5. **AI Privacy Firewall — tanpa pengecualian.** Original Evidence klien, data rahasia industri, dan seluruh turunannya (termasuk thumbnail, preview, compression, redaction, crop, transformed image, hasil pemrosesan lain, atau salinan yang dapat merepresentasikan/ditelusuri kembali ke Evidence klien) dilarang dikirim kepada provider/model AI mana pun, gratis maupun berbayar, untuk eksperimen, debugging, evaluasi, atau inferensi produksi. Persetujuan pengguna maupun penilaian privasi tidak memberikan pengecualian; Evidence klien/turunannya tidak boleh direklasifikasi sebagai data internal non-sensitif. Jalur historis `UC-23`, `UC-24`, dan `UC-27` yang mengirim Original Evidence klien ke AI atau menautkan hasil AI ke `evidence_id` klien berstatus `Not Applicable` / Dilarang. Evaluasi AI hanya memakai data sintetis, data publik sesuai terms, atau dataset non-sensitif yang disetujui secara eksplisit dan terisolasi tanpa relasi ke `evidence_id` klien. AI tetap advisory-only: tidak mengonfirmasi `Finding`, tidak menetapkan/mengubah severity resmi, tidak menyatakan asset fitness, dan tidak memengaruhi `Finding` produksi.
6. **Drone opsional.** Akuisisi menggunakan drone bukan kapabilitas wajib. Contoh `source_type` seperti `mobile_camera`, `drone`, atau `upload` tetap contoh ilustratif, bukan enum resmi.

## 2. Batas Domain dan Otoritas Penyimpanan

### 2.1 AIVIS Field — Local Evidence Vault

- Binary Original Evidence disimpan pada direktori privat aplikasi di perangkat (application support/private storage), bukan pada public/shared storage.
- Nama file lokal dapat menggunakan `{evidence_client_uuid}.{ext}`. Jika pola direktori bertingkat dipakai (`evidence/{project_id}/{session_client_uuid}/{evidence_client_uuid}.{ext}`), pola tersebut hanya tata letak object/path dan bukan mekanisme otorisasi.
- `evidence_client_uuid` pada alur/manifest dan `client_uuid` pada entitas `evidence` harus merujuk identitas Evidence yang sama apabila itulah pemetaan pada kontrak API/Data Dictionary aktif. Jangan membuat UUID Evidence kedua; nama field kanonis tetap harus mengikuti SSOT aktif.
- File binary tidak disisipkan sebagai base64 ke JSON maupun SQLite/Drift. Database lokal hanya menyimpan metadata, identitas, checksum, dan referensi/path file lokal yang diperlukan.
- Aplikasi menghitung `sha256_checksum`, `byte_size`, `mime_type`, dan `captured_at` dari file asli saat pengambilan/impor.
- Status sinkronisasi lokal mengikuti definisi `MOBILE-OFFLINE-SYNC.md`: `Local Only` ketika data masih tersimpan lokal dan belum masuk antrean outbox; `Pending` setelah data siap dikirim dan telah masuk `local_sync_outbox_jobs`; `Syncing` merupakan aktivitas pengiriman lokal. Jangan menetapkan `Pending` otomatis hanya karena file baru diambil. Skema fisik/local implementation tetap belum dinyatakan selesai.
- File lokal tetap dipertahankan secara non-destruktif ketika sinkronisasi gagal atau terjadi konflik. Penghapusan akibat konflik tidak boleh dilakukan otomatis.

### 2.2 AIVIS Web — Server Private Evidence Vault

| Lingkungan | Arah penyimpanan | Batas akses |
|---|---|---|
| Local development | Laravel private `local` disk (`storage/app/private`; keberadaan konfigurasi disk dan ignore rules ditandai `[Verified]` pada salinan sumber yang ditinjau) | Tidak diekspos melalui public symlink. Akses baca hanya melalui controller/Policy yang memeriksa hak akses dan tenant scope. Path contoh: `evidence/{project_id}/{session_client_uuid}/{evidence_client_uuid}.{ext}`; path deterministik bukan pengganti authorization. |
| Staging / production | Private S3-compatible object storage. Template disk `s3` pada `filesystems.php` ditandai `[Verified]` pada salinan sumber; AWS S3, Cloudflare R2, dan MinIO hanya contoh kandidat | Bucket/object tidak public. Akses Staff/Client Portal hanya sesuai Policy dan tenant scope; operasi baca/tulis menggunakan signed URL terbatas pada objek dan operasi yang dimaksud. Provider/hosting produksi tetap terbuka pada `DD-07`. |

- Original Evidence kanonis menggunakan object key privat yang unik dan terkait dengan `evidence_client_uuid`.
- Backend tidak menimpa objek kanonis yang sudah lolos verifikasi.
- Penetapan provider S3-compatible, konfigurasi deployment final, credential, bucket, dan kontrol operasional produksi tetap bergantung pada `DD-07`; dokumen ini tidak memilih provider produksi.
- Binary Original Evidence dan metadata akuisisi immutable. Status upload yang berubah ditempatkan pada sumber status terpisah, bukan dengan mengubah metadata asli di tabel `evidence`.

### 2.3 Signed URL Access Policy `[Approved — ADR-007]`

| Operasi | Masa berlaku maksimum | Ketentuan |
|---|---:|---|
| Signed `GET` | `5 menit` | Hanya untuk membaca objek Evidence yang telah lolos autentikasi, Policy, dan tenant/client scope. URL dibatasi pada objek terkait. |
| Signed `PUT` | `15 menit` | Hanya untuk mengunggah binary ke unique private staging object untuk attempt terkait. URL tidak berlaku sebagai bukti bahwa file telah diverifikasi atau berstatus `Synced`. |

- Signed URL diperlakukan sebagai kapabilitas akses sementara yang sensitif: jangan menulis URL utuh ke application log, audit log, analytics, atau pesan error, dan jangan meneruskannya ke provider/model AI mana pun.
- Endpoint penerbitan URL harus memeriksa identitas pengguna/perangkat, kepemilikan Session/Work Order, tenant `client_id`, dan status Evidence sebelum menerbitkan URL.
- URL dibatasi pada objek dan operasi yang dimaksud. URL yang kedaluwarsa harus diganti melalui alur otorisasi yang sama; keberadaan URL lama tidak boleh memperpanjang akses.

## 3. Kebijakan File Original Evidence VS1 `[Approved — ADR-007]`

| Properti | Ketentuan VS1 |
|---|---|
| Ukuran maksimum | `25 MB` per file |
| Format yang diizinkan | JPEG (`.jpg`, `.jpeg`, `image/jpeg`) dan PNG (`.png`, `image/png`) saja |
| Format yang tidak diizinkan | WebP (`image/webp`) dan format lain di luar JPEG/PNG |
| Validasi | Pemeriksaan ekstensi, MIME, magic bytes/file signature, ukuran, dan SHA-256 dari binary aktual |
| Checksum | `sha256_checksum` 64 karakter hex lowercase pada manifest; nilai wajib berasal dari binary yang tepat |
| PDF | Bukan bagian dari Original Evidence upload policy VS1; dokumen PDF pendukung memerlukan kebijakan terpisah |

**Catatan penting:**
- `image/webp` tidak termasuk whitelist VS1.
- Header `X-Content-SHA256` dan alur multipart langsung pada endpoint `POST /api/v1/evidence/{clientUuid}/upload` adalah desain lama dan tidak digunakan dalam kontrak upload yang disetujui.
- Format PDF komersial/pendukung tidak boleh diselipkan ke pipeline Original Evidence. Untuk Commercial Readiness VS1, `DP-02` menetapkan metadata dan referensi saja; upload dokumen komersial/PDF ditunda sampai kebijakan terpisah disetujui.

## 4. Pipeline Upload, Verifikasi, dan Promosi

### 4.1 Pengambilan dan Manifest di AIVIS Field

1. Kamera atau impor media menyimpan binary asli ke Local Evidence Vault.
2. AIVIS Field membuat identitas Evidence yang dipakai konsisten oleh manifest dan entitas Evidence, lalu menghitung checksum serta metadata akuisisi dari binary aktual.
3. Metadata Evidence disertakan dalam manifest sinkronisasi Session. Binary tidak dikirim sebagai base64 di payload JSON.
4. AIVIS Field mencatat status lokal secara terpisah dari Business Status Inspection Session dan mengikuti semantik `Local Only` / `Pending` / `Syncing` pada `MOBILE-OFFLINE-SYNC.md`.

### 4.2 Penerimaan Manifest oleh Backend

- Mobile mengirim metadata Session, Point Results, serta daftar Evidence melalui kontrak sinkronisasi yang berlaku (`POST /api/v1/sync/sessions`).
- Backend memvalidasi struktur manifest, relasi Session/Work Order, identitas Evidence, dan aturan bisnis terkait.
- Penerimaan manifest bukan bukti bahwa binary telah diunggah atau diverifikasi. Status Session bisnis `Submitted` tetap terpisah dari status sinkronisasi.

### 4.3 Otorisasi Upload Binary

Endpoint: `POST /api/v1/evidence/{clientUuid}/upload`

- Request tidak memiliki body file. Request menggunakan autentikasi Bearer dan `Idempotency-Key` sesuai kebijakan idempotency `ADR-006`; retry untuk operasi/manifest yang sama harus mempertahankan key dan fingerprint yang sama. Jangan mengasumsikan format UUID-v4 untuk endpoint ini kecuali diwajibkan secara eksplisit oleh kontrak endpoint; persyaratan UUID-v4 yang dinyatakan khusus untuk `/finalize` tidak boleh diperluas tanpa dasar.
- Backend mengambil metadata Evidence dari manifest yang sudah diterima, termasuk UUID, MIME, ukuran, `sha256_checksum`, dan relasi Session/Work Order.
- Pengulangan permintaan untuk identitas Evidence dan manifest yang sama harus idempoten: tidak membuat Evidence atau objek kanonis duplikat. Jika Evidence sudah `Synced`, Backend tidak menerbitkan URL upload baru.
- Jika masih memenuhi syarat upload, Backend mengembalikan `200 OK` dengan signed `PUT` URL berumur `15 menit` menuju **unique private staging object** untuk attempt tersebut.
- `POST` ini hanya mengotorisasi/memulai proses upload; responsnya bukan konfirmasi penerimaan binary, bukan verifikasi checksum, dan bukan status `Synced`.

### 4.4 Transfer Binary ke Private Staging

1. Mobile mengirim binary aktual menggunakan HTTP `PUT` ke signed URL yang diterbitkan Backend.
2. Objek masuk ke private staging yang unik untuk attempt tersebut, bukan langsung ke lokasi kanonis Original Evidence.
3. Keberhasilan HTTP `PUT` hanya menunjukkan transfer ke staging berhasil pada lapisan transport; status final tetap menunggu verifikasi Backend.
4. Staging object tidak dapat diakses publik dan tidak menjadi objek Evidence kanonis sebelum lolos proses verifikasi.

### 4.5 Final Verification, Atomic Promotion, dan First-Valid-Write-Wins

**Final verification seluruh Original Evidence merupakan bagian dari `POST /api/v1/sync/sessions/{clientUuid}/finalize` (`ADR-006`/`ADR-007`), bukan endpoint konfirmasi upload terpisah.** Otorisasi upload dan keberhasilan HTTP `PUT` hanya menempatkan binary pada private staging; keduanya tidak menjadikan Evidence `Synced`.

Pada tahap finalisasi, Backend memverifikasi setiap objek staging yang dirujuk manifest:

- objek staging benar-benar tersedia dan dapat dibaca;
- ukuran aktual tidak melebihi `25 MB`;
- ekstensi dan MIME sesuai whitelist JPEG/PNG;
- magic bytes/file signature sesuai dengan format yang dinyatakan;
- SHA-256 yang dihitung dari binary staging sama dengan `sha256_checksum` pada manifest; dan
- Evidence belum memiliki hasil `Synced` yang efektif.

Hanya setelah validasi storage berhasil, Backend melakukan **atomic promotion** dari unique private staging object ke lokasi Original Evidence kanonis dengan prinsip **first-valid-write-wins**. Promosi harus dilindungi oleh mekanisme locking/concurrency control sehingga upload paralel untuk `client_uuid` yang sama tidak menimpa objek kanonis atau menghasilkan duplikat.

> **Batas klaim atomicity:** `atomic promotion` di sini merujuk pada perlindungan promosi objek Evidence kanonis (*first-valid-write-wins*). Ini tidak otomatis berarti promosi beberapa objek storage dan commit database merupakan satu transaksi atomik lintas sistem. Mekanisme recovery untuk partial promotion, race, atau kegagalan transaksi database tetap harus ditetapkan dan diuji pada desain implementasi yang mengikuti `ADR-006` dan `ADR-009`.

- Upload ulang dengan hash identik diperlakukan idempoten dan tidak membuat objek kanonis/record Evidence duplikat.
- Upload dengan hash berbeda untuk identitas Evidence yang sama ditolak sebagai kegagalan integritas; objek kanonis yang sudah diterima tidak ditimpa.
- Proses promosi/verifikasi tidak boleh mengubah isi binary asli.
- Pemeriksaan dan operasi storage dilakukan di luar transaksi database yang panjang. Setelah seluruh objek, manifest, dan Point Results lolos, Backend menjalankan transaksi database singkat serta aturan locking/finalization `ADR-006` yang diselaraskan dengan database kanonis `ADR-009` (MySQL `8.4` LTS / InnoDB) untuk menghasilkan satu official `sync_receipt`.
- Jika validasi satu atau lebih Evidence gagal, Evidence terkait menjadi `Failed` dan masuk private quarantine; finalisasi tidak menghasilkan `sync_receipt`.

**Kontrak `/finalize` yang harus dipertahankan:** `POST /api/v1/sync/sessions/{clientUuid}/finalize` tanpa request body, menggunakan Bearer PAT, dan mewajibkan `Idempotency-Key` UUID-v4. `422 SESSION_FINALIZATION_NOT_READY` bersifat non-terminal; retry menggunakan key yang sama dan Backend mengevaluasi ulang kondisi terbaru. Replay atas finalisasi yang telah sukses harus mengembalikan acknowledgment/receipt yang sama, bukan membuat `sync_receipts` kedua. Mekanisme locking, recheck, transaksi singkat, dan bounded retry mengikuti `ADR-006` sebagaimana diselaraskan dengan `ADR-009` (MySQL `8.4` LTS / InnoDB).

### 4.6 Kegagalan Verifikasi dan Pembersihan

| Kondisi | Penanganan |
|---|---|
| Ekstensi/MIME/magic bytes/ukuran tidak valid | Verifikasi gagal; status per-file menjadi `Failed`; attempt dicatat; objek masuk private quarantine. |
| SHA-256 tidak cocok dengan manifest | Verifikasi gagal; status per-file menjadi `Failed`; attempt dicatat; objek masuk private quarantine. |
| Signed PUT URL kedaluwarsa | URL lama tidak dapat dipakai kembali. Otorisasi URL baru harus mengikuti kontrak `API-CONTRACT.md` dan idempotency `ADR-006`; dokumen ini tidak menetapkan pembuatan key baru atau mekanisme renewal tersendiri. |
| Staging object orphan setelah URL kedaluwarsa | Dibersihkan setelah `24 jam` pasca URL expired. |
| Binary gagal verifikasi | Private quarantine dengan batas maksimum `7 hari`. |

- Riwayat attempt yang diterima Backend dicatat pada `evidence_upload_attempts`.
- Tidak ada endpoint konfirmasi upload tambahan dalam VS1. Finalisasi Session (`POST /api/v1/sync/sessions/{clientUuid}/finalize`) menjadi jalur verifikasi kelengkapan seluruh manifest dan official acknowledgment.
- Retensi/arsip jangka panjang metadata Evidence, audit, dan metadata kegagalan di luar batas operasional yang ditetapkan ADR-007 tetap tunduk pada `DD-06`; dokumen ini tidak menetapkan kebijakan retensi baru.
- `atomic promotion` adalah persyaratan integritas untuk promosi objek kanonis per Evidence; istilah tersebut **tidak** menyatakan bahwa object storage dan transaksi database MySQL membentuk satu distributed transaction. Pemulihan bila terjadi partial promotion, race, atau kegagalan transaksi database harus ditetapkan dan diuji pada rancangan implementasi tanpa mengurangi prinsip first-valid-write-wins.

## 5. Pemisahan Evidence, Upload State, dan Session Acknowledgment

| Entitas / status | Tanggung jawab dan aturan |
|---|---|
| `evidence` | Menyimpan identitas file, relasi domain, metadata akuisisi, private storage reference, dan `sha256_checksum`. Binary serta metadata asli tidak digunakan untuk menyimpan state upload yang berubah. |
| `evidence_upload_states` | Server SSOT tunggal untuk status penerimaan per-file. Status persisten: `Pending`, `Synced`, `Failed`, `Conflict`. `Syncing` bersifat transien di Backend sesuai `ADR-005`, bukan status persisten. `Local Only` hanya berlaku di Mobile. |
| `evidence_upload_attempts` | Riwayat percobaan upload yang benar-benar diterima Backend. Rincian schema fisik mengikuti keputusan teknis dan belum dianggap sudah dimigrasikan. |
| `sync_receipts` | Satu-satunya official Backend acknowledgment agregat Session dari `/finalize`; strict `1:1` terhadap Inspection Session sesuai `ADR-006`. |
| Mobile local sync state | Otoritas lokal AIVIS Field. Mobile tidak boleh menafsirkan URL terbit, HTTP PUT sukses, timeout, atau HTTP 5xx sebagai official `Synced`. |

**Aturan acknowledgment:**

- `POST /api/v1/evidence/{clientUuid}/upload` hanya menerbitkan signed `PUT` URL.
- Keberhasilan transfer ke staging tidak sama dengan status per-file `Synced`.
- `/finalize` memeriksa metadata Session, seluruh Point Results, seluruh Evidence dalam manifest, keberadaan objek, ukuran, MIME, magic bytes, dan SHA-256. Finalisasi sukses menghasilkan official receipt dan acknowledgment `Synced`.
- Mobile baru memperbarui agregat Synchronization Status Session menjadi `Synced` setelah menerima official acknowledgment `/finalize`. Business Status Inspection Session tetap `Submitted` dan tidak diubah akibat kegagalan sinkronisasi.

## 6. Manual Annotation Policy `[Approved — ADR-007]`

1. **Pemisahan data.** `evidence_annotations` adalah objek terpisah yang merujuk Original Evidence melalui `evidence_id`; tidak pernah mengubah binary atau checksum Original Evidence.
2. **Cakupan fase.** Manual Annotation oleh Technical Reviewer tersedia pada Web Phase 4. Manual Annotation Controls pada Mobile ditunda ke **Post-VS1** dan tidak termasuk integrasi Mobile VS1.
3. **Immutability setelah simpan.** Annotation yang sudah disimpan bersifat immutable. Koreksi dilakukan dengan membuat Annotation baru. Draft yang belum disimpan boleh diedit atau dibatalkan. Penghapusan permanen tidak menjadi operasi normal.
4. **Internal Only.** Client tidak memiliki akses langsung ke objek Annotation internal Inspector/Technical Reviewer. Informasi yang disetujui untuk Client disampaikan melalui keluaran/laporan resmi sesuai otorisasi terpisah.
5. **Identitas.** Setiap Annotation memerlukan `client_uuid` yang wajib dan unik. Web membuat UUID sebelum Annotation disimpan; Mobile kelak membuat UUID secara offline pasca-VS1. Retry atas operasi Annotation yang sama harus menggunakan UUID yang sama agar tidak membuat duplikat; Backend tetap dapat memakai internal primary key. Contoh `author_type` seperti `inspector` atau `reviewer` hanya ilustrasi, bukan enum resmi sebelum diputuskan melalui sumber domain/RBAC yang berwenang (`OQ-07` / `BD-02`).
6. **Sinkronisasi Mobile.** Sinkronisasi Annotation Mobile pasca-VS1 merupakan alur tersendiri di luar `/finalize`; endpoint, payload, retry, dan kontrak teknisnya belum ditetapkan di dokumen ini.
7. **Tidak memengaruhi finalisasi Session.** Kegagalan sinkronisasi Annotation pasca-VS1 tidak membatalkan atau membalikkan finalisasi Session yang sudah berhasil dan tidak mengubah lifecycle Original Evidence.

## 7. AI Advisory Annotation dan Isolated Evaluation Domain

Diagram berikut menunjukkan **pemisahan konseptual** antara Original Evidence klien, metadata/status upload, Annotation manual, dan evaluasi AI. Diagram ini bukan ERD fisik final dan tidak mengklaim migration, model, atau isolasi fisik telah diterapkan.

```mermaid
flowchart LR
    Original["Original Evidence Binary Klien\nPrivate Vault — Immutable\nSHA-256 Verified"] --- Evidence["evidence Klien\nIdentitas & Metadata Akuisisi\nImmutable — Dilarang ke AI"]
    Evidence --> UploadState["evidence_upload_states\nServer SSOT Status Penerimaan"]
    UploadState --> Attempts["evidence_upload_attempts\nRiwayat Percobaan Upload"]
    Evidence --> Manual["evidence_annotations\nObjek Annotation Manual Terpisah\nInternal Only"]
    Fixture["Dataset Evaluasi Terisolasi\nSintetis / Publik Sesuai Terms /\nDataset Non-Sensitif yang Diizinkan\nNol Relasi ke evidence_id Klien"] --> AIAnnotation["AI Advisory Annotation\nHanya Evaluasi Terisolasi\nBukan Analisis Evidence Klien"]
```

- **Rendering di UI (Web & Mobile — `[Proposed]`):**
  - **Original Evidence Klien:** selalu dirender sebagai lapisan dasar *read-only*. Annotation manual Inspector/Technical Reviewer, ketika tersedia sesuai fase dan otorisasi, ditampilkan sebagai overlay non-destruktif (misalnya vector/JSON) yang terpisah dari binary Original Evidence.
  - **AI Advisory Annotation:** hanya berlaku untuk fixture/dataset evaluasi yang terisolasi. Annotation ini tidak boleh ditampilkan sebagai overlay maupun hasil analisis atas Original Evidence klien. Contoh `author_type` seperti `inspector`, `reviewer`, atau `ai_advisory` bukan enum resmi sampai diputuskan melalui sumber domain/RBAC yang berwenang (`OQ-07` / `BD-02`).

- AI Advisory Annotation tidak boleh memiliki `evidence_id` yang merujuk Original Evidence klien dan tidak boleh ditulis sebagai Annotation klien.
- Evaluasi AI hanya menggunakan fixture/dataset sintetis, publik sesuai terms, atau non-sensitif yang secara eksplisit diizinkan melalui Privacy Gate fail-closed dan terisolasi.
- AI Advisory Annotation dari fixture uji tidak ditampilkan sebagai overlay atau hasil analisis pada Client Evidence dan tidak memengaruhi `Finding` produksi.
- Batas pemisahan logis domain evaluasi AI harus dipertahankan. Bentuk isolasi fisik (database, schema, storage, atau mekanisme lainnya) masih memerlukan keputusan tersendiri dan tidak boleh diklaim telah diterapkan.
- Status Evidence `Synced` hanya berarti sinkronisasi Evidence berhasil; status tersebut bukan pemicu maupun izin mengirim Evidence klien ke AI.

## 8. Hal yang Tetap Terbuka

| ID / Area | Status dan batas |
|---|---|
| `DD-07` — deployment S3-compatible | Provider/hosting produksi, konfigurasi bucket, credential, dan kesiapan deployment belum diverifikasi. |
| Signed URL renewal / idempotency | Kontrak renewal setelah URL expired harus konsisten dengan replay `Idempotency-Key` pada `ADR-006`/`API-CONTRACT.md`. Jangan mengasumsikan key baru, reset idempotency, atau penerbitan URL berbeda bila belum didefinisikan oleh kontrak aktif. |
| Storage promotion recovery | Strategi pemulihan partial promotion / kegagalan DB transaction / race lintas object storage dan MySQL perlu dirinci pada desain implementasi dan diuji; dokumen ini tidak mengklaim distributed atomicity. |
| `DD-06` — retention/archival | Retensi jangka panjang, archival, dan metadata kegagalan di luar batas cleanup ADR-007 belum ditetapkan. |
| `OQ-07` / `BD-02` — RBAC | Pemetaan Role Enum/sub-role dan enum resmi `author_type` belum final. |
| Evidence identifier naming | Pastikan `evidence_client_uuid` yang muncul pada alur/manifest dan `evidence.client_uuid` pada model data menunjuk identitas Evidence yang sama; jangan memperkenalkan identifier kedua. Nama field final harus mengikuti kontrak API dan Data Dictionary aktif. |
| Mobile Annotation pasca-VS1 | Endpoint, payload, retry, dan sync contract belum ditetapkan. |
| Physical schema/migrations | Skema fisik final, migration, model, dan policy runtime belum dianggap diimplementasikan atau diverifikasi. |
| Runtime verification | Pengujian private storage, signed URL, tenant isolation, staging, atomic promotion, cleanup, quarantine, dan concurrency belum dilakukan dalam dokumen ini. |
| Commercial PDF | Bukan bagian dari Evidence Storage VS1; `DP-02` menetapkan metadata/reference-only untuk Commercial Readiness awal. Upload PDF menunggu kebijakan terpisah. |

## 9. Verification Checklist (Untuk Tahap Implementasi Setelah Otorisasi)

Checklist ini adalah kriteria pengujian yang diusulkan untuk digunakan setelah implementasi memperoleh otorisasi. Checklist ini **bukan** klaim pengujian telah dijalankan.

- [ ] Original Evidence disimpan ke private local vault di Mobile dan private storage di Backend.
- [ ] Tidak ada route, symlink, bucket, atau object ACL publik untuk Original Evidence.
- [ ] Signed `GET` hanya diterbitkan setelah auth, Policy, dan tenant validation; TTL `5 menit`.
- [ ] Signed `PUT` hanya diterbitkan untuk manifest Evidence yang sah; TTL `15 menit`.
- [ ] Endpoint `POST /evidence/{clientUuid}/upload` tidak menerima multipart/body file dan tidak menyatakan `Synced`.
- [ ] File `>25 MB`, WebP, MIME palsu, ekstensi palsu, dan magic bytes yang tidak cocok ditolak.
- [ ] SHA-256 server dihitung dari binary staging aktual dan dibandingkan dengan manifest.
- [ ] `first-valid-write-wins` teruji pada upload paralel; hash identik idempoten dan hash berbeda tidak menimpa objek kanonis.
- [ ] Signed URL, token, dan secret tidak muncul utuh dalam log.
- [ ] Staging orphan dibersihkan `24 jam` setelah URL expired.
- [ ] Binary gagal verifikasi ditempatkan di private quarantine dengan batas maksimum `7 hari`.
- [ ] `/finalize` menjadi satu-satunya official aggregate Session acknowledgment; endpoint tanpa body, Bearer PAT, `Idempotency-Key` UUID-v4; `422 SESSION_FINALIZATION_NOT_READY` non-terminal dan retry memakai key yang sama; gagal finalisasi tidak membuat `sync_receipts`.
- [ ] Mobile tidak menyatakan `Synced` sebelum menerima official acknowledgment `/finalize`.
- [ ] Policy tenant/client isolation diuji untuk baca, URL signing, upload, dan download.
- [ ] Manual Annotation tidak mengubah checksum/binary Original Evidence dan tidak dapat diakses langsung oleh Client.
- [ ] Privacy test memastikan tidak ada jalur yang mengirim Original Evidence klien atau turunannya kepada provider/model AI.

## 10. Referensi SSOT

- `docs/07-decisions/ADR-001-kilo-gateway-free-router-policy.md` — AI privacy boundary atas Original Evidence klien.
- `docs/07-decisions/ADR-005-backend-transient-syncing-state.md` — status `Syncing` transien Backend.
- `docs/07-decisions/ADR-006-offline-sync-finalization-and-conflict-recovery.md` — outbox, idempotency, `/finalize`, official acknowledgment, dan conflict recovery.
- `docs/07-decisions/ADR-007-evidence-storage-signed-upload-and-annotation-policy.md` — TD-10, private storage, signed URL, file policy, staging/promotion, cleanup/quarantine, dan annotation policy.
- `docs/07-decisions/ADR-009-canonical-backend-database-mysql-8-4-lts.md` — database backend kanonis MySQL `8.4` LTS / InnoDB; supersedes `ADR-002`.
- `docs/02-architecture/API-CONTRACT.md` — kontrak manifest, endpoint signing/upload, dan `/finalize`.
- `docs/02-architecture/DATABASE-DESIGN.md` dan `DATA-DICTIONARY.md` — pemisahan `evidence`, upload state, attempt, dan annotation.
- `docs/02-architecture/MOBILE-OFFLINE-SYNC.md` — Local State Authority vs Server State Authority dan sinkronisasi Mobile.
- `docs/04-quality/SECURITY-AND-PRIVACY.md` — perlindungan Evidence dan akses privat.
- `docs/99-project-control/OPEN-QUESTIONS.md` — `DD-06`, `DD-07`, `OQ-07`, dan gate yang masih terbuka.

---

**End of EVIDENCE-STORAGE reconciliation v2.2.1 (metadata-only correction).** Penerapan v2.2.1 hanya menyelaraskan metadata/status dokumen setelah v2.2 diterapkan. Tidak ada source code, migration, database, dependency, `.env`, konfigurasi runtime, atau storage object yang diubah.

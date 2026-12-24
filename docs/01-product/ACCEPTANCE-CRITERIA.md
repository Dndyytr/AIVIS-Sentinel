# Acceptance Criteria — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Kriteria penerimaan terukur (Given/When/Then) untuk **Vertical Slice 1 (`[Proposed]`)** dan modul-modul lanjutan (`Phase 4` s.d. `Phase 7`).
> **Catatan Klasifikasi & Penamaan Identifier:**
> - Vertical Slice 1 adalah strategi implementasi yang diusulkan (`[Proposed]`), bukan requirement bisnis resmi.
> - Identifier **`AC-VS1-01` sampai `AC-VS1-07`** di bawah ini merupakan **identifier referensi internal dokumentasi** untuk kriteria usulan Vertical Slice 1 — **bukan ID `FR`, `UC`, atau `BR` resmi**.
> - Seluruh kriteria Vertical Slice 1 berstatus **`[Proposed]`** serta mematuhi `BR-111`..`BR-114` dan 11 invariant kanonis (`INV-01`..`INV-11`) tanpa bypass.
> - Mekanisme teknis yang direferensikan (`Drift/SQLite`, `Idempotency-Key`, `/finalize`, `sync_receipts`, `evidence_upload_states`): **`TD-10` ([ADR-010](../07-decisions/ADR-010-local-evidence-storage-domain-separation-and-device-audit-recovery.md), *partially superseding* [ADR-007](../07-decisions/ADR-007-evidence-storage-signed-upload-and-annotation-policy.md) untuk coursework scope) dan `TD-11` ([ADR-006](../07-decisions/ADR-006-offline-sync-finalization-and-conflict-recovery.md)) telah `Approved`** (`Implementation Not Authorized`, `Not Yet Verified`); **`TD-07`–`TD-09`** tetap **`Recommended / Pending Decision`** (`Approved for Forward Baseline`).

---

## 1. Proposed Acceptance Criteria — Vertical Slice 1 (`[Proposed]` — Phase 3)

### AC-VS1-01 — Commercial Readiness Enforcement (Positif & Negatif) `[Proposed]`
- **Given** test fixture / seed data sah menyediakan Client, Inspection Request `Qualified`, Quotation `Accepted`, dan Commercial Readiness `Verified` *(UI penuh Request & Quotation tetap dijadwalkan pada Phase 6; metadata-only tanpa PO/DP/SPK wajib baku — `DP-01`/`DP-02`)*,
- **When** Staff menjalankan pembuatan Inspection Project melalui validasi bisnis sesungguhnya (tanpa bypass flag, skip validation, maupun mock approval),
- **Then** Project berhasil dibuat (`1:1` dengan `Quotation` — `DP-04`), status `Verified` terkait terkunci (`DP-06`), dan tercatat pada Audit Trail.
- **Negative Case 1 — `INV-02` Enforcement:** **Given** Quotation belum `Accepted` **atau** Commercial Readiness berstatus `Pending Verification` (termasuk setelah attempt `Need Information` — `DP-05`), **When** Staff mencoba membuat Project, **Then** sistem menolak secara server-side *(kode HTTP final mengikuti kontrak API yang diratifikasi)* dan tidak membuat baris `projects`.
- **Negative Case 2 — `1:1` Cardinality (`DP-04`):** **Given** sebuah Project sudah ada untuk suatu Quotation, **When** Staff mencoba membuat Project kedua untuk Quotation yang sama, **Then** sistem menolak secara server-side *(kode HTTP final mengikuti kontrak API yang diratifikasi)*, Project dan Quotation yang sudah ada tetap tidak berubah, dan tidak ada baris `projects` duplikat.
- **Negative Case 3 — `SoD #2` (`DP-07b`):** **Given** aktor adalah pembuat awal Quotation **atau** pengguna mana pun yang pernah mengedit/merevisi Quotation yang sama tersebut, **When** aktor tersebut mencoba menjalankan Commercial Readiness Verification untuk Quotation yang sama, **Then** sistem menolak aksi verifikasi secara server-side *(kode HTTP final mengikuti kontrak API yang diratifikasi)* dan tidak membuat maupun mengubah hasil verifikasi sukses. *(Larangan ini hanya berlaku pada aksi verifikasi; tidak menyiratkan larangan bagi aktor tersebut untuk membuat Project setelah verifikasi sah diselesaikan oleh pengguna lain yang berwenang.)*

### AC-VS1-02 — Authorization & Client Data Isolation `[Proposed]`
- **Given** terdapat dua organisasi Client berbeda (`Client A`, `Client B`) serta dua Field Inspector berbeda (`Inspector 1`, `Inspector 2`),
- **When** `Client A` meminta data milik `Client B`, atau `Inspector 1` meminta Work Order milik `Inspector 2`,
- **Then** sistem menolak akses (`403`/`404`) sesuai RBAC Policy dan tenant scoping `client_id`.

### AC-VS1-03 — Enforcement `BR-111` Sebelum Submit Session `[Proposed]`
- **Given** Field Inspector menjalankan Inspection Session (`In Progress`) dengan minimal 1 required Inspection Point tanpa valid `result_outcome` (atau `Normal`/`Finding` tanpa `result_value`, atau `Not Accessible`/`Not Applicable` tanpa `exception_status` + `exception_reason`),
- **When** Inspector mencoba submit secara lokal di AIVIS Field atau mengirim langsung ke `POST /api/v1/sync/sessions`,
- **Then** baik Mobile maupun Backend menolak submit (`422`) dan mempertahankan status `In Progress`. *(Wire `result_outcome`: Verbatim Title Case; vocabulary `exception_status` sudah diratifikasi pada `Stage A3 Group D` [`v1.31`]: `Pending Review`, `Accepted`, `Rejected`, `Resolved` — terpisah dari `result_outcome` & `exception_reason`, tanpa mengubah `result_outcome` otomatis; urutan transisi, guard, aktor per transisi, & terminal state tetap terbuka di `OQ-06`/`BD-02`, serta tipe fisik DB tetap terbuka di `BD-03`.)*

### AC-VS1-04 — Offline Persistence & Pemisahan Session Status vs. Sync Status `[Proposed]`
- **Given** Field Inspector menyelesaikan seluruh required Inspection Points (`BR-111` terpenuhi) dan menangkap Original Evidence saat perangkat dalam mode pesawat,
- **When** Inspector menekan Submit dan aplikasi di-restart saat tetap offline,
- **Then** data dan file Evidence tetap utuh di Local State Authority (Drift/SQLite + private vault), `Inspection Session Status = Submitted`, `local_sync_status = Pending` (*Local Submitted*), dan UI **tidak** menampilkan status `Synced`.

### AC-VS1-05 — Partial Evidence Upload, Timeout Safety & Idempotent Retry `[Proposed]`
- **Given** Session memiliki 3 Evidence (`E1`, `E2`, `E3`); `E1` berhasil terunggah (`Synced`), lalu upload `E2` mengalami `Timeout / 503`,
- **When** kegagalan terjadi dan konektivitas pulih kembali,
- **Then**:
  1. `Inspection Session Status` tetap `Submitted` (tidak kembali ke `In Progress`);
  2. Mobile tidak menyimpulkan status Server untuk `E2` hanya dari timeout dan tidak menandai agregat Session sebagai `Synced`;
  3. Mobile merekonsiliasi via `GET /api/v1/sync/sessions/{clientUuid}/status` atau melakukan retry selektif hanya untuk file yang belum `Synced` menggunakan `Idempotency-Key` yang sama;
  4. Backend menjamin retry idempoten tidak menciptakan duplikasi record atau file.

### AC-VS1-06 — Backend Official Acknowledgment (`/finalize`) & Hybrid Conflict Handling `[Proposed]` (`ADR-006`)
- **Given** metadata Session (`201 Created` + `Location` saat baru; `200 OK` replay identik), seluruh Point Results, dan seluruh file Evidence manifest (JPEG/PNG `<= 25 MB` [byte `MB` vs `MiB` `OPEN` `ES-OPEN-02`] via direct multipart upload ke private local staging `ADR-010` — route `OPEN` `ES-OPEN-05`) terverifikasi SHA-256 di Server State Authority,
- **When** Mobile memanggil `POST /api/v1/sync/sessions/{clientUuid}/finalize` (tanpa body, `Idempotency-Key` UUID-v4),
- **Then** Backend (MySQL `8.4` LTS InnoDB row-level lock `REPEATABLE READ` + bounded retry maks. `3`, cek storage di luar txn panjang, `UNIQUE sync_receipts.inspection_session_id` strict `1:1`) menulis `sync_receipts` & unified `audit_logs` secara atomik (`BR-114`), auto-membuat maks. `1` draft `preliminary_finding` per `result_outcome = Finding` (tanpa duplikat replay), serta mengembalikan `200 OK` dengan `sync_receipt_id`, `server_sync_status: "Synced"`, & `server_ack_at`. Gagal sebelum lengkap → `422 SESSION_FINALIZATION_NOT_READY` (non-terminal; retry key sama dievaluasi ulang).
- **Conflict Case (`ADR-006` Option D):** Session server `Synced` dengan payload identik → successful reconciliation (`Resolved / Server Acknowledged` lokal, bukan `409`). Payload berbeda / WO batal / WO dialihkan → HTTP `409` (`meta.reconciliation_required: true`), retry otomatis berhenti, Original Evidence dikarantina lokal (non-destruktif), dan butuh rekonsiliasi manusia berizin.

### AC-VS1-07 — Staff Review di AIVIS Web `[Proposed]`
- **Given** Inspection Session memiliki Business Status `Submitted` serta telah memperoleh server aggregate `Synchronization Status = Synced` (tercatat pada `sync_receipts`),
- **When** Staff membuka halaman review di AIVIS Web Staff Portal,
- **Then** seluruh Inspection Point Results, exception + alasan, dan Original Evidence privat (diakses melalui **Authenticated Backend Streaming** `ADR-010` dengan `Cache-Control: private, no-store`, `X-Content-Type-Options: nosniff`, `Content-Disposition: attachment`, tanpa signed/public URL, serta audit akses biner `ES-016`, dan integritas SHA-256 terverifikasi) tampil utuh.

---

## 2. Acceptance Criteria Modul Lanjutan (Phase 4 s.d. Phase 7) `[Confirmed]` / `[Proposed]`

| Fase / Modul | Kriteria Penerimaan Inti | Dasar Aturan |
| :--- | :--- | :--- |
| **Phase 4 — Finding, AI Screening & Technical Review (`BP-05`)** | (1) `Privacy Gate` bersifat fail-closed: percobaan mengirim Original Evidence klien atau data rahasia industri kepada provider/model AI mana pun diblokir (nol panggilan provider) sesuai `ADR-001`; untuk dataset/fixture uji terisolasi yang diizinkan, AI hanya menulis hasil terstruktur ke domain evaluasi AI terisolasi (rancangan `ai_preliminary_analyses` dengan `test_fixture_id`/`test_input_sha256` serta anotasi uji terpisah `[Proposed]`, tanpa `evidence_id` klien dan tanpa overlay di atas Original Evidence klien), dengan nol mutasi ke `findings` terkonfirmasi atau `severity` resmi; (2) Original Evidence klien tidak berubah saat Annotation manual (Inspector/Reviewer) ditambahkan; (3) hanya Technical Reviewer yang dapat mengonfirmasi Finding & menetapkan severity resmi; (4) koreksi pasca-submit hanya lewat authorized revision yang menyimpan riwayat (rancangan `result_revisions`). | `BR-112`, `INV-06`, Pagar AI & Evidence, `ADR-001` |
| **Phase 5 — Inspection Report & Client Portal (`BP-06`)** | (1) Maksimal 1 main final report per Project; (2) setiap revisi membuat Report Version baru tanpa menimpa versi sebelumnya; (3) Client Portal hanya menampilkan report terkirim milik `client_id` terkait. | `INV-07`, `INV-08` |
| **Phase 6 — Commercial Penuh, Billing & Reinspection (`BP-01`, `BP-02`, `BP-07`)** | (1) UI penuh Inspection Request (`Qualified` ≠ Project) & Quotation (`Accepted` + `Commercial Readiness Verified`, selaras `DP-01`–`DP-09` & `ADR-003 §4.1`, metadata-only tanpa upload PDF kecuali kebijakan terpisah disetujui); (2) Invoice deposit/milestone/final dapat diterbitkan tanpa menunggu final report selesai; (3) `Reinspection Request` yang disetujui membuat Work Order & Inspection Session baru sambil menjaga `Original Finding` tetap utuh. | `INV-01`, `INV-02`, `INV-05`, `INV-06`, `INV-09` |
| **Phase 7 — Notification & Audit Trail (`BR-113`, `BR-114`)** | (1) Notification hanya informasional dan tidak mengubah keputusan/status bisnis formal; (2) percobaan `UPDATE`/`DELETE` pada `audit_logs` ditolak di level API, Model/Service, dan privilege DB runtime user, sementara pembacaan berwenang berhasil. | `BR-113`, `BR-114`, `INV-10`, `INV-11` |

### AC Domain Lanjutan `ADR-010` (`ES-001`–`ES-039` — `[Proposed]`, `Implementation Not Authorized`)
- **3 Domain Evidence & Auto-Delete Suspended:** Payment Proof (`JPEG`/`PNG`/`PDF`, `10 MB`) dan Completion Evidence (`JPEG`/`PNG`/`PDF`, `25 MB`) menggunakan workflow/acknowledgment terpisah (tanpa `/finalize`/`sync_receipts`), PDF parser + AV lokal *fail-closed* (`ES-OPEN-03`/`04`), dan penghapusan otomatis kanonis nonaktif hingga `ES-OPEN-01` disetujui.
- **Mobile Lifecycle & Audit Recovery:** Verified-Sync-Gated Local Deletion (`Present` \| `Deleted Locally`), verified restore (`24h` temp cleanup), device-reported audit store terpisah (`device_reported`, `10y` Group C), serta Administrative Recovery (`PENDING_REVIEW` \| `ACCEPTED_AS_ADMINISTRATIVE_RECORD` \| `REJECTED`, four-eyes, `10y` Group C).

*Kriteria penerimaan granuler per Use Case dan FR resmi akan dilengkapi setelah katalog tertulis dipasok pada gate `BD-02`.*

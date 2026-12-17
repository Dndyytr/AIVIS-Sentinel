# Acceptance Criteria — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Kriteria penerimaan terukur (Given/When/Then) untuk **Vertical Slice 1 (`[Proposed]`)** dan modul-modul lanjutan (`Phase 4` s.d. `Phase 7`).
> **Catatan Klasifikasi & Penamaan Identifier:**
> - Vertical Slice 1 adalah strategi implementasi yang diusulkan (`[Proposed]`), bukan requirement bisnis resmi.
> - Identifier **`AC-VS1-01` sampai `AC-VS1-07`** di bawah ini merupakan **identifier referensi internal dokumentasi** untuk kriteria usulan Vertical Slice 1 — **bukan ID `FR`, `UC`, atau `BR` resmi**.
> - Seluruh kriteria Vertical Slice 1 berstatus **`[Proposed]`** serta mematuhi `BR-111`..`BR-114` dan 11 invariant kanonis (`INV-01`..`INV-11`) tanpa bypass.
> - Mekanisme teknis yang direferensikan (`Drift/SQLite`, `Idempotency-Key`, `/finalize`, `sync_receipts`, `evidence_upload_states`) tetap mengikuti status **`[Recommended] / [Pending Decision]`** pada `TD-07`..`TD-11` (`BD-03`).

---

## 1. Proposed Acceptance Criteria — Vertical Slice 1 (`[Proposed]` — Phase 3)

### AC-VS1-01 — Commercial Readiness Enforcement (Positif & Negatif) `[Proposed]`
- **Given** test fixture / seed data sah menyediakan Client, Inspection Request `Qualified`, Quotation `Accepted`, dan Commercial Readiness `Verified` *(UI penuh Request & Quotation tetap dijadwalkan pada Phase 6)*,
- **When** Staff menjalankan pembuatan Inspection Project melalui validasi bisnis sesungguhnya (tanpa bypass flag, skip validation, maupun mock approval),
- **Then** Project berhasil dibuat dan tercatat pada Audit Trail.
- **Negative Case:** **Given** Quotation belum `Accepted` **atau** Commercial Readiness belum `Verified`, **When** Staff mencoba membuat Project, **Then** sistem menolak dengan error validasi bisnis (`422`) dan tidak membuat baris `projects`.

### AC-VS1-02 — Authorization & Client Data Isolation `[Proposed]`
- **Given** terdapat dua organisasi Client berbeda (`Client A`, `Client B`) serta dua Field Inspector berbeda (`Inspector 1`, `Inspector 2`),
- **When** `Client A` meminta data milik `Client B`, atau `Inspector 1` meminta Work Order milik `Inspector 2`,
- **Then** sistem menolak akses (`403`/`404`) sesuai RBAC Policy dan tenant scoping `client_id`.

### AC-VS1-03 — Enforcement `BR-111` Sebelum Submit Session `[Proposed]`
- **Given** Field Inspector menjalankan Inspection Session (`In Progress`) dengan minimal 1 required Inspection Point tanpa Result dan tanpa exception status + alasan,
- **When** Inspector mencoba submit secara lokal di AIVIS Field atau mengirim langsung ke `POST /api/v1/sync/sessions`,
- **Then** baik Mobile maupun Backend menolak submit dan mempertahankan status `In Progress`.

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

### AC-VS1-06 — Backend Official Acknowledgment (`/finalize`) & Conflict Handling `[Proposed]`
- **Given** metadata Session, seluruh Point Results, dan seluruh file Evidence manifest terverifikasi SHA-256 di Server State Authority,
- **When** Mobile memanggil `POST /api/v1/sync/sessions/{clientUuid}/finalize`,
- **Then** Backend memverifikasi kelengkapan penuh, menulis `sync_receipts` dan Audit Trail (`BR-114`), serta mengembalikan acknowledgment resmi `Synced` (`server_ack_at`); barulah Mobile memperbarui agregat `Synchronization Status` lokal menjadi `Synced` *(terpisah dari Business Status Session `Submitted`)*.
- **Conflict Case:** **Given** Inspection Session memiliki Business Status `Submitted` dan di Backend sudah memiliki server aggregate `Synchronization Status = Synced` (tercatat pada `sync_receipts`) atau Work Order telah dibatalkan/dialihkan, **When** Mobile mengirim mutasi sinkronisasi biasa langsung, **Then** Backend menolak dengan HTTP `409 Conflict` tanpa menimpa data dan Mobile menandai `local_sync_status` menjadi `Conflict` tanpa mengubah Business Status `Submitted`.

### AC-VS1-07 — Staff Review di AIVIS Web `[Proposed]`
- **Given** Inspection Session memiliki Business Status `Submitted` serta telah memperoleh server aggregate `Synchronization Status = Synced` (tercatat pada `sync_receipts`),
- **When** Staff membuka halaman review di AIVIS Web Staff Portal,
- **Then** seluruh Inspection Point Results, exception + alasan, dan Original Evidence privat (dengan integritas SHA-256 terverifikasi) tampil utuh.

---

## 2. Acceptance Criteria Modul Lanjutan (Phase 4 s.d. Phase 7) `[Confirmed]` / `[Proposed]`

| Fase / Modul | Kriteria Penerimaan Inti | Dasar Aturan |
| :--- | :--- | :--- |
| **Phase 4 — Finding, AI Screening & Technical Review (`BP-05`)** | (1) AI hanya menulis hasil terstruktur ke rancangan `ai_preliminary_analyses` (dan opsional anotasi contoh `author_type = "ai_advisory"` — `[Proposed Example — Not Official Enum]`); nol mutasi ke `findings` terkonfirmasi atau `severity` resmi; (2) Original Evidence tidak berubah saat Annotation ditambahkan; (3) hanya Technical Reviewer yang dapat mengonfirmasi Finding & menetapkan severity resmi; (4) koreksi pasca-submit hanya lewat authorized revision yang menyimpan riwayat (rancangan `result_revisions`). | `BR-112`, `INV-06`, Pagar AI & Evidence |
| **Phase 5 — Inspection Report & Client Portal (`BP-06`)** | (1) Maksimal 1 main final report per Project; (2) setiap revisi membuat Report Version baru tanpa menimpa versi sebelumnya; (3) Client Portal hanya menampilkan report terkirim milik `client_id` terkait. | `INV-07`, `INV-08` |
| **Phase 6 — Commercial Penuh, Billing & Reinspection (`BP-01`, `BP-02`, `BP-07`)** | (1) UI penuh Inspection Request (`Qualified` ≠ Project) & Quotation (`Accepted` + `Commercial Readiness Verified`); (2) Invoice deposit/milestone/final dapat diterbitkan tanpa menunggu final report selesai; (3) `Reinspection Request` yang disetujui membuat Work Order & Inspection Session baru sambil menjaga `Original Finding` tetap utuh. | `INV-01`, `INV-02`, `INV-05`, `INV-06`, `INV-09` |
| **Phase 7 — Notification & Audit Trail (`BR-113`, `BR-114`)** | (1) Notification hanya informasional dan tidak mengubah keputusan/status bisnis formal; (2) percobaan `UPDATE`/`DELETE` pada `audit_logs` ditolak di level API, Model/Service, dan privilege DB runtime user, sementara pembacaan berwenang berhasil. | `BR-113`, `BR-114`, `INV-10`, `INV-11` |

*Kriteria penerimaan granuler per Use Case dan FR resmi akan dilengkapi setelah katalog tertulis dipasok pada gate `BD-02`.*

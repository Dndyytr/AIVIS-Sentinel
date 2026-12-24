# System Architecture — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Arsitektur kontainer, batas komponen, pemisahan modul, dan peta interaksi lintas **AIVIS Web** (`aivis-web/`), **AIVIS Field** (`aivis_mobile/`), dan **Visual Intelligence**.
> **Sumber:** Master Plan Revision 1.2 Final Candidate v2 + manifest repository terverifikasi (`composer.json`, `package.json`, `pubspec.yaml`).

---

## 1. Diagram Arsitektur Kontainer Sistem `[Proposed]`

```mermaid
flowchart LR
    subgraph Clients["Aplikasi Klien"]
        StaffWeb["AIVIS Web: Staff Portal<br/>(React 19 + Inertia v3 + Tailwind v4)"]
        ClientWeb["AIVIS Web: Client Portal<br/>(React 19 + Inertia v3 + Tenant Scoped)"]
        FieldApp["AIVIS Field Mobile<br/>(Flutter 3.50 + GetX + Local State Authority SQLite)"]
    end

    subgraph WebBackend["aivis-web (Laravel 13 Modular Monolith)"]
        WebLayer["Web / Inertia Layer<br/>(Fortify Auth + Enforcement 2FA sesuai BD-04)"]
        ApiLayer["REST API /api/v1<br/>(Sanctum PAT + Idempotency)"]
        DomainLayer["Domain Layer<br/>(BP-01 s.d. BP-07 + Audit Service)"]
        QueueWorker["Queue Workers<br/>(PDF Report, Notification, Isolated AI Test Eval)"]
        PrivacyGate["Privacy Gate (Fail-Closed)<br/>(Blokir Evidence Klien; Hanya Data Uji Terizinkan)"]
        AiAdapter["VisualScreeningService [Proposed]<br/>(Rancangan Adapter laravel/ai v1.6.0 — Advisory Only)"]
    end

    subgraph Persistence["Server State Authority & Penyimpanan Privat (ADR-009 / ADR-010 Approved — Not Implemented)"]
        RDBMS[("Primary RDBMS<br/>(TD-01 / ADR-009 Approved: MySQL 8.4 LTS InnoDB; lokal/CI Not Yet Verified)")]
        FileVault[("Dedicated Private Local Evidence Vault<br/>(ADR-010: 3 Domain Terpisah; Local-Only — Dilarang ke AI)")]
        AuditStore[("Protected Backend Audit Trail & Separate Device Audit Store<br/>(BR-114 + ADR-010 ES-027/ES-038 [Proposed])")]
    end

    subgraph External["Integrasi Eksternal (Tertunda / Terisolasi)"]
        VisionAI["Candidate AI Vision Provider<br/>(Pending Decision DD-01/DD-02 — Internal Eval Only)"]
        NotifSvc["Notification Delivery Channels<br/>(Pending Decision DD-05; Informational BR-113)"]
    end

    StaffWeb --> WebLayer
    ClientWeb --> WebLayer
    FieldApp <-->|"HTTPS JSON + Multipart Staging Upload + Authenticated Streaming + /finalize (ADR-006/ADR-010)"| ApiLayer
    WebLayer --> DomainLayer
    ApiLayer --> DomainLayer
    DomainLayer --> RDBMS
    DomainLayer --> AuditStore
    DomainLayer --> FileVault
    DomainLayer --> QueueWorker
    QueueWorker -->|"Hanya Data Uji Terisolasi"| PrivacyGate
    PrivacyGate -->|"Lolos Gate (Nol Evidence Klien)"| AiAdapter
    AiAdapter --> VisionAI
    QueueWorker -->|"PDF Report Storage Only"| FileVault
    QueueWorker --> NotifSvc
```

---

## 2. Batas Komponen & Struktur Monorepo `[Verified]` / `[Proposed]`

| Direktori | Peran Arsitektur | Stack Terverifikasi `[Verified]` | Batas Kepemilikan |
| :--- | :--- | :--- | :--- |
| **`aivis-web/`** | Backend API, Staff Portal, Client Portal, Queue Workers, Visual Intelligence adapter | PHP `8.4.26` (constraint `^8.3`), Laravel `13.47.0`, Inertia `v3.8.0`, Fortify `v1.45.0`, Laravel AI SDK `v1.6.0`, Wayfinder `v0.1.23`, React `^19.2.0`, TypeScript `^5.7.2`, Tailwind CSS `^4.0.0`, shadcn/ui (`new-york`), Vite Plus `1.8.0`. | Antigravity |
| **`aivis_mobile/`** | Aplikasi mobile lapangan offline-first (AIVIS Field) | Flutter `3.50.2`, Dart `^3.13.4` *(scaffold dasar; `get`, `get_storage`, `drift`/`sqflite`, `flutter_secure_storage` belum terpasang sampai `BD-03`)*. | Kilo Code |
| **`docs/`** | Dokumentasi SSOT produk, arsitektur, engineering, kualitas, delivery, keputusan, dan kontrol proyek | Markdown + Mermaid | Antigravity *(review lintas agent)* |

---

## 3. Organisasi Modular Monolith di `aivis-web/` `[Recommended]`

Mengikuti konvensi Laravel 13 dan aturan `aivis-web/AGENTS.md` (*tidak membuat folder dasar baru di luar struktur Laravel standar tanpa persetujuan*), seluruh domain diorganisasi secara bersih di dalam direktori standar `app/`:

```text
aivis-web/app/
├── Actions/
│   ├── Auth/
│   ├── Commercial/         # BP-01, BP-02 (Inspection Request, Quotation, Commercial Readiness)
│   ├── Planning/           # BP-03 (Project, Asset, Inspection Plan, Work Order)
│   ├── Inspection/         # BP-04 (Sync ingestion, SHA-256 evidence verify, /finalize)
│   ├── Review/             # BP-05 (Finding, Technical Review, Authorized Revision BR-112)
│   ├── Reporting/          # BP-06 (Main Final Report, Report Version)
│   ├── Billing/            # BP-07 (Invoice, Payment Verification)
│   └── Reinspection/       # BP-07 (Reinspection Request -> New WO & Session)
├── Enums/                  # Backed Enums (Role, InspectionSessionStatus, SyncStatus, dll.)
├── Events/                 # Domain events -> Audit Trail & Informational Notifications
├── Http/
│   ├── Controllers/
│   │   ├── Web/Staff/      # Inertia Staff Portal controllers
│   │   ├── Web/Client/     # Inertia Client Portal controllers (tenant-scoped)
│   │   └── Api/V1/         # Mobile REST API /api/v1/*
│   ├── Requests/           # Form Requests (Web & Api/V1)
│   └── Resources/V1/       # Eloquent API Resources versi 1
├── Jobs/                   # Async jobs: AI Preliminary Screening, PDF Report, Notification
├── Models/                 # Eloquent Models (termasuk proteksi AuditLog & Evidence immutable)
├── Policies/               # RBAC & tenant isolation Policies
└── Services/
    ├── Audit/              # Append-only AuditService (BR-114)
    ├── Evidence/           # Immutable storage & SHA-256 verification
    ├── Sync/               # Idempotency, partial sync reconciliation, /finalize
    └── VisualIntelligence/ # [Proposed] VisualScreeningServiceInterface + laravel/ai v1.6.0 adapter (belum ada di repo)
```

---

## 4. Pemisahan Dua Otoritas Data & Integrasi Asinkron

1. **Dual-Authority Offline Architecture (`TD-07`–`TD-09` `Recommended / Pending Decision`; `TD-10`–`TD-11` `Approved`; `TD-12` `Confirmed for Forward Baseline` / `Approved` `ADR-005`/`ADR-006`; `ADR-010` `Ratified` — `SSOT Applied — Documentation Slice 0`, `Implementation Not Authorized`, `Not Yet Verified`):**
   - **AIVIS Field — Mobile Local Evidence Vault (Local State Authority — `TD-07`–`TD-09` `Recommended / Pending Decision`, `Approved for Forward Baseline`; lifecycle `ES-021`–`ES-025`):** Drift/SQLite (`TD-07`) untuk local state database/metadata + `Mobile Local Evidence Vault` terpisah untuk penyimpanan binary privat di perangkat (`ES-021`–`ES-025`; **bukan** Backend canonical storage) + `flutter_secure_storage` (`TD-08`) + `GetStorage` khusus preferensi ringan non-sensitif (`TD-09`) mengelola state inspeksi lokal, binary Original Evidence lokal sebelum, selama, dan sesudah sinkronisasi (`Present` | `Deleted Locally`, verified deletion, restore, & interrupted restore), outbox, dan percobaan kirim. Penghapusan binary lokal tidak menghapus metadata maupun canonical Evidence di Backend. **Verified Backend-to-Mobile Restore (`ES-024`, `ES-025`):** restore dimulai oleh pengguna dan hanya berlaku apabila Backend mengonfirmasi Evidence berstatus `Synced`; binary diambil dari canonical Backend Evidence yang sudah ada melalui authenticated Backend streaming ke private temporary storage, diverifikasi canonical SHA-256, ukuran, dan Evidence identity-nya, lalu hanya binary yang lolos verifikasi yang dipromosikan secara atomik ke `Mobile Local Evidence Vault` hingga local availability menjadi `Present`. Interrupted restore atau checksum mismatch tidak dianggap berhasil. Restore adalah pemulihan/pengambilan ulang Evidence yang sudah ada — **bukan upload baru**, tidak membuat Evidence baru, serta tidak mengubah Backend canonical Evidence, UUID Evidence, checksum, atau riwayat operasi upload. *(Belum diimplementasikan maupun runtime-verified; physical storage path, library, dan dependensi belum terpasang di `aivis_mobile/pubspec.yaml`.)*
   - **AIVIS Web — Backend Private Evidence Storage (Server State Authority — `TD-01` `ADR-009` superseding `ADR-002`, `TD-10` diperbarui melalui `ADR-010` yang menggantikan bagian `ADR-007` yang konflik untuk coursework scope, `TD-11` `ADR-006`, `TD-12` `ADR-005`/`ADR-006` `Approved`; `Not Yet Verified`):** Database Backend (**MySQL `8.4` LTS InnoDB** canonical target) bersama `Backend Private Evidence Storage` yang dikelola Laravel Backend (`ES-001`–`ES-003`, `TD-10`/`ADR-010` — satu private local filesystem root untuk coursework scope dengan namespace terpisah bagi tiga domain: *Inspection Original Evidence*, *Payment Proof*, dan *Completion Evidence*; konsep dedicated disk `serve => false`/`throw => true`, tanpa public URL maupun eksposur filesystem path) mengelola penerimaan final, validasi bisnis (`BR-111`/`BR-112`), verifikasi SHA-256 & atomic promotion (`ES-OPEN-07`), pembacaan Web dan Mobile melalui authenticated Backend streaming (setelah pemeriksaan authorization, Policy, tenant `client_id`, dan relasi business-record), serta menerbitkan acknowledgment resmi `Synced` khusus Inspection Session pada `/finalize`.
   - **Pemisahan Kedua Storage Authority & Status `TD-10` / `ADR-007` (`ES-002`, `ES-021`–`ES-025`, `ADR-010`):** `Mobile Local Evidence Vault` dan `Backend Private Evidence Storage` merupakan **dua storage authority yang berbeda** dengan lokasi penyimpanan, lifecycle, dan tanggung jawab terpisah. Canonical binary Backend tidak sama dengan binary lokal Mobile. Sinkronisasi dan verified restore merupakan proses perpindahan data yang dikontrol antar-otoritas (restore mengambil ulang canonical Evidence yang sudah ada, bukan upload baru), bukan bukti bahwa keduanya adalah penyimpanan yang sama. **Perbedaan `TD-10` dan bagian historis `ADR-007`:** `TD-10` tetap merupakan ID technical decision aktif yang status forward baseline-nya telah diperbarui melalui `ES-001`–`ES-039` dan `ADR-010` (private local Backend Evidence storage dan authenticated Backend streaming untuk coursework scope; status SSOT: `Applied — Documentation Slice 0`, sementara `Implementation Authorization` tetap `NOT AUTHORIZED`). Sebaliknya, hanya **ketentuan historis `ADR-007` yang bertentangan dengan `ADR-010`** untuk coursework scope — yakni S3-compatible Backend storage, signed `GET`/`PUT` URL sebagai mekanisme transfer Evidence, no-body upload authorization flow yang bergantung pada signed URL, dan ketentuan lain yang berkonflik langsung — yang berstatus *superseded*; `ADR-007` tidak dihapus, sejarah keputusannya tetap tersedia, dan ketentuan non-conflicting-nya tetap dipertahankan. `ADR-010` mengatur arsitektur Backend private Evidence storage sekaligus mempertahankan pemisahan otoritas Mobile (`ES-021`–`ES-025`). *(Tidak ada klaim bahwa penyimpanan Mobile maupun Backend telah diimplementasikan atau runtime-verified.)*
2. **Pemrosesan Asinkron (Queue Workers — `[Proposed]`):**
   - **Visual Intelligence (`[Proposed]` — Domain Evaluasi AI Terisolasi):** Status upload `Synced` pada Evidence klien **hanya menandakan keberhasilan sinkronisasi**, **bukan** pemicu atau izin memulai analisis AI. Sesuai [ADR-001](../07-decisions/ADR-001-kilo-gateway-free-router-policy.md) dan [VISUAL-INTELLIGENCE.md](./VISUAL-INTELLIGENCE.md), Original Evidence klien dan data rahasia industri **tidak pernah diambil dari Private Vault untuk dikirim ke provider/model AI mana pun**; eksekusi asinkron `VisualScreeningService` hanya berlaku pada dataset/fixture uji terisolasi yang lolos `Privacy Gate` fail-closed.
   - **Report PDF Generation (`DD-04` `[Pending Decision]`):** Diproses asinkron ke private vault untuk setiap Report Version baru (`INV-08`).
   - **Notifications (`BR-113` `[Confirmed]` vs. `DD-05` `[Pending Decision]`):** Kewajiban bahwa Notification bersifat **informasional murni (`BR-113`)** telah terkonfirmasi, sedangkan **pilihan channel teknis pengiriman** (mis. in-app, email, push notification FCM/APNs, atau kombinasinya) **masih dievaluasi** pada `DD-05` dan tidak dikunci pada tahap ini.

---

## 5. Dokumen Arsitektur Terkait

- [AUTHENTICATION-AUTHORIZATION.md](./AUTHENTICATION-AUTHORIZATION.md)
- [DATABASE-DESIGN.md](./DATABASE-DESIGN.md)
- [API-CONTRACT.md](./API-CONTRACT.md)
- [MOBILE-OFFLINE-SYNC.md](./MOBILE-OFFLINE-SYNC.md)
- [EVIDENCE-STORAGE.md](./EVIDENCE-STORAGE.md)
- [VISUAL-INTELLIGENCE.md](./VISUAL-INTELLIGENCE.md)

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

    subgraph Persistence["Server State Authority & Penyimpanan Privat (ADR-009 / ADR-007 Approved — Not Implemented)"]
        RDBMS[("Primary RDBMS<br/>(TD-01 / ADR-009 Approved: MySQL 8.4 LTS InnoDB; lokal/CI Not Yet Verified)")]
        FileVault[("Private Evidence & Report Vault<br/>(TD-10 / ADR-007 Approved: Local Dev / S3 Prod — Dilarang ke AI)")]
        AuditStore[("Protected Audit Trail<br/>(Defense-in-Depth BR-114 [Proposed])")]
    end

    subgraph External["Integrasi Eksternal (Tertunda / Terisolasi)"]
        VisionAI["Candidate AI Vision Provider<br/>(Pending Decision DD-01/DD-02 — Internal Eval Only)"]
        NotifSvc["Notification Delivery Channels<br/>(Pending Decision DD-05; Informational BR-113)"]
    end

    StaffWeb --> WebLayer
    ClientWeb --> WebLayer
    FieldApp <-->|"HTTPS JSON + Signed PUT Upload (no-body /upload) + /finalize (ADR-006/ADR-007 Approved)"| ApiLayer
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

1. **Dual-Authority Offline Architecture (`TD-07`–`TD-09` `Recommended / Pending Decision`; `TD-10`–`TD-11` `Approved`; `TD-12` `Confirmed for Forward Baseline` / `Approved` `ADR-005`/`ADR-006`; `Implementation Not Authorized`):**
   - **AIVIS Field (Local State Authority — `TD-07`–`TD-09` `Recommended / Pending Decision`, `Approved for Forward Baseline`; `TD-10` `Approved` `ADR-007`):** Drift/SQLite (`TD-07`) + app-private filesystem vault (`TD-10`) + `flutter_secure_storage` (`TD-08`) + `GetStorage` khusus preferensi ringan non-sensitif (`TD-09`) mengelola state inspeksi lokal, status upload lokal, outbox, dan percobaan kirim. *(Belum terpasang di `aivis_mobile/pubspec.yaml`.)*
   - **AIVIS Web (Server State Authority — `TD-01` `ADR-009` superseding `ADR-002`, `TD-11` `ADR-006`, `TD-12` `ADR-005`/`ADR-006` `Approved`; `Not Yet Verified`):** Database Backend (**MySQL `8.4` LTS InnoDB** canonical target) mengelola penerimaan final, validasi bisnis (`BR-111`/`BR-112`), verifikasi SHA-256 & atomic promotion, dan menerbitkan acknowledgment resmi `Synced` pada `/finalize`.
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

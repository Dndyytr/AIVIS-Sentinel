# UI Design System Addendum — `Manual Annotation Controls` Mobile VS1 Scope Clarification

---

## 1. Document Metadata

| Atribut | Nilai |
| :--- | :--- |
| **Dokumen** | Standalone Addendum terhadap `UI-DESIGN-SYSTEM.md` (`v0.3`, Approved Baseline) |
| **Versi Changelog** | `v1.30` (`2026-12-21`) |
| **Status Dokumen** | `Standalone Documentation Addendum — Scope Clarification Only` *(bukan perubahan keputusan teknis baru dan bukan otorisasi implementasi)* |
| **Baseline Acuan (Read-Only)** | [UI-DESIGN-SYSTEM.md](./UI-DESIGN-SYSTEM.md) (`v0.3`, Bagian 1–10; tidak diubah) |
| **Keputusan Pengendali** | [ADR-007](../07-decisions/ADR-007-evidence-storage-signed-upload-and-annotation-policy.md) (`§2.4`, `2026-12-21`) |
| **Rencana Implementasi Acuan** | [UI-IMPLEMENTATION-PLAN.md](./UI-IMPLEMENTATION-PLAN.md) (`v1.28` / `v1.29`) |
| **`BD-03`** | **`BD-03: PARTIAL — not closed`** |
| **`Implementation Authorization`** | **`Implementation Authorization: NOT AUTHORIZED`** |
| **`Verification Status`** | **`Verification Status: NOT YET VERIFIED`** |

> [!NOTE]
> Dokumen ini berdiri **terpisah** dari `UI-DESIGN-SYSTEM.md`. File baseline `UI-DESIGN-SYSTEM.md` **tidak diubah**, tidak ditambah *inline*, dan checksum SHA-256 baseline tetap utuh.

---

## 2. Purpose and Context

Temuan **Independent Documentation Audit Close-Out `v1.29`** mencatat bahwa [UI-DESIGN-SYSTEM.md](./UI-DESIGN-SYSTEM.md) baris `404` (`§6.2 Komponen AIVIS Field Mobile (12 Komponen)`, item `#7`) tetap mencantumkan **`Manual Annotation Controls`** di dalam inventaris desain 12 komponen Mobile tanpa penjelasan bahwa implementasi Mobile-nya ditunda pasca-VS1. Selain itu, baris `403` (`#6 Evidence Preview`) dan baris `465` (`Standard Mobile` layout note) pada baseline `v0.3` turut menyebut kontrol/toggle Manual Annotation dalam konteks desain historis baseline.

Addendum ini memperjelas perbedaan antara **inventaris desain (*design-system component inventory*)** dan **cakupan rilis implementasi (*implementation release scope*)** sehingga tidak timbul konflik tafsir antara baseline `v0.3`, [ADR-007](../07-decisions/ADR-007-evidence-storage-signed-upload-and-annotation-policy.md), dan [UI-IMPLEMENTATION-PLAN.md](./UI-IMPLEMENTATION-PLAN.md).

---

## 3. Authoritative References

| Sumber | Bagian / Referensi | Jenis Ketentuan | Status |
| :--- | :--- | :--- | :--- |
| [UI-DESIGN-SYSTEM.md](./UI-DESIGN-SYSTEM.md) | `§6.1` (`L387` `#14 Annotation Overlay (Manual Only)` Web), `§6.2` (`L392` `12 Komponen`, `L403` `#6 Evidence Preview`, `L404` `#7 Manual Annotation Controls`), `L465` (`Standard Mobile` note), `§9` `#10` (`L483`), `§11` *(contoh gaya addendum yang sudah ada: Logo System Addendum `v0.5`)* | **Ketentuan Baseline Desain (`v0.3`)** | Read-only baseline (tidak diubah) |
| [ADR-007](../07-decisions/ADR-007-evidence-storage-signed-upload-and-annotation-policy.md) | `§2.4 Evidence Annotations (evidence_annotations — Option C)`, `§2.5 Mandatory Privacy Boundary`, `§4 Dependencies & Unresolved Details` | **Keputusan Arsitektur (`ADR-007`)** | `Approved` (`Implementation Not Authorized`, `Not Yet Verified`) |
| [UI-IMPLEMENTATION-PLAN.md](./UI-IMPLEMENTATION-PLAN.md) | `§5` (`L114, L116, L125, L126`), `§7 Phase 5` (`L242–L253`), `§7 Phase 6` (`L255–L266`), `§8` (`L293`), `§11` (`L410`) | **Klarifikasi Cakupan Rilis Implementasi** | Selaras `v1.28` / `v1.29` (`Implementation Not Authorized`) |
| [DOCUMENTATION-CHANGELOG.md](../99-project-control/DOCUMENTATION-CHANGELOG.md) | `v1.26`–`v1.30` | **Riwayat Dokumentasi** | Entri `v1.29` diverifikasi sebagai versi sebelum `v1.30` |

---

## 4. Design System Inventory Clarification

1. **Tetap Tercatat dalam Baseline:** `Manual Annotation Controls` (`§6.2` `#7`, `UI-DESIGN-SYSTEM.md:404`) tetap merupakan komponen resmi yang tercatat dalam **inventaris desain 12 komponen Mobile** pada baseline `v0.3`.
2. **Tidak Dihapus dan Tidak Dibatalkan:** Spesifikasi visual, interaksi desain, ukuran tombol `>= 48dp`, pemisahan objek anotasi dari biner Original Evidence, dan deskripsi komponen pada baseline `v0.3` **tidak dihapus**, **tidak diubah**, dan **tidak dinyatakan dibatalkan**.
3. **Design Inventory ≠ VS1 Mandatory Release Scope:** Tercantumnya `Manual Annotation Controls` di dalam inventaris desain baseline `v0.3` **tidak otomatis berarti** komponen tersebut wajib dibangun pada **Mobile VS1**.

---

## 5. Mobile VS1 Implementation Scope

Mengacu pada [ADR-007](../07-decisions/ADR-007-evidence-storage-signed-upload-and-annotation-policy.md) `§2.4` dan [UI-IMPLEMENTATION-PLAN.md](./UI-IMPLEMENTATION-PLAN.md) (`§5`, `§7 Phase 5–6`, `§8`, `§11`), cakupan implementasi Mobile dibedakan sebagai berikut:

| Scope | Jumlah | Komponen | Status |
| :--- | :---: | :--- | :--- |
| **Phase 5 — Mobile Design Foundation** | **`4`** komponen resmi | `Bottom Navigation`, `App Bar`, `Confirmation Dialogs`, `Form Controls` | Termasuk cakupan desain/rencana Mobile VS1 (`Implementation Not Authorized`) |
| **Phase 6 — Mobile Operational Components** | **`7`** komponen operasional VS1 | `Inspection Task Card`, `Inspection Checklist`, `Camera Capture`, `Evidence Preview`, `Sync Indicator`, `Offline Banner`, `Conflict Resolution` | Termasuk cakupan desain/rencana Mobile VS1 (`Implementation Not Authorized`) |
| **Total Mobile VS1** | **`11`** komponen | `4` (Phase 5) + `7` (Phase 6 VS1) | **`11` komponen VS1** *(bukan `12`)* |
| **`Manual Annotation Controls`** | **`1`** komponen baseline | `manual_annotation_controls.dart` *(path usulan `[Proposed — Post-VS1]`)* | **`Deferred Post-VS1`** (`ADR-007` `§2.4`) |
| **Supporting State Widgets** | **`2`** widget pendukung | `aivis_loading.dart`, `aivis_empty_state.dart` | **Bukan** komponen resmi tambahan |

`Manual Annotation Controls` **secara eksplisit tidak termasuk** dalam:
- daftar komponen **Mobile Phase 6 / VS1**;
- *deliverables* dan *exit gate* **Mobile VS1**;
- persyaratan kelulusan implementasi **Mobile VS1**.

Penundaan tersebut mengikuti keputusan [ADR-007](../07-decisions/ADR-007-evidence-storage-signed-upload-and-annotation-policy.md) `§2.4` dan **bukan** pembatalan desain komponen.

---

## 6. Web vs Mobile Annotation Scope

Penundaan pada addendum ini **hanya berlaku untuk implementasi Mobile VS1** dan **tidak** memperluas penundaan ke platform Web:

| Platform | Cakupan `Manual Annotation` (`ADR-007` `§2.4`) | Acuan Desain | Batas Status |
| :--- | :--- | :--- | :--- |
| **AIVIS Web** (`Technical Reviewer`) | **Tetap pada Phase 4** — menggunakan anotasi manual pada `evidence_annotations` (immutable pasca simpan, `Internal Only`, `client_uuid` wajib & unik). | [UI-DESIGN-SYSTEM.md](./UI-DESIGN-SYSTEM.md) `§6.1` `#14` (`Annotation Overlay (Manual Only)`) | Detail workflow Web Phase 4 & mapping `author_type` ke Role Enum (`OQ-07` / `BD-02`) tetap terbuka (`ADR-007` `§4`); `Implementation Not Authorized`. |
| **AIVIS Field Mobile** (`Field Inspector`) | **`Deferred Post-VS1`** — Mobile Inspector tidak membuat atau menyinkronkan anotasi pada VS1. Bila dibangun pasca-VS1, sinkronisasi berjalan terpisah di luar `/finalize` dan tidak membatalkan finalisasi Inspection Session maupun mengubah lifecycle Original Evidence. | [UI-DESIGN-SYSTEM.md](./UI-DESIGN-SYSTEM.md) `§6.2` `#7` (`Manual Annotation Controls`) | Memerlukan kontrak API, payload, endpoint, dan keputusan teknis tersendiri (`ADR-007` `§2.4`, `§4`). |

*Pagar Privasi Tetap Berlaku (`ADR-007` `§2.5`):* Original Evidence klien dan **seluruh turunannya** dilarang keras dikirim ke AI provider mana pun; AI Advisory Annotations dilarang ditulis ke `evidence_annotations` klien atau dikaitkan dengan `evidence_id` klien.

---

## 7. `Evidence Preview` Independence (Mobile VS1)

Selaras dengan [UI-IMPLEMENTATION-PLAN.md](./UI-IMPLEMENTATION-PLAN.md) `L125`, komponen **`Evidence Preview`** pada **Mobile VS1**:
- tetap bersifat **read-only** terhadap Original Evidence (bingkai `1px`, pinch-to-zoom non-destruktif `InteractiveViewer`, metadata monospace, nol overlay AI);
- **tidak bergantung** pada `Manual Annotation Controls`;
- **tidak memerlukan** fitur atau toggle anotasi Mobile untuk dinyatakan memenuhi cakupan VS1.

*(Catatan `§6.2` `#6` `L403` dan catatan layout `Standard Mobile` `L465` di `UI-DESIGN-SYSTEM.md` dibaca dalam konteks baseline inventaris penuh, bukan kewajiban rilis Mobile VS1.)*

---

## 8. Governance and Authorization Boundary

Addendum ini membedakan tiga kategori secara tegas:

| Kategori | Makna | Penerapan pada `Manual Annotation Controls` |
| :--- | :--- | :--- |
| **1. Design Inclusion** | Komponen tercantum dalam baseline desain yang disetujui pengguna (`UI-DESIGN-SYSTEM.md` `v0.3`). | **Ya** — tetap tercatat sebagai komponen `#7` pada inventaris desain 12 komponen Mobile. |
| **2. Release Scope** | Komponen yang benar-benar termasuk dalam target rilis implementasi **Mobile VS1**. | **Tidak** — Mobile VS1 mencakup `4 + 7 = 11` komponen saja. |
| **3. Deferred Scope** | Komponen desain yang implementasinya dijadwalkan setelah VS1 dan membutuhkan perencanaan serta otorisasi tersendiri sesuai governance. | **Ya** — `Deferred Post-VS1` sesuai `ADR-007` `§2.4`. |

- **Design Inclusion ≠ Release Scope.**
- **`Deferred Post-VS1` ≠ persetujuan memulai implementasi pasca-VS1.**
- **Status Tata Kelola Tetap Tidak Berubah:**
  - **`BD-03: PARTIAL — not closed`**
  - **`Implementation Authorization: NOT AUTHORIZED`**
  - **`Verification Status: NOT YET VERIFIED`**
- Addendum ini **tidak** membuat persyaratan teknis baru, **tidak** mengubah keputusan `ADR-001`–`ADR-008`, dan **tidak** menyelesaikan item terbuka pada `BD-03`.

---

## 9. Traceability and Change History

| Versi | Tanggal | Perubahan | Dasar / Referensi |
| :--- | :---: | :--- | :--- |
| **`v0.3`** | `2026-12-18` | `UI-DESIGN-SYSTEM.md` disahkan sebagai *Approved Baseline — User Approved* (mencantumkan `12` komponen Mobile termasuk `#7 Manual Annotation Controls`). | Changelog `v1.1` |
| **`v1.26`** | `2026-12-21` | `ADR-007` `§2.4` menetapkan Web Phase 4 untuk anotasi manual dan menunda Mobile annotation pasca-VS1 (*Option C*). | [ADR-007](../07-decisions/ADR-007-evidence-storage-signed-upload-and-annotation-policy.md) |
| **`v1.27`–`v1.29`** | `2026-12-21` | `UI-IMPLEMENTATION-PLAN.md` diselaraskan ke `4 + 7 = 11` komponen Mobile VS1 (`Manual Annotation Controls` `Deferred Post-VS1`; `Evidence Preview` VS1 independen; Phase 6 status alignment). Audit close-out `v1.29` mencatat perlunya klarifikasi terpisah untuk `UI-DESIGN-SYSTEM.md:404`. | Changelog `v1.27`–`v1.29`; Audit Close-Out `v1.29` |
| **`v1.30`** | `2026-12-21` | Penerbitan addendum mandiri ini untuk memperjelas perbedaan *Design Inclusion*, *Release Scope* Mobile VS1, dan *Deferred Scope* tanpa memodifikasi `UI-DESIGN-SYSTEM.md`. | [DOCUMENTATION-CHANGELOG.md](../99-project-control/DOCUMENTATION-CHANGELOG.md) (`v1.30`) |

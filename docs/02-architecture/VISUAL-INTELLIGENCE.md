# Visual Intelligence Architecture — AIVIS Sentinel

> **Single Source of Truth (SSOT):** Arsitektur modul **Visual Intelligence** berbasis `laravel/ai` v1.6.0, firewall otoritas AI (*advisory-only*), skema keluaran terstruktur, pemisahan confidence vs. severity, serta batasan privasi provider AI.
> **Status Keputusan:** AI Provider (`DD-01`), Model AI spesifik (`DD-02`), dan Confidence Threshold (`DD-03`) tetap **`[Pending Decision]`** (ditunda hingga sebelum Phase 4). `config/ai.php` dan migration SDK **belum dipublikasikan**.

---

## 1. Kapabilitas Terverifikasi `laravel/ai` v1.6.0 `[Verified]`

Inspeksi langsung terhadap `aivis-web/vendor/laravel/ai/` mengonfirmasi:
- Terpasang versi **`v1.6.0`** di `aivis-web/composer.lock`.
- `AiManager` mendukung **19 driver provider** di `vendor/laravel/ai/config/ai.php` (termasuk `gemini`, `openai`, `anthropic`, `azure`, `bedrock`, `ollama`, `openai-compatible`, `openrouter`, dll.).
- Menyediakan pembungkus file multimodal (`StoredImage`, `LocalImage`, `Base64Image`, `RemoteImage`, `ProviderImage`), structured output berbasis `ObjectSchema`/`Schema`, serta eksekusi asinkron `QueuedAgentPrompt`.
- Konfigurasi (`config/ai.php`) dan migration percakapan (`agent_conversations`) sengaja belum dipublikasikan sampai keputusan `DD-01` dan `DD-02` ditetapkan pada Phase 4.

---

## 2. Aturan Tata Kelola & Firewall Otoritas AI (`[Confirmed]` — Non-Negotiable)

Aturan bisnis berikut bersifat mengikat dan **independen dari nama class, job, atau skema implementasi**:

| Aturan Tata Kelola AI `[Confirmed]` | Batasan Domain Wajib |
| :--- | :--- |
| **AI Tidak Boleh Mengonfirmasi Finding** | Output AI hanya berfungsi sebagai bantuan analisis awal (*advisory-only*) dan tidak pernah memiliki otoritas untuk membuat atau mengonfirmasi `Finding`. |
| **AI Tidak Boleh Menentukan Severity Resmi** | Penetapan `Finding severity` resmi merupakan otoritas eksklusif **Technical Reviewer**; output AI tidak pernah mengisi atau menentukan severity resmi. |
| **AI Tidak Boleh Menyatakan Asset Fitness** | AI dilarang menyatakan kelayakan operasi aset (*asset fitness*) atau menggantikan keputusan teknis manusia; setiap hasil AI wajib memuat pernyataan batasan (*limitations notice*). |
| **AI Confidence Score ≠ Finding Severity** | Nilai tingkat keyakinan model AI (`confidence score`) secara semantik bukan `Finding severity` dan tidak boleh dipetakan otomatis menjadi severity resmi. |
| **Original Evidence Tetap Immutable dan Bukan Input AI** | Original Evidence milik klien **dan seluruh turunannya** (`thumbnail`, `preview`, `compression`, `redaction`, `crop`, `transformed image`, maupun salinan lain yang tetap dapat merepresentasikan atau ditelusuri kembali ke Evidence klien) tetap *immutable* dan **dilarang** digunakan sebagai input atau dikirim kepada **provider/model AI mana pun — baik gratis maupun berbayar — untuk eksperimen, debugging, evaluasi, maupun inferensi produksi**, **tanpa pengecualian** melalui persetujuan pengguna maupun penilaian privasi. Hasil anotasi atau indikasi visual dari evaluasi dataset terisolasi yang diizinkan disimpan secara terpisah dan tidak memodifikasi citra asli maupun memengaruhi `Finding` produksi. |

---

## 3. Rancangan Implementasi Usulan (`[Proposed Implementation Design]`)

> [!NOTE]
> **Status Keberadaan Kode:** Seluruh nama service, interface, job, action, policy, dan entitas penyimpanan pada Bagian 3 dan 4 di bawah ini (misalnya `VisualScreeningService`, `VisualScreeningServiceInterface`, `RunPreliminaryVisualAnalysisJob`, `TechnicalReviewAction`, `FindingPolicy`, `ai_preliminary_analyses`, serta rancangan penyimpanan anotasi evaluasi AI terisolasi) merupakan **contoh rancangan konseptual (`[Proposed]`)** untuk Phase 4 — **belum ada** sebagai source code maupun tabel migrasi di repository saat ini.

### 3.1 Rancangan Penegakan Teknis Firewall AI `[Proposed Implementation Design]`
- **Pemisahan Service & Job:** Rancangan service `VisualScreeningService` (dibalik `VisualScreeningServiceInterface`) dan job antrean `RunPreliminaryVisualAnalysisJob` sengaja tidak diberikan jalur tulis ke tabel/model konfirmasi `Finding`, **serta tidak memiliki jalur pengiriman Original Evidence milik klien, seluruh turunannya (`thumbnail`, `preview`, `compression`, `redaction`, `crop`, `transformed image`, atau salinan yang dapat ditelusuri kembali ke Evidence klien), maupun data rahasia industri kepada provider/model AI mana pun — baik gratis maupun berbayar — untuk eksperimen, debugging, evaluasi, maupun inferensi produksi**. Pengujian dan evaluasi Visual Intelligence hanya boleh menggunakan **dataset sintetis**, **dataset publik** (yang memenuhi ketentuan penggunaan), atau **dataset terisolasi yang disetujui secara eksplisit** tanpa relasi ke `evidence_id` klien (lihat Bagian 5). Original Evidence klien dan seluruh turunannya **tidak pernah** dapat direklasifikasi sebagai "data internal non-sensitif".
- **Privacy Gate Fail-Closed & Larangan Seluruh Derivative:** Setiap pemanggilan rancangan service wajib melewati `Privacy Gate` sebelum menyentuh provider/model AI; kegagalan pemeriksaan `Privacy Gate`, atau ketidakmampuan memverifikasi *data policy*, retensi, maupun ketentuan training provider/model efektif, **menghentikan request AI secara total**. Seluruh turunan Original Evidence — termasuk `thumbnail`, `preview`, `compression`, `redaction`, `crop`, `transformed image`, maupun hasil pemrosesan/salinan lain yang tetap dapat merepresentasikan atau ditelusuri kembali ke Evidence klien — tunduk pada larangan yang sama tanpa pengecualian.
- **Pemisahan Domain Penyimpanan & Immutability (`[Proposed]`):** Original Evidence klien tetap *immutable* pada Client Evidence Domain (hanya dapat memiliki Manual Annotation Inspector/Reviewer pada `evidence_annotations`). Hasil screening awal dari evaluasi dataset terisolasi yang diizinkan dan lolos `Privacy Gate` direncanakan masuk ke **Isolated AI Evaluation Domain** pada rancangan `ai_preliminary_analyses` (merujuk `test_fixture_id` & `test_input_sha256`, tanpa `evidence_id` klien dan tanpa kolom severity resmi), tidak diperlakukan sebagai analisis atas Evidence klien, dan tidak dapat memengaruhi `Finding` produksi. Anotasi visual AI uji opsional (contoh nilai `author_type = "ai_advisory"` — `[Proposed Example — Not Official Enum]`) disimpan pada entitas evaluasi uji terisolasi — **tidak** masuk ke `evidence_annotations` klien dan **tidak** menjadi overlay atas Original Evidence klien.
- **Otorisasi Review Manusia:** Pengisian severity resmi dan konfirmasi Finding direncanakan melalui action/policy khusus Technical Reviewer (contoh rancangan: `TechnicalReviewAction` + `FindingPolicy`).
- **Batas Keputusan `DD-01`..`DD-03` & Larangan Mutlak Evidence Klien:** Original Evidence klien, seluruh turunannya, dan data rahasia industri **dilarang** digunakan sebagai input atau dikirim kepada provider/model AI mana pun — baik gratis maupun berbayar — untuk eksperimen, debugging, evaluasi, maupun inferensi produksi. Larangan ini bukan sekadar status yang menunggu penyelesaian `DD-01` sampai `DD-03`: status `[Pending Decision]`, pemilihan provider/model berbayar maupun gratis, **persetujuan pengguna**, maupun **penilaian privasi tidak dapat memberikan pengecualian**.

### 3.2 Diagram Alur Pemrosesan & Privacy Gate `[Proposed Implementation Design]`

```mermaid
sequenceDiagram
    participant Input as Input Citra (Klien vs. Uji Terkontrol)
    participant Gate as Privacy Gate (Fail-Closed) [Confirmed]
    participant Svc as VisualScreeningService (Rancangan - laravel/ai v1.6)
    participant AI as Candidate Vision Provider (Internal Eval Only - Pending DD-01/DD-02)
    participant DB as Isolated AI Evaluation Store [Proposed] (ai_preliminary_analyses & AI Advisory Uji Terpisah)
    participant Rev as Technical Reviewer (Staff Portal)

    alt Jalur A - Client Original Evidence / Turunan / Data Rahasia Industri (Diblokir)
        Input->>Gate: Client Original Evidence, turunan (thumbnail/preview/compression/redaction/crop/transformed), atau data rahasia industri
        Gate-->>Input: Blocked / No AI Provider/Model Request
        Note over Gate,AI: Dilarang ke provider AI mana pun (gratis maupun berbayar; eksperimen/debugging/evaluasi/produksi) tanpa pengecualian; Original Evidence tetap immutable dan privat
    else Jalur B - Dataset Evaluasi Terisolasi (Sintetis / Publik / Disetujui Eksplisit Tanpa Relasi evidence_id Klien)
        Input->>Gate: Dataset evaluasi terisolasi (bukan Original Evidence/turunan klien; tanpa relasi evidence_id klien)
        Gate->>Svc: Lolos Privacy Gate (Internal Evaluation / Dev Only; PHPUnit pakai fake/mock laravel/ai)
        Svc->>AI: Request Multimodal + ObjectSchema terstruktur (hanya dataset evaluasi yang memenuhi kebijakan provider)
        AI-->>Svc: JSON Terstruktur (indicators, confidence_score, region_hints, limitations_notice)
        Svc->>DB: Simpan hasil advisory-only ke ai_preliminary_analyses (test_fixture_id/test_input_sha256) & anotasi uji terisolasi
        Note over DB: Nol relasi ke evidence_id klien; bukan analisis Evidence klien; nol mutasi ke findings/formal_severity; terpisah dari evidence_annotations klien
    end
    Note over Rev: Technical Reviewer tetap menjadi satu-satunya otoritas manusia untuk konfirmasi Finding dan penetapan formal_severity. Keputusan dilakukan melalui workflow review terpisah, bukan oleh proses Visual Intelligence.
```

---

## 4. Contoh Skema Keluaran Terstruktur (`ObjectSchema`) `[Proposed Implementation Design]`

Contoh struktur JSON ilustratif berikut diusulkan untuk Phase 4 (nilai seperti `indicator_type: "surface_rust_indicator"` adalah **`[Proposed Example — Not Official Enum]`**; ambang confidence dan skema final diputuskan pada `DD-03`):

```json
{
  "schema_version": "1.0",
  "corrosion_visual_indicators": [
    {
      "indicator_type": "surface_rust_indicator",
      "visual_observation": "Indikasi diskolorasi kecokelatan pada area sambungan pelat.",
      "confidence_score": 0.78,
      "region_hint": {
        "x": 0.24,
        "y": 0.41,
        "width": 0.18,
        "height": 0.14
      }
    }
  ],
  "overall_confidence_score": 0.78,
  "visual_summary": "Terdeteksi indikasi visual awal terkait korosi permukaan; memerlukan verifikasi Technical Reviewer.",
  "limitations_notice": "Analisis awal berbasis citra visual semata (advisory-only). Bukan konfirmasi Finding, bukan penetapan severity resmi, dan bukan sertifikasi kelayakan aset."
}
```

- **Auditabilitas Usulan (`[Proposed]` / `[Pending Decision]` pada `DD-01`/`DD-02`):** Setiap eksekusi evaluasi data uji direncanakan menyimpan `provider`, `model_id`, `prompt_version`, `schema_version`, `test_input_sha256`, `latency_ms`, dan `status` (`queued` | `completed` | `failed` — `[Proposed Example — Not Official Enum]`). `test_input_sha256` hanya merujuk hash input uji yang diizinkan (sintetis, publik, atau non-sensitif yang telah memenuhi syarat); hash Original Evidence klien **tidak** menjadi bagian dari pipeline Visual Intelligence. Selain itu, rancangan audit wajib mampu mengidentifikasi **provider efektif**, ***underlying model***, **status training (`mayTrainOnYourPrompts`)**, ***data policy* yang diperiksa**, ***retention policy***, serta **waktu atau versi kebijakan yang diverifikasi**; mekanisme/lokasi pencatatan fisik audit kebijakan provider tersebut (apakah pada log verifikasi kebijakan atau metadata evaluasi terisolasi — tanpa menetapkan nama tabel/kolom fisik baru) tetap berstatus **`[Pending Decision]`** pada `DD-01`/`DD-02` (lihat [SECURITY-AND-PRIVACY.md](../04-quality/SECURITY-AND-PRIVACY.md) dan [DATA-DICTIONARY.md](./DATA-DICTIONARY.md)).
- **Abstraksi Provider (`[Proposed]`):** Domain berinteraksi melalui antarmuka abstrak agar dapat mengganti multimodal LLM cloud atau layanan CV self-hosted tanpa mengubah business logic.

---

## 5. Gerbang Privasi, Batas Fitur & Data Uji `[Confirmed]`

Kebijakan pada [SECURITY-AND-PRIVACY.md](../04-quality/SECURITY-AND-PRIVACY.md) dan [ADR-001](../07-decisions/ADR-001-kilo-gateway-free-router-policy.md) berlaku mutlak terhadap seluruh modul Visual Intelligence. **Pemisahan cakupan:** Kebijakan ini membedakan secara tegas antara **(A) Visual Intelligence aplikasi (`laravel/ai`, `DD-01`–`DD-03` `[Pending Decision]`)** dan **(B) provider/model agent pengembang (Antigravity, Kilo Code sesuai `ADR-001`)**.

1. **Dataset yang Diizinkan untuk Pengembangan, Pengujian & Evaluasi Visual Intelligence:**
   - **Data sintetis** yang bebas dari PII, credentials, secrets, Original Evidence klien (serta turunannya), dan data rahasia industri.
   - **Data publik** yang memenuhi ketentuan penggunaan (*usage terms*) dan bebas dari PII, credentials, secrets, Original Evidence klien, serta data rahasia industri.
   - **Dataset terisolasi yang disetujui secara eksplisit** dengan **tanpa relasi ke `evidence_id` klien**, tidak dapat diperlakukan sebagai analisis atas Evidence klien, dan tidak dapat memengaruhi `Finding` produksi.
   - Sebelum penggunaan provider/model, *data policy*, kebijakan retensi, dan ketentuan training dari provider/model efektif wajib dapat diverifikasi. Jika salah satunya tidak dapat diverifikasi atau tidak jelas, terapkan *fail-closed* dan **hentikan penggunaan jalur tersebut**, termasuk untuk pengujian dengan data sintetis/publik.
   - Pengujian otomatis **PHPUnit menggunakan mock/fake `laravel/ai`** tanpa panggilan API nyata.
   - Penyimpanan hasil analisis *advisory-only* hanya dari dataset evaluasi terisolasi yang memenuhi syarat (dengan Annotation terisolasi dan terpisah dari `evidence_annotations` klien).
2. **Yang Dilarang Mutlak (Tanpa Pengecualian):**
   - Mengirim **Original Evidence milik klien** maupun **seluruh turunannya** — termasuk `thumbnail`, `preview`, `compression`, `redaction`, `crop`, `transformed image`, hasil pemrosesan lainnya, serta salinan yang tetap dapat merepresentasikan atau ditelusuri kembali ke Evidence klien — kepada **provider/model AI mana pun**, **baik gratis maupun berbayar**, termasuk untuk **eksperimen, debugging, evaluasi, dan inferensi produksi**. **Tidak boleh ada pengecualian** melalui persetujuan pengguna maupun penilaian privasi; penyelesaian `DD-01`..`DD-03` tidak memberikan pengecualian.
   - Mengirim **data rahasia industri** kepada **provider/model AI mana pun**.
   - Menggunakan **NVIDIA Free Endpoint** (*endpoint trial*) di luar **evaluasi internal** (dilarang untuk produksi tanpa *subscription* yang sesuai dengan ketentuan NVIDIA yang telah didokumentasikan).
   - Menganggap model gratis otomatis aman untuk data privat.
3. **Prinsip Otoritas Teknis Tetap Berlaku:**
   - AI hanya melakukan *preliminary visual screening* (*advisory-only*); AI tidak mengonfirmasi `Finding`.
   - AI tidak menentukan atau mengubah `Finding severity` resmi.
   - AI tidak menyatakan *asset fitness*.
   - AI confidence score bukan `Finding severity`.
   - **Technical Reviewer** tetap menjadi satu-satunya otoritas keputusan teknis manusia, sementara `BD-05` serta `DD-01`..`DD-03` tetap berstatus `[Pending Decision]`.

---

## 6. Ketidakberlakuan Jalur AI Historis (`UC-23`, `UC-24`, `UC-27`) `[Confirmed]`

Berdasarkan *Requirement Recovery Consolidation Review* (`2026-12-20`, temuan `CR-001` / `GAP-010`), tiga Sequence Diagram historis memuat asumsi yang **bertentangan** dengan AI Privacy Firewall di atas:

- **`UC-23` (Jalur `Evidence Synced Event` → Worker → AI atas `Original Evidence` klien):** Berstatus **`Not Applicable` / Dilarang** untuk implementasi AIVIS Sentinel. Evaluasi Visual Intelligence wajib terpisah dari event produksi Evidence klien dan hanya berjalan pada *Isolated AI Evaluation Domain* dengan dataset evaluasi yang diizinkan (Bagian 5).
- **`UC-24` & `UC-27` (Bagian Penautan `AI Analysis` / Anotasi AI ke `evidence_id` Klien & Konteks Finding Produksi):** Bagian jalur AI tersebut berstatus **`Not Applicable` / Dilarang**. **Alur peninjauan manual oleh `Technical Reviewer`** atas `Original Evidence` dan `Manual Annotation` (serta pengambilan keputusan review manusia) tetap relevan dan dipertahankan.
- **Integritas Arsip Historis:** File diagram JPG asli **tidak dihapus atau ditimpa**, detail visual yang tidak terbaca **tidak direkonstruksi**, ID historis `UC-*` **tidak diubah**, dan **tidak ada** requirement pengganti yang dikarang di dokumen ini. Lihat pula [USE-CASES.md](../01-product/USE-CASES.md), [ADR-001](../07-decisions/ADR-001-kilo-gateway-free-router-policy.md), dan [SECURITY-AND-PRIVACY.md](../04-quality/SECURITY-AND-PRIVACY.md).

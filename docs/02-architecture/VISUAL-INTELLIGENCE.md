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
| **Original Evidence Tetap Immutable** | Analisis AI bersifat read-only terhadap Original Evidence; setiap indikasi area/anotasi dari AI disimpan secara terpisah dan tidak pernah memodifikasi citra asli. |

---

## 3. Rancangan Implementasi Usulan (`[Proposed Implementation Design]`)

> [!NOTE]
> **Status Keberadaan Kode:** Seluruh nama service, interface, job, action, policy, dan tabel pada Bagian 3 dan 4 di bawah ini (misalnya `VisualScreeningService`, `VisualScreeningServiceInterface`, `RunPreliminaryVisualAnalysisJob`, `TechnicalReviewAction`, `FindingPolicy`, `ai_preliminary_analyses`, `evidence_annotations`) merupakan **contoh rancangan konseptual (`[Proposed]`)** untuk Phase 4 — **belum ada** sebagai source code maupun tabel migrasi di repository saat ini.

### 3.1 Rancangan Penegakan Teknis Firewall AI `[Proposed Implementation Design]`
- **Pemisahan Service & Job:** Rancangan service `VisualScreeningService` (dibalik `VisualScreeningServiceInterface`) dan job antrean `RunPreliminaryVisualAnalysisJob` sengaja tidak diberikan jalur tulis ke tabel/model konfirmasi `Finding`.
- **Pemisahan Tabel Konseptual:** Hasil screening awal direncanakan masuk ke tabel terpisah `ai_preliminary_analyses` (tanpa kolom severity resmi), sedangkan overlay visual opsional masuk ke `evidence_annotations` dengan contoh nilai `author_type = "ai_advisory"` (`[Proposed Example — Not Official Enum]`).
- **Otorisasi Review Manusia:** Pengisian severity resmi dan konfirmasi Finding direncanakan melalui action/policy khusus Technical Reviewer (contoh rancangan: `TechnicalReviewAction` + `FindingPolicy`).

### 3.2 Diagram Alur Pemrosesan Asinkron `[Proposed Implementation Design]`

```mermaid
sequenceDiagram
    participant Sync as Sync Finalize (/finalize) [Proposed]
    participant Queue as Laravel Queue Worker [Proposed]
    participant Svc as VisualScreeningService (Rancangan — laravel/ai v1.6)
    participant AI as Selected Vision Provider (Pending DD-01/DD-02)
    participant DB as ai_preliminary_analyses & evidence_annotations [Proposed]
    participant Rev as Technical Reviewer (Staff Portal)

    Sync->>Queue: Dispatch job screening asinkron (hanya setelah Evidence = Synced)
    Queue->>Svc: Baca Original Evidence (read-only) + cek Privacy Gate
    Svc->>AI: Request Multimodal + ObjectSchema terstruktur
    AI-->>Svc: JSON Terstruktur (indicators, confidence_score, region_hints, limitations_notice)
    Svc->>DB: Simpan hasil advisory ke ai_preliminary_analyses + opsional anotasi terpisah
    Note over DB: Nol mutasi ke tabel findings terkonfirmasi atau formal_severity
    Rev->>DB: Tinjau Original Evidence + Advisory AI + Annotation
    Rev->>Rev: Putuskan & konfirmasi Finding + tetapkan formal_severity resmi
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

- **Auditabilitas Usulan (`[Proposed]`):** Setiap eksekusi direncanakan menyimpan `provider`, `model_id`, `prompt_version`, `schema_version`, `evidence_sha256`, `latency_ms`, dan `status` (`queued` | `completed` | `failed` — `[Proposed Example — Not Official Enum]`).
- **Abstraksi Provider (`[Proposed]`):** Domain berinteraksi melalui antarmuka abstrak agar dapat mengganti multimodal LLM cloud atau layanan CV self-hosted tanpa mengubah business logic.

---

## 5. Gerbang Privasi & Data Uji `[Confirmed]`

- Sebelum mengirim citra apa pun ke provider eksternal, kebijakan pada [SECURITY-AND-PRIVACY.md](../04-quality/SECURITY-AND-PRIVACY.md) berlaku mutlak:
  - **Dilarang keras** mengirim Original Evidence milik klien ke provider gratis tanpa penilaian privasi formal dan izin yang sesuai.
  - Selama development dan pengujian, gunakan **hanya gambar uji non-sensitif dan data ilustratif**.
  - Seluruh pengujian otomatis PHPUnit menggunakan mock/fake `laravel/ai` tanpa panggilan API nyata.

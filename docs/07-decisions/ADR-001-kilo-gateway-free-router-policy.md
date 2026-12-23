# ADR-001 — Kilo Gateway Free Router Policy (`kilo/openrouter/free`)

- **ID:** `ADR-001`
- **Status:** `Accepted — User Approved`
- **Tanggal Keputusan:** `2026-12-17`
- **Menggantikan (*Supersedes*):** Ketentuan kebijakan *OpenRouter BYOK-only* pada Master Plan Revision 1.2 Final Candidate v2 (Bagian L & N) untuk jalur inference Kilo Code. *(Master Plan Revision 1.2 tetap dipertahankan sebagai baseline historis tanpa penulisan ulang sejarah keputusan.)*
- **Keterkaitan Gate:** Memperbarui dasar kebijakan untuk checkpoint operasional **`BD-05`** (`[Pending Decision]` — verifikasi operasional & konfigurasi aktual tetap belum selesai).
- **Batas Cakupan Keputusan (Kilo Code vs. Visual Intelligence):** `ADR-001` hanya mengatur jalur inference agent pengembang **Kilo Code**. Persetujuan `kilo/openrouter/free` atau opsi OpenRouter BYOK pada `ADR-001` **tidak** otomatis menyetujui provider maupun model runtime untuk fitur **Visual Intelligence** aplikasi AIVIS Sentinel (`laravel/ai`); keputusan provider, model, dan threshold Visual Intelligence (`DD-01`, `DD-02`, `DD-03`) tetap berstatus **`[Pending Decision]`** dan memerlukan keputusan arsitektur serta privasi tersendiri (lihat [VISUAL-INTELLIGENCE.md](../02-architecture/VISUAL-INTELLIGENCE.md)).

> [!NOTE]
> **Catatan Operasional Pasca-Keputusan (`2026-12-20` — Non-Mutating Addendum; Tidak Mengubah Keputusan `2026-12-17`):**
> 1. **Pembaruan Versi Ekstensi Terverifikasi (`BD-05` / `BD-05B` / `BD-05C`):** Pada pemeriksaan awal `2026-12-17` teramati `kilocode.kilo-code@7.9.0`. Audit `2026-12-20` memverifikasi versi aktif **`kilocode.kilo-code@7.10.0`** (folder residu `7.9.0` masih ada di disk). Audit statis `BD-05B` mengonfirmasi `Autocomplete` telah **dihapus** pada `7.8.43` (PR `#16698`), akses anonim `kilo-auto/free` dipulihkan pada `7.9.1` (PR `#17203`), dan properti JSONC utama (`small_model`, `subagent_model`, `memory_model`, `agent.compaction.model`, `experimental.speech_to_text_*`, `disabled_providers`) hadir di bundle `7.10.0`. `BD-05C` menonaktifkan sementara 3 MCP lokal (`context7`, `playwright`, `dbhub`) dengan `"enabled": false`. **Inspeksi live UI tetap `NOT VERIFIED` dan `BD-05` tetap `[Pending Decision]`.**
> 2. **Penegasan AI Privacy Firewall (Berlaku Lintas-Provider Tanpa Pengecualian):** Larangan pengiriman **Original Evidence milik klien** dan **seluruh turunannya** (`thumbnail`, `preview`, `compression`, `redaction`, `crop`, `transformed image`, maupun salinan yang tetap dapat merepresentasikan atau ditelusuri kembali ke Evidence klien) berlaku untuk **provider/model AI mana pun — baik gratis maupun berbayar — untuk eksperimen, debugging, evaluasi, maupun inferensi produksi**, **tanpa pengecualian** melalui persetujuan pengguna maupun penilaian privasi (lihat [SECURITY-AND-PRIVACY.md](../04-quality/SECURITY-AND-PRIVACY.md) dan [VISUAL-INTELLIGENCE.md](../02-architecture/VISUAL-INTELLIGENCE.md)).

---

## 1. Konteks

1. Master Plan Revision 1.2 Final Candidate v2 awalnya menetapkan kebijakan *OpenRouter BYOK-only* (melarang seluruh jalur Kilo Gateway dan mewajibkan API Key OpenRouter milik pengguna secara langsung sebagai satu-satunya provider Kilo Code).
2. Audit preflight read-only `BD-05` (`2026-12-17`) terhadap mesin lokal menemukan:
   - Ekstensi terpasang: **`kilocode.kilo-code@7.9.0`**.
   - Konfigurasi global Windows `~/.config/kilo/kilo.jsonc` saat ini menetapkan `"model": "kilo/openrouter/free"` serta memiliki definisi provider opsional `"nvidia-nim"` (`moonshotai/kimi-k3.1-pro`).
   - Pemeriksaan katalog saat audit menunjukkan `openrouter/free` memiliki metadata: `isFree = true`, `Prompt = 0`, `Completion = 0`, dan **`mayTrainOnYourPrompts = true`**.
3. Pengguna secara eksplisit menyetujui **Pendekatan B** pada `2026-12-17`: mengizinkan **Kilo Gateway Free Router (`kilo/openrouter/free`)** sebagai salah satu jalur resmi model inference Kilo Code pada AIVIS Sentinel, disertai pagar ketat zero-cost, privasi data, audit seluruh 10 jalur inference (`A–J`), dan prinsip **fail-closed**.

---

## 2. Keputusan

### 2.1 Klasifikasi Provider & Model Resmi

| Klasifikasi | Identifier / Jalur | Ketentuan |
| :--- | :--- | :--- |
| **Allowed (Diizinkan)** | **`kilo/openrouter/free`** | Model `openrouter/free` melalui provider **Kilo Gateway**; jalur resmi yang disetujui pengguna dengan syarat lolos ketentuan Zero-Cost (Bagian 2.3), Privasi (Bagian 2.4), dan Audit 10 Jalur (`A–J`). |
| **Allowed (Opsi Tambahan)** | **OpenRouter BYOK langsung** *(mis. `openrouter/free` atau model `:free` terverifikasi dengan kredensial OpenRouter pengguna)* | Diizinkan sebagai opsi tambahan apabila harga (USD 0), routing, dan data policy telah diverifikasi. |
| **Optional — Bukan Fallback Otomatis** | **NVIDIA NIM** *(termasuk `moonshotai/kimi-k3.1-pro` yang tercatat di config sebelumnya)* | NVIDIA mencantumkan **Free Endpoint** (*endpoint trial*) **hanya untuk *internal testing and evaluation*** — **tidak boleh digunakan untuk produksi tanpa subscription yang sesuai ketentuan NVIDIA** (jangan menyimpulkan endpoint trial bebas dipakai produksi hanya karena harga awalnya USD 0). `User Content` dan `Generated Content` dapat digunakan NVIDIA untuk peningkatan produk, termasuk model AI; penggunaan dapat dicatat untuk keamanan, *fraud*, dan *abuse monitoring*; **data pribadi, *confidential information*, dan data sensitif dilarang dikirim**. Tetap **opsional**, **bukan fallback otomatis**, **bukan main provider yang otomatis disetujui**; entri di konfigurasi tidak membuktikan model sudah dipilih/aktif. Wajib verifikasi *terms*, *data handling*, harga, dan persetujuan + audit terpisah sebelum digunakan. |
| **Not Approved by This Decision (Dilarang)** | - **`kilo-auto/free`**<br>- **`kilo-auto/small`**<br>- **Kilo Auto Efficient**<br>- **Kilo Auto Frontier**<br>- **Seluruh model berbayar atau paid fallback** | Tidak disetujui oleh keputusan ini; dilarang digunakan baik sebagai model utama, background/small model, override, maupun fallback diam-diam. |

### 2.2 Perbedaan Eksplisit Tiga Identifier Router

Dokumentasi dan operasional AIVIS Sentinel wajib membedakan tiga identifier berikut dan **tidak pernah** menyamakannya sebagai satu model atau satu mekanisme routing:

1. **`kilo/openrouter/free`:** Akses melalui **Kilo Gateway** yang menunjuk ke model **`openrouter/free`**, yaitu free router yang memilih model gratis dari katalog OpenRouter. *(Diizinkan oleh ADR-001.)*
2. **`kilo-auto/free`:** Router terpisah yang dimiliki dan dikelola oleh **Kilo Auto** (bukan `openrouter/free`). *(**Tidak disetujui** oleh ADR-001.)*
3. **`openrouter/free` melalui BYOK langsung:** Koneksi langsung ke OpenRouter menggunakan API Key/kredensial OpenRouter milik pengguna sendiri tanpa melewati Kilo Gateway. *(Diizinkan sebagai opsi tambahan setelah diverifikasi.)*

### 2.3 Ketentuan Zero-Cost Wajib (8 Syarat)

Sebelum suatu model atau jalur inference digunakan untuk pekerjaan proyek:
1. Pastikan harga **prompt = USD 0**.
2. Pastikan harga **completion = USD 0**.
3. Periksa biaya tambahan seperti **request**, **image**, **web search**, atau **modality lainnya** jika tersedia.
4. Pastikan **tool calling** didukung apabila task membutuhkan agentic workflow.
5. Verifikasi **context window** dan **structured output**.
6. Periksa **provider** dan **underlying model** yang digunakan.
7. Pastikan **tidak ada fallback ke model berbayar**.
8. **Fail-Closed:** Jika tarif, provider/model efektif, *data policy*, kebijakan *retention*, atau ketentuan training tidak dapat diverifikasi, **hentikan penggunaan jalur tersebut**. Jangan mengirim data internal/non-public melalui jalur dengan kebijakan data yang belum jelas.

*Catatan Dinamisme:* Katalog model dan *underlying route* bersifat dinamis; **jangan mengunci nama underlying model** sebagai konfigurasi permanen.

### 2.4 Kebijakan Privasi Data (Termasuk `mayTrainOnYourPrompts = true`)

Metadata katalog saat pemeriksaan menampilkan `openrouter/free` memiliki:
- `isFree = true`
- `Prompt = 0`
- `Completion = 0`
- **`mayTrainOnYourPrompts = true`**

> [!CAUTION]
> **Peringatan Privasi Wajib:** Harga USD 0 **tidak** berarti pemrosesan data bersifat privat. Tidak semua provider di balik OpenRouter memiliki kebijakan retensi atau larangan training yang sama.

Aturan keras yang berlaku mutlak tanpa pengecualian untuk `ADR-001` (dan kebijakan privasi tidak boleh dilemahkan hanya karena suatu model berharga USD 0):
1. **Dilarang keras** mengirim kepada provider/model AI mana pun: `.env`, API Key, token, credentials, secrets, PII (Client maupun Staff), dan dump database produksi.
2. **Dilarang keras** mengirim **Original Evidence milik klien** (tanpa pengecualian dalam `ADR-001`).
3. **Dilarang keras** mengirim **data rahasia industri** (tanpa pengecualian dalam `ADR-001`).
4. **Perlakukan source code privat AIVIS Sentinel sebagai non-public** sampai pengguna secara terpisah menyetujui risiko privasi.
5. **Wajib** menggunakan hanya data sintetis atau data publik untuk pengujian pada jalur yang berpotensi menggunakan data untuk training (`mayTrainOnYourPrompts = true`); label "non-sensitif" saja tidak cukup untuk mengizinkan data internal pada jalur tersebut. Data sintetis/publik yang digunakan tetap tidak boleh memuat PII, credentials, secrets, Original Evidence klien, atau data rahasia industri.
6. **Wajib** mencatat *data policy*, kebijakan *retention*, dan ketentuan penggunaan/training setiap underlying provider yang teramati dengan cakupan audit yang mampu mengidentifikasi: **provider efektif**, ***underlying model***, **status training (`mayTrainOnYourPrompts`)**, ***data policy* yang diperiksa**, ***retention policy***, serta **waktu atau versi kebijakan yang diverifikasi**. Untuk jalur inference Kilo Code, pencatatan dilakukan pada **log audit operasional sesi/checkpoint (`BD-05` — `[Pending Decision]` untuk mekanisme final)** sebelum dan selama penggunaan; bila tidak dapat diverifikasi, terapkan *fail-closed* (lihat [SECURITY-AND-PRIVACY.md](../04-quality/SECURITY-AND-PRIVACY.md)). *(Untuk fitur Visual Intelligence aplikasi, mekanisme pencatatan audit kebijakan berada pada cakupan `DD-01`/`DD-02` `[Pending Decision]` di [DATA-DICTIONARY.md](../02-architecture/DATA-DICTIONARY.md) & [VISUAL-INTELLIGENCE.md](../02-architecture/VISUAL-INTELLIGENCE.md).)*

### 2.5 Audit Wajib Seluruh 10 Jalur Inference (`A–J`) & Precedence 5 Tingkat

Keputusan ini tetap mewajibkan pemeriksaan **urutan precedence 5 tingkat** (`1. Session Override` → `2. Last Picked per Agent` → `3. Per-Agent Model Config` → `4. Global Model Config` → `5. Auto Free [Tidak Disetujui]`) dan audit seluruh **10 jalur inference (`A–J`)** pada checkpoint `BD-05`:

- **A. Main / Agentic Model & Session Override:** Hanya boleh `kilo/openrouter/free` atau opsi OpenRouter BYOK USD 0 terverifikasi; `Session Override` dan `Last Picked per Agent` wajib diperiksa di tiap sesi.
- **B. `small_model`:** **Tidak boleh** diam-diam menggunakan `kilo-auto/small` atau model berbayar. *(Sesuai dokumentasi resmi Kilo per `2026-12-17`, resolusi `kilo-auto/small` dapat berubah mengikuti akun dan saldo Gateway—dengan resolusi berbeda bagi akun bersaldo berbayar dibanding akun gratis/tanpa saldo—sehingga tidak setiap resolusinya pasti berbayar; namun jalur ini tetap **tidak disetujui** oleh `ADR-001` terlepas dari harga model underlying yang kebetulan dipakai, dan nama model underlying tidak dikunci tetap.)*
- **C. `subagent_model`:** Wajib mewarisi atau memakai model yang diizinkan oleh ADR-001.
- **D. `memory_model`:** Wajib mewarisi atau memakai model yang diizinkan oleh ADR-001.
- **E. `agent.compaction.model`:** Wajib mewarisi atau memakai model yang diizinkan oleh ADR-001.
- **F. Per-Agent Model Override:** Seluruh `agent.<name>.model` (termasuk custom agent `Flutter Mobile Engineer`) dan `Last Picked per Agent` wajib menunjuk jalur yang diizinkan.
- **G. Per-Task / Subagent / Workflow Override:** Dilarang menyisipkan model yang tidak disetujui atau berbayar melalui frontmatter/task/workflow.
- **H. Autocomplete & Fitur Tambahan:** **Tetap nonaktif** sampai jalur biaya dan privasinya lolos verifikasi.
- **I. Speech-to-Text (`experimental.speech_to_text_*`):** **Tetap nonaktif** sampai jalur biaya dan privasinya lolos verifikasi.
- **J. Provider Fallback, Model Fallback & Rate Limit:** Bedakan batas rate limit sesuai jalur (`2026-12-17`): **Kilo Gateway Free Models** = `200 requests per hour per IP` (termasuk pengguna terautentikasi & anonim; HTTP `429`), sedangkan **OpenRouter Direct / BYOK** = `20 RPM` & `50 RPD` (`< USD 10` kredit) / `1.000 RPD` (`>= USD 10` kredit); jangan menyamakan atau menerapkan batas OpenRouter Direct ke Kilo Gateway secara otomatis. Pada **HTTP `429`** atau provider unavailable, **hentikan task segera**, laporkan kondisi, dan **dilarang fallback ke model berbayar** (**fail-closed**).

*Catatan Kompatibilitas Extension:* Dukungan setiap properti JSONC di atas pada **`kilocode.kilo-code@7.9.0`** belum diklaim tersedia dan wajib diverifikasi langsung pada tahap operasional `BD-05`.

---

## 3. Alternatif yang Dievaluasi

| Alternatif | Ringkasan | Evaluasi & Alasan Putusan |
| :--- | :--- | :--- |
| **Pendekatan A — OpenRouter BYOK-Only *(Master Plan Rev 1.2)*** | Melarang seluruh akses melalui Kilo Gateway dan mewajibkan API Key OpenRouter pengguna langsung. | **Digantikan sebagai satu-satunya syarat** karena menambah friksi operasional awal sedangkan pengguna sudah memiliki konfigurasi `kilo/openrouter/free` di mesin lokal; tetap dipertahankan sebagai **opsi tambahan yang diizinkan**. |
| **Pendekatan B — Kilo Gateway Free Router (`kilo/openrouter/free`) + Opsi BYOK *(Dipilih)*** | Mengizinkan `kilo/openrouter/free` secara eksplisit bersama opsi OpenRouter BYOK USD 0 sambil tetap melarang `kilo-auto/*` & model berbayar serta menerapkan kontrol privasi & audit `A–J`. | **Dipilih (`Accepted — User Approved`).** Selaras dengan kondisi operasional lokal tanpa mengorbankan kontrol biaya USD 0, pemisahan router, maupun kebijakan privasi. |
| **Pendekatan C — Mengizinkan Kilo Auto (`kilo-auto/free`, `kilo-auto/small`) atau Paid Fallback** | Membiarkan auto-routing Kilo Auto atau fallback berbayar aktif. | **Ditolak.** Melanggar kendali biaya zero-cost dan membuka celah routing diam-diam di luar batas persetujuan. |

---

## 4. Konsekuensi

- **Positif:**
  - Menghilangkan blocker kebijakan terhadap penggunaan `"model": "kilo/openrouter/free"` pada `kilocode.kilo-code@7.9.0`.
  - Tetap menyediakan fleksibilitas penggunaan OpenRouter BYOK langsung sebagai opsi tambahan apabila dibutuhkan isolasi routing atau kebijakan privasi lebih ketat.
- **Negatif / Kewajiban Tambahan:**
  - Karena `kilo/openrouter/free` menggunakan Kilo Gateway, akun Kilo Gateway terautentikasi dapat memicu resolusi default pada jalur sekunder seperti `small_model` → `kilo-auto/small` *(resolusi bergantung akun & saldo Gateway; tetap dilarang oleh `ADR-001` terlepas dari harga underlying-nya)* dan `experimental.speech_to_text_*` — sehingga audit dan penguncian jalur tersebut pada `BD-05` bersifat kritis.
  - Karena `openrouter/free` tercatat memiliki **`mayTrainOnYourPrompts = true`**, pengiriman source code privat AIVIS Sentinel diperlakukan sebagai non-public sampai ada persetujuan risiko privasi terpisah, dan pengujian awal wajib menggunakan data sintetis/publik.
  - Gate **`BD-05` tetap `[Pending Decision]`** sampai verifikasi operasional seluruh jalur `A–J`, dukungan properti JSONC pada versi `7.9.0`, dan uji live MCP Antigravity selesai dilaksanakan.

---

## 5. Risiko dan Mitigasi

| Risiko | Dampak | Mitigasi Wajib |
| :--- | :--- | :--- |
| **Resolusi `small_model` → `kilo-auto/small` saat akun Kilo Gateway aktif** | Tinggi | Atur `small_model` eksplisit ke jalur yang diizinkan atau verifikasi perilaku default pada `v7.9.0` saat `BD-05`; jalur `kilo-auto/small` tidak disetujui oleh `ADR-001` terlepas dari harga model underlying (resolusi berbeda untuk akun bersaldo berbayar vs gratis/tanpa saldo), dan terapkan fail-closed. |
| **Kebocoran data privat karena `mayTrainOnYourPrompts = true`** | Kritis | Larang keras (tanpa pengecualian) pengiriman `.env`, API Key, token, credentials, secrets, PII, dump DB, Original Evidence klien, dan data rahasia industri; perlakukan source code privat non-public sampai izin risiko privasi tersendiri; gunakan data sintetis/publik untuk uji. |
| **Biaya tersembunyi dari modality/request/paid fallback** | Tinggi | Jalankan 8 syarat zero-cost (termasuk biaya request/image/web search) sebelum penggunaan; dilarang paid fallback; stop pada HTTP `429`. |
| **Perubahan dinamis underlying model / provider pada `openrouter/free`** | Sedang | Jangan mengunci nama underlying model secara permanen; periksa underlying model & data policy tiap sesi/perubahan signifikan. |
| **NVIDIA NIM Trial (`moonshotai/kimi-k3.1-pro`)** | Sedang | Free Endpoint trial hanya untuk *internal testing and evaluation*; dilarang untuk produksi tanpa subscription NVIDIA yang sesuai; `User Content`/`Generated Content` dapat digunakan NVIDIA untuk peningkatan produk (termasuk model AI) dan dicatat untuk keamanan/*fraud*/*abuse monitoring*; dilarang mengirim data pribadi, *confidential*, & sensitif. Tetap opsional, bukan fallback otomatis, bukan main provider otomatis disetujui, serta butuh verifikasi *terms*, *data handling*, harga, & persetujuan terpisah. |
| **Properti JSONC tidak didukung penuh pada `kilocode.kilo-code@7.9.0`** | Sedang | Jangan mengklaim dukungan properti sebelum diuji pada `v7.9.0` saat `BD-05`; gunakan kontrol UI Settings yang terverifikasi atau nonaktifkan fitur terkait. |

---

## 6. Referensi Dokumentasi Resmi

1. **Kilo Code — Model Selection:** https://kilo.ai/docs/code-with-ai/agents/model-selection
2. **Kilo Code — Custom Modes / Agents:** https://kilo.ai/docs/customize/custom-modes
3. **Kilo Code — Custom Subagents:** https://kilo.ai/docs/customize/custom-subagents
4. **Kilo Code — Custom Models & Provider Config:** https://kilo.ai/docs/code-with-ai/agents/custom-models
5. **Kilo Code — Using Kilo for Free:** https://kilo.ai/docs/getting-started/using-kilo-for-free
6. **Kilo Code — Settings:** https://kilo.ai/docs/getting-started/settings
7. **Kilo Gateway — Usage and Billing (checked `2026-12-17`):** https://kilo.ai/docs/gateway/usage-and-billing
8. **Kilo Gateway — Models and Providers (checked `2026-12-17`):** https://kilo.ai/docs/gateway/models-and-providers
9. **OpenRouter Free Models Collection & Rate Limits (`2026-12-17`):** https://openrouter.ai/collections/free-models (serta https://openrouter.ai/docs)
10. **NVIDIA NIM — `moonshotai/kimi-k3.1-pro` & NVIDIA API Trial Terms of Service (`2026-12-17`):**
    - https://build.nvidia.com/moonshotai/kimi-k3_1-pro
    - https://assets.ngc.nvidia.com/products/api-catalog/legal/NVIDIA%20API%20Trial%20Terms%20of%20Service.pdf
11. **Dokumen SSOT Terkait:** [ADR-INDEX.md](./ADR-INDEX.md), [SECURITY-AND-PRIVACY.md](../04-quality/SECURITY-AND-PRIVACY.md), [TOOLS-MCP-AND-SKILLS-INVENTORY.md](../05-agent-operations/TOOLS-MCP-AND-SKILLS-INVENTORY.md), [RISK-REGISTER.md](../99-project-control/RISK-REGISTER.md).

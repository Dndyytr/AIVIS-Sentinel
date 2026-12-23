# AIVIS Visual QA — Local Diagnostic Wrapper & Redactor

Helper lokal terisolasi untuk menangkap dan mereduksi keluaran diagnostik `@playwright/cli@0.1.27` (`requests` dan `console`) pada **Windows 11 / Windows PowerShell 5.1** tanpa mengekspos raw output ke terminal maupun context coding agent.

> **Disclaimer Keamanan:** Helper ini merupakan lapis kontrol sanitasi teknis lokal untuk mendukung alur **AIVIS Visual QA**. Helper ini **bukan pengganti security review**, audit privasi, maupun verifikasi keamanan aplikasi.

---

## 1. Daftar File

| File | Fungsi |
| :--- | :--- |
| `Invoke-PlaywrightDiagnostics.ps1` | Wrapper aman untuk menjalankan hanya subcommand `requests` atau `console` pada named browser session yang sudah ada, menangkap `stdout` dan `stderr` secara terpisah ke direktori eksternal, lalu memanggil redactor secara wajib. |
| `Redact-PlaywrightDiagnostics.ps1` | Redactor lokal berprinsip **allowlist dan fail-closed** untuk memproses raw capture sesuai format `@playwright/cli@0.1.27` dan menghasilkan safe JSON summary. |
| `Test-PlaywrightDiagnostics.ps1` | Pengujian sintetis end-to-end (tanpa browser) menggunakan generated synthetic CLI shim dan synthetic sentinel data di luar repository. |
| `README.md` | Panduan pemakaian, parameter, kontrak output, batas redaction, serta kondisi `BLOCKED`. |

---

## 2. Kompatibilitas & Prasyarat

- **OS / Shell:** Windows 11 dan Windows PowerShell 5.1 (`System.Diagnostics.Process`, tanpa `Invoke-Expression`, aman untuk workspace path yang mengandung karakter `&`).
- **Target CLI:** `@playwright/cli@0.1.27` (`playwright-cli.ps1` atau executable `.exe`). Ekstensi `.cmd`/`.bat` ditolak secara fail-closed untuk menghindari interpretasi karakter `&` oleh `cmd.exe`.
- **Recording:** Helper tidak pernah mengaktifkan trace, video, HAR, maupun user-interaction recording.
- **Environment:** Helper tidak mengubah environment variable global maupun user.

---

## 3. Parameter & Contoh Pemanggilan

### A. Wrapper (`Invoke-PlaywrightDiagnostics.ps1`)

| Parameter | Wajib | Keterangan |
| :--- | :---: | :--- |
| `-CliPath` | Ya | Path file `.ps1` atau `.exe` CLI (contoh: `C:\nvm4w\nodejs\playwright-cli.ps1`). |
| `-SessionName` | Ya | Nama browser session unik (`^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$`). |
| `-OutputDir` | Ya | Direktori output absolut **di luar** repository (mis. `$env:TEMP\AIVIS-Visual-QA\<RunId>`). |
| `-Command` | Ya | Allowlist ketat: `requests` atau `console`. |
| `-RedactorPath` | Tidak | Default ke `Redact-PlaywrightDiagnostics.ps1` pada folder yang sama. |
| `-RepositoryRoot` | Tidak | Default ke root repository dua tingkat di atas folder helper. |
| `-MinLevel` | Tidak | Khusus `console` (`error`, `warning`, `info`, `debug`). |
| `-IncludeStatic` | Tidak | Khusus `requests` (`--static`). |
| `-All` | Tidak | Opsional `--all`. |
| `-LauncherTimeoutSeconds` | Tidak | Batas tunggu eksekusi proses launcher dalam detik (`1`–`300`, default `30`). |
| `-StreamDrainMilliseconds` | Tidak | Batas waktu tunggu drain pipe `stdout`/`stderr` setelah launcher keluar (`100`–`15000`, default `1500`). |

Contoh pemanggilan `requests` (hanya dijalankan saat local server & browser session Stage C sudah aktif):

```powershell
& ".\tools\aivis-visual-qa\Invoke-PlaywrightDiagnostics.ps1" `
    -CliPath "C:\nvm4w\nodejs\playwright-cli.ps1" `
    -SessionName "aivis-vqa-<RunId>" `
    -OutputDir "$env:TEMP\AIVIS-Visual-QA\<RunId>" `
    -Command "requests"
```

Contoh pemanggilan `console`:

```powershell
& ".\tools\aivis-visual-qa\Invoke-PlaywrightDiagnostics.ps1" `
    -CliPath "C:\nvm4w\nodejs\playwright-cli.ps1" `
    -SessionName "aivis-vqa-<RunId>" `
    -OutputDir "$env:TEMP\AIVIS-Visual-QA\<RunId>" `
    -Command "console"
```

### B. Pengujian Sintetis (`Test-PlaywrightDiagnostics.ps1`)

Menjalankan **60 explicit synthetic checks (`T01`–`T34`, termasuk `T17a`–`T17c`, `T21a`–`T21b`, `T22a`–`T22d`, `T24a`–`T24f`, `T27a`–`T27f`, `T30a`–`T30b`, `T31a`–`T31i`, `T32a`–`T32b`, `T33`, dan `T34`)** tanpa membuka browser:

```powershell
powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File ".\tools\aivis-visual-qa\Test-PlaywrightDiagnostics.ps1"
```

Cakupan utama pengujian sintetis:
- `T01`–`T14`: pemisahan `stdout`/`stderr`, sanitasi URL/ID/external host/non-http scheme, hitungan `console`, penolakan format tidak dikenal, fail-closed redactor, preservation exit code, allowlist command, blokir output di dalam repo, path `&`, dan negative sentinel scan (`T06`).
- `T15`–`T19`: penolakan malicious summary/non-zero exit, inkonsistensi `status`/`redaction`, unknown top-level/nested fields, junction/reparse point (`OUTPUT_PATH_REPARSE_POINT`), dan trusted repository root (`REPOSITORY_ROOT_MISMATCH`).
- `T20`–`T23`: bounded return saat child memegang inherited pipe, framing opsional `### Result` yang valid vs malformed (`T22a`–`T22d`), serta round-trip UTF-8 tanpa BOM dan penolakan UTF-16LE.
- `T24a`–`T26`: state machine `AivisVqaStreamPump` (`EOF_REACHED`, `READ_FAILED`, `WRITE_FAILED`, `FLUSH_FAILED`, `STOPPED_BY_TIMEOUT`, `Join=true` pasca-error tetap `Drained=false`) dan kegagalan persiapan file `FileMode.CreateNew` sebelum launcher start.
- `T27a`–`T29`: matriks penolakan encoding (UTF-8/16LE/16BE/32LE BOM, invalid UTF-8, raw NUL), cleanup `T20` saat forced throw, dan redactor tidak dipanggil saat capture tidak lengkap.
- `T30a`–`T34`: pembedaan query error vs proses tidak ada pada helper cleanup, validasi production gate `AivisVqaCaptureGate.Evaluate` untuk seluruh error I/O & live reader (`T31a`–`T31i`), cleanup single-PID pasca-exception (`T32a`–`T32b`), serialisasi live reader pada `CleanupCaptureStream` (`T33`), dan verifikasi independen cleanup ketiga proses sintetis `T32` (`T34`).
- Hasil validasi sintetis terbaru yang dilaporkan Antigravity: **`60 PASS, 0 FAIL, 0 BLOCKED`**, **`sentinelMatches=0`** (Run ID `vqa-redactor-test-20261219-192223-1acc695c`, `browserExecuted: false`).
- Pengujian sintetis terpisah dari live browser testing. Hasil sintetis **bukan** bukti bahwa seluruh route aplikasi AIVIS telah lulus maupun jaminan bahwa seluruh kemungkinan kebocoran data telah tereliminasi.

---

## 4. Lokasi Output Eksternal

- **Operasional (saat diizinkan):** `$env:TEMP\AIVIS-Visual-QA\<RunId>\`
  - `<command>-<timestamp>-<guid>.stdout.raw.log`
  - `<command>-<timestamp>-<guid>.stderr.raw.log`
  - `<command>-<timestamp>-<guid>.summary.json`
  - `<command>-<timestamp>-<guid>.redactor.stdout.tmp` / `.stderr.tmp`
- **Synthetic sentinel tests:** `$env:TEMP\AIVIS-Visual-QA-Redactor-Tests\<RunId>\`
  - `test-report.json` beserta seluruh artifact uji.

Seluruh direktori bukti berada **di luar repository** dan tidak dihapus otomatis.

---

## 5. Lifecycle Runner, Pemisahan Stream & Gate Redaksi

`Invoke-PlaywrightDiagnostics.ps1` menjalankan proses target melalui class C# terkompilasi `AivisVqaProcessRunner` (kompatibel Windows 11 / Windows PowerShell 5.1) dengan kontrak berikut:

- **Persiapan File Pra-Start:** Kedua file capture (`*.stdout.raw.log` dan `*.stderr.raw.log`) dibuka memakai `FileMode.CreateNew` **sebelum** `proc.Start()`. Jika persiapan file gagal, launcher tidak dijalankan (`CAPTURE_FILE_PREPARATION_FAILED`) dan handle yang sudah terbuka dilepas.
- **Capture Byte UTF-8 Tanpa BOM:** `UseShellExecute = false`, `RedirectStandardInput/Output/Error = true`, `StandardInput.Close()` segera setelah start, dan pembacaan byte mentah langsung dari `BaseStream` melalui thread terpisah (`AivisVqaStreamPump`) ke file masing-masing tanpa menambahkan BOM.
- **Bounded Wait & Bounded Drain:** Menunggu launcher hingga `LauncherTimeoutSeconds` dan menunggu drain pipe hingga `StreamDrainMilliseconds` (terpisah dari `Thread.Join()` sebagai bukti selesai).
- **State Completion Berbasis EOF:** `AivisVqaStreamState` membedakan `INCOMPLETE`, `EOF_REACHED`, `READ_FAILED`, `WRITE_FAILED`, `FLUSH_FAILED`, dan `STOPPED_BY_TIMEOUT`. Status `Drained` bernilai `true` **hanya** bila `EOF_REACHED` tercapai tanpa error read/write/flush, reader sudah berhenti, dan cleanup selesai.
- **Serialisasi Write & Cleanup:** `AivisVqaStreamPump.Pump(source, destination, destinationLock)` dan `CleanupCaptureStream` berbagi lock per stream (`outFileLock` / `errFileLock`). Apabila reader thread masih hidup setelah bounded join, cleanup **tidak** melakukan `Flush()`/`Dispose()` secara bersamaan, menandai `ReaderStillAlive` / `CaptureCleanupIncomplete`, dan memaksa hasil `BLOCKED`.
- **Single-PID Launcher Termination:** Pada timeout atau exception pasca-start (`RunnerLifecycleFailed`), `TerminateLauncherSinglePid` hanya menghentikan PID launcher tersebut (`proc.Kill()` + bounded `WaitForExit(1000)` + konfirmasi `HasExited`). Tidak pernah menggunakan `taskkill /T`, process-tree kill, browser daemon kill, atau `kill-all`. Jika exit launcher tidak terverifikasi positif, dilaporkan `CLI_TERMINATION_FAILED`.
- **Shared Production Gate:** Redactor dijalankan **hanya** setelah `AivisVqaCaptureGate.Evaluate(cliRun, stdoutExists, stderrExists)` mengembalikan `Ready = true`. Seluruh kegagalan lifecycle, I/O, active reader, atau capture tidak lengkap menghasilkan `BLOCKED` (`redaction: NOT_RUN`, exit `2`).
- **Validasi Skema Rekursif:** Setelah redactor selesai dengan exit `0` dan lulus gate yang sama, wrapper memvalidasi exact allowlist key/type secara rekursif lalu menserialisasi ulang objek yang telah dinormalisasi.

Tidak ada raw `stdout`, raw `stderr`, maupun raw exception/stack trace yang dicetak ke terminal saat berhasil ataupun gagal.

---

## 6. Format Safe Summary

Contoh **ilustratif** (bukan hasil sesi browser nyata):

```json
{
  "status": "PASS",
  "command": "requests",
  "exitCode": 0,
  "stdoutCaptured": true,
  "stderrCaptured": true,
  "stderrHasContent": false,
  "stderrLineCount": 0,
  "redaction": "PASS",
  "parseStatus": "VERIFIED_0_1_27",
  "unparsedLineCount": 0,
  "requestCount": 2,
  "hiddenStaticCount": 0,
  "requests": [
    { "method": "GET", "endpoint": "/", "status": 200 },
    { "method": "GET", "endpoint": "/dashboard", "status": 302 }
  ]
}
```

Untuk `console`, safe summary hanya memuat hitungan terverifikasi (`headerTotal`, `headerErrors`, `headerWarnings`, `parsedCounts`, `pageErrors`, `stackFramesSuppressed`) tanpa isi pesan, URL, source path, maupun stack trace.

---

## 7. Kontrak Redactor, Batas Redaction & Keterbatasan Parser

- **Validasi Encoding Ketat (`Read-StrictUtf8NoBom`):** Menerima UTF-8 valid tanpa BOM saja. Menolak UTF-8/UTF-16LE/UTF-16BE/UTF-32 BOM dan raw NUL byte (`UNSUPPORTED_ENCODING`) serta byte UTF-8 tidak valid (`INVALID_UTF8_ENCODING`).
- **Framing `### Result`:** Menerima tepat satu baris leading `### Result` (exact case-sensitive pada baris index `0`) dari live output `@playwright/cli@0.1.27` dan menghapusnya hanya di memori. Duplicate leading frame, midstream frame, suffix tambahan, atau framed payload kosong (`EMPTY_FRAMED_PAYLOAD`) ditolak secara fail-closed (`BLOCKED`).
- **Parser & Format (`VERIFIED_0_1_27`):** Diverifikasi terhadap `@playwright/cli@0.1.27`:
  - `requests`: `<index>. [<METHOD>] <url>[ => [<status>|FAILED] ...][ (service worker)]` dan catatan `Note: <n> static request(s) not shown...`.
  - `console`: header `Total messages: <n> (Errors: <e>, Warnings: <w>)`, baris opsional `Returning <n> messages for level "<level>"`, pesan `[<TYPE>] ...`, headline `pageError`, dan frame `at ...`.
- **Network Sanitasi:** menghapus seluruh query string, fragment, userinfo/credential; menyamarkan external hostname menjadi `[external]`; menyamarkan skema non-http(s) menjadi `[non-http-scheme]`; menyamarkan `UUID`, `ULID`, numeric ID, email, token/opaque ID; serta menyamarkan segmen path yang tidak termasuk allowlist statis menjadi `{redacted}`.
- **Safe JSON Schema:** Untuk `requests`, hanya menyimpan metadata capture, `requestCount`, `hiddenStaticCount`, serta daftar `{ method, endpoint, status }`. Untuk `console`, hanya memuat hitungan terverifikasi (`headerTotal`, `headerErrors`, `headerWarnings`, `parsedCounts`, `pageErrors`, `stackFramesSuppressed`) tanpa isi pesan, URL, source path, maupun stack trace.
- **Keterbatasan & Disclaimer:** Helper ini **bukan** jaminan perlindungan terhadap seluruh kemungkinan secret atau kebocoran data. Perubahan format pada versi `@playwright/cli` mendatang dapat menyebabkan parser berhenti dengan `BLOCKED` (`UNRECOGNIZED_FORMAT` / `UNRECOGNIZED_OUTPUT_FORMAT`). Allowlist segmen path statis mungkin perlu diperbarui saat route resmi AIVIS Web bertambah.

---

## 8. Kondisi yang Menghasilkan `BLOCKED`

- `OutputDir` atau file capture/summary berada di dalam repository atau melalui reparse point/junction (`OUTPUT_INSIDE_REPOSITORY`, `OUTPUT_PATH_REPARSE_POINT`, `REPOSITORY_ROOT_MISMATCH`).
- `CliPath` tidak ditemukan atau berekstensi selain `.ps1` / `.exe`.
- Persiapan file capture gagal (`CAPTURE_FILE_PREPARATION_FAILED`) atau launcher gagal dimulai (`CLI_START_FAILED`).
- Timeout launcher (`CLI_TIMEOUT`), exception lifecycle pasca-start (`CLI_RUNNER_FAILED`), atau terminasi launcher tidak terverifikasi (`CLI_TERMINATION_FAILED`).
- Kegagalan read/write/flush (`CAPTURE_IO_FAILED`), capture tidak mencapai normal EOF, atau reader masih aktif pasca-join (`CAPTURE_INCOMPLETE_INHERITED_PIPE`).
- Raw capture memakai BOM/NUL (`UNSUPPORTED_ENCODING`), byte UTF-8 rusak (`INVALID_UTF8_ENCODING`), atau framed payload kosong (`EMPTY_FRAMED_PAYLOAD`).
- `RedactorPath` hilang, gagal dieksekusi, exit non-zero, menghasilkan JSON tidak valid, atau gagal validasi skema rekursif (tanpa raw fallback).
- Baris output `requests` tidak cocok dengan format `0.1.27`, method tidak diizinkan, atau URL tidak dapat diparse dengan aman.
- Output `console` kehilangan header `Total messages:` atau memuat baris yang tidak dikenali.
- Kegagalan I/O atau error internal wrapper/redactor (`WRAPPER_INTERNAL_ERROR`, `REDACTION_INTERNAL_ERROR`).

---

## 9. Live Integration Evidence

- **Clean Public-Route Run:** `vqa-20261219-192901-069d3cba` terhadap actual `@playwright/cli@0.1.27`.
- **Hasil Wrapper Produksi:** `requests` (`-IncludeStatic`) dan `console` keduanya `PASS` (exit `0`, `redaction: PASS`, `VERIFIED_0_1_27`, normal EOF, tanpa BOM, valid leading `### Result`, `AivisVqaCaptureGate.Evaluate` lulus sebelum redactor dijalankan).
- **Cakupan Public Route:** Halaman publik `GET /` saja; loopback audit mencatat `16/16` observed URLs pada port `8000` (`0` external).
- **Riwayat:** Smoke test awal tetap `BLOCKED` historis; attempt `vqa-20261219-192741-3cdd21ff` tercatat sebagai startup path issue `server.php`.
- **Rekam Lengkap Public Route:** Lihat [VISUAL-QA-AND-BROWSER-AUTOMATION.md](../../docs/03-engineering/VISUAL-QA-AND-BROWSER-AUTOMATION.md) Bagian 10.1A.

### 9.1 Tier 1 Guest-only Protected Route Evidence

- **Run ID:** `vqa-20261219-195028-37f03e26` (`PASS — 5/5 approved GET routes`).
- **Diagnostics:** wrapper `requests` (`-IncludeStatic -All`) dan `console` (`-All`) keduanya `PASS` (`redaction: PASS`, `VERIFIED_0_1_27`, normal EOF).
- **Network Audit:** `125` observed requests, seluruhnya loopback port `8000` (`0` external, `0` mutation methods).
- **Status Lanjutan:** Tier 2 authenticated routes dan Tier 3 mutation-sensitive routes tetap **`NOT TESTED / NOT AUTHORIZED`**; API routes (`/api/*`) berstatus **`NOT IMPLEMENTED`**.
- **Rekam Lengkap Tier 1:** Lihat [VISUAL-QA-AND-BROWSER-AUTOMATION.md](../../docs/03-engineering/VISUAL-QA-AND-BROWSER-AUTOMATION.md) Bagian 10.1B.

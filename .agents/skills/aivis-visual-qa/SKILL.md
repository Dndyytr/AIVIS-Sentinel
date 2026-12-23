---
name: aivis-visual-qa
description: Use when inspecting, validating, debugging, or capturing visual evidence for AIVIS Web in a local browser. Uses Playwright CLI for headless browser automation, accessibility snapshots, targeted interaction, responsive checks, console/network diagnostics, and screenshots. Do not use for Flutter UI validation or unauthorized production automation.
compatibility: Requires Node.js 20+ and @playwright/cli available on PATH, plus a running local AIVIS Web development server and synthetic test data. Playwright CLI setup is a separate approved prerequisite.
---

# AIVIS Visual QA — Shared Browser Automation Skill

> **Status:** `Draft / Proposed — Stage B: FORMALLY CLOSED — USER APPROVED (2026-12-19); Stage C: AUTHORIZED BY USER (2026-12-19) — Execution: BLOCKED`
>
> - **Antigravity:** `PASS`
> - **Kilo Code:** `PASS`
> - **Codex discovery dan behavioral verification:** `PASS`
> - **Codex internal loader provenance:** `NOT OBSERVABLE`
> - **Stage C readiness (`2026-12-19`):** `BLOCKED` (gates A.2 local dev server, A.3 synthetic fixtures/test account, A.4 local wrapper & redactor belum terpenuhi); seluruh prasyarat dan stop conditions tetap wajib dipenuhi sebelum browser dijalankan.
> - **Browser execution:** `NOT RUN`.

Cross-agent operational procedure for inspecting and validating **AIVIS Web** (`aivis-web/`) in a local headless browser using **Playwright CLI** (`@playwright/cli`).

---

## A. Activation

Activate this skill whenever you:

- Create or modify AIVIS Web UI components, pages, layouts, or styling.
- Inspect rendered page appearance, Dark/Light Mode theming, typography, iconography, or logo placement.
- Validate responsive layout across AIVIS Web viewports.
- Verify browser interactions, focus-visible states, or client-side rendering behavior.
- Capture targeted screenshot evidence for UI review.
- Investigate visual regressions, console errors, or failed frontend network requests.

Do **not** activate this skill for Flutter mobile UI (`aivis_mobile/`) or production/client environments without explicit authorization.

---

## B. Read SSOT First

Before inspecting or judging any UI element, read the authoritative project documents:

1. `docs/03-engineering/VISUAL-QA-AND-BROWSER-AUTOMATION.md` — Visual QA workflow, reporting schema, Windows rules, and security policy.
2. `docs/03-engineering/UI-DESIGN-SYSTEM.md` — Approved design baseline (`v0.3`) and Logo System Addendum (`v0.5`).
3. `docs/03-engineering/UI-IMPLEMENTATION-PLAN.md` — Approved implementation plan (`v0.5`), 7-viewport Web matrix (Section 9.1), and 14-state matrix (Section 5.2).
4. `docs/03-engineering/WEB-FRONTEND-ENGINEERING.md` — `shadcn/ui` vs custom component standards, Lucide iconography, and Visual QA integration.

Never invent design rules, breakpoints, or status vocabularies that contradict these SSOT documents.

---

## C. Tool Availability Gate

Before running any browser automation command:

1. Check Node.js version: `node --version` (requires Node.js `20+`).
2. Verify `playwright-cli` is available on `PATH` (for example, `Get-Command playwright-cli` in PowerShell).
3. Run `playwright-cli --help` and `playwright-cli open --help` to confirm exact subcommands, flags (`--config` is supported **only** on `open` in `@playwright/cli@0.1.27`), and installed config schema (`outputDir` yes; `outputMode` is **not** supported in `0.1.27`).
4. **Recording Config Preflight (`@playwright/cli@0.1.27`):** `PLAYWRIGHT_MCP_SAVE_TRACE` and `PLAYWRIGHT_MCP_SAVE_VIDEO` do **not** exist in `@playwright/cli@0.1.27` — do not rely on them. Before overwriting any env var or running `open`, locate and safely parse all three config locations (`$HOME\.playwright\cli.config.json`, workspace `.playwright\cli.config.json`, and existing `$env:PLAYWRIGHT_MCP_CONFIG` if set) **without printing sensitive values**. Block (`BLOCKED`) if any file is unreadable/invalid JSON, contains `browser.contextOptions.recordVideo` (video) or `browser.contextOptions.recordHar` (sensitive HAR/network) without approval, or contains schema-only `saveVideo` (flag for manual inspection — do **not** assume it activates recording in `0.1.27`). Never run `tracing-start`, `video-start`, or `recording-start` (user interaction/codegen recording, not video) without explicit approval; never mutate user configs/env unilaterally.
5. **Never auto-install** `@playwright/cli`, `@playwright/test`, browser binaries, or MCP servers.
6. If `playwright-cli` is unavailable or fails Windows `.cmd`/`.bat` shim invocation (note the `&` character in `Web & Mobile Lanjutan`), report **`BLOCKED — Playwright CLI Not Installed`** (or the exact Windows tooling blocker) and stop.
7. **Never switch automatically to Computer Use** when `playwright-cli` is missing or blocked.
8. On Windows PowerShell, quote paths and arguments properly and **never** use `Invoke-Expression`.

---

## D. Browser Session Policy

- **Headless is the default.** Use headed mode only when visual investigation truly requires it **and** the user has explicitly approved headed execution.
- Use **one unique named session per QA run** based on a unique Run ID (timestamp + short random/GUID suffix), recommended format `aivis-vqa-<run-id>` (for example, `aivis-vqa-vqa-20261219-090938-a1b2c3d4`).
- Reuse that run's named session across all steps of the same run instead of launching a new browser for every small action.
- **Never share a session name** across parallel runs or different agents.
- **Do not use persistent browser profiles by default** so sessions stay isolated.
- Before starting any browser session via `open` (`@playwright/cli@0.1.27`), save previous `PLAYWRIGHT_MCP_OUTPUT_DIR` / `PLAYWRIGHT_MCP_CONFIG` values **before** running the 3-location config preflight (Sections C & G), verify `$QaOutput` does not already exist (no `-Force`), set `PLAYWRIGHT_MCP_OUTPUT_DIR` (`$QaOutput`) for automatic output files, and set `PLAYWRIGHT_MCP_CONFIG` (`$QaConfig`) — **or** pass `--config="$QaConfig"` on **`open`** (`open` loads daemon config once; `snapshot`, `requests`, `console`, and `close` do not take `--config`). Wrap the session in `try/finally` so only the current run's session is closed and previous env values are restored even on failure (Section G).
- Invoke commands consistently with `-s=aivis-vqa-$RunId` and external paths inside `$QaOutput`:
  - `playwright-cli -s="aivis-vqa-$RunId" open "http://127.0.0.1:8000/..."`
  - `playwright-cli -s="aivis-vqa-$RunId" snapshot --filename="$QaOutput\snapshot.yml"`
  - `playwright-cli -s="aivis-vqa-$RunId" requests` *(stdout + stderr captured to `$QaOutput` & locally redacted before agent reads)*
  - `playwright-cli -s="aivis-vqa-$RunId" console` *(stdout + stderr captured to `$QaOutput` & locally redacted before agent reads)*
  - `playwright-cli -s="aivis-vqa-$RunId" close` *(inside `finally` only if session opened)*
- **Never run `close-all` or `kill-all`** because those commands can terminate browser sessions belonging to other tasks or projects.
- Close **only** the named session belonging to the current run when the inspection finishes.

---

## E. Targeted Inspection

Follow this sequence to keep context compact and findings reproducible:

1. **Open local URL** (`localhost` / `127.0.0.1`) in the named headless session (`open` with `PLAYWRIGHT_MCP_OUTPUT_DIR` + `PLAYWRIGHT_MCP_CONFIG` active, or `--config="$QaConfig"` on `open`).
2. **Capture accessibility snapshot first** (`snapshot --filename="$QaOutput\snapshot-discovery.yml"` — use an absolute path inside `$QaOutput` because explicit `--filename` resolves against CWD, not `PLAYWRIGHT_MCP_OUTPUT_DIR`), scoping to relevant subtrees/selectors when supported. Sanitize before reading into agent context: keep **only** interaction element references (`e*`), semantic roles, verified accessible names, relevant states (`checked`, `disabled`, `focused`), and minimum page structure; strip form values, user-entered data, PII, client IDs, secrets, tokens, cookies, credentials, sensitive URL queries/dynamic path IDs, confidential page attributes/text, and raw network/console payloads.
3. **Identify relevant elements** via sanitized snapshot element references (`e*`) or accessible roles/labels.
4. **Execute requested interaction** (`click`, `fill`, `select`, `hover`, `press`) using element references or role locators — **avoid mouse coordinates** as the primary interaction method.
5. **Verify resulting state** via targeted sanitized snapshot inspection (including `focus-visible`, ARIA attributes, and verbatim business/sync status separation).
6. **Capture screenshots only when needed** (`screenshot --filename="$QaOutput\..."` if named explicitly, or automatic file inside `PLAYWRIGHT_MCP_OUTPUT_DIR`) for visual evaluation (layout, theme, contrast, typography, hairline border, logo usage, responsive state). Do not take a screenshot after every small step.
7. **Inspect console and outbound network safely** (`console`, `requests` have no `--filename` flag in `0.1.27` and emit to stdout): capture **both stdout and stderr** for each command into separate files inside `$QaOutput` via a local wrapper, never display or read raw files before redaction, apply **local redaction** first, and return only sanitized summaries to agent context (`BLOCKED` if wrapper/redactor is missing or fails). Avoid `request <index>` unless strictly necessary and locally redacted first. Never expose raw `requests`, raw `request <index>`, raw `console`, or raw recording artifacts to agent context (Sections G & H).

Do not repeat page navigations or dump raw DOM markup when not needed.

---

## F. Responsive Check

Use only the **7 official Web viewports** defined in `docs/03-engineering/UI-IMPLEMENTATION-PLAN.md` Section 9.1:

- `360px` (`bp360`)
- `400px` (`bp400`)
- `575px` (`bp575`)
- `768px` (`md`)
- `1024px` (`lg`)
- `1440 × 900` (`xl`)
- `1536px` (`2xl`)

Prioritize only the viewports affected by the change. Do **not** run all 7 viewports for minor edits that do not affect responsive layout.

- Keep the 7 official target widths unchanged; never invent replacement breakpoints.
- Whenever a target only defines width, record the **exact viewport dimensions (`width × height`)** used in every report.
- Use the exact same viewport height across screenshots intended for comparison; full-dimension standardization is a prerequisite for Stage E visual regression.
- Never claim pixel comparison validity if viewport height or environment differs.

---

## G. Evidence & Output Isolation Policy

- Assign a **unique Run ID** per QA run (timestamp + random/GUID suffix, never a reused fixed ID) and verify the external directory under `$env:TEMP` (`Join-Path $env:TEMP "AIVIS-Visual-QA\$RunId"`) does **not** already exist before creating it (no `-Force`; stop with `BLOCKED` on collision).
- Based on verified `@playwright/cli@0.1.27` behavior: `outputMode` is **not** supported (`0.1.27` schema has `outputDir`, not `outputMode`); `PLAYWRIGHT_MCP_OUTPUT_DIR` redirects **automatically named** outputs (`<auto>` snapshots, `screenshot` without `--filename`); explicit `--filename` resolves against **CWD** (so always pass an absolute path inside `$QaOutput`); and `requests`/`console` return stdout text (so Stage C runtime requires a verified local wrapper + redactor capturing **stdout and stderr** into `$QaOutput` — redirection alone does not make Stage C ready):

```powershell
# 1) Save existing env BEFORE inspecting or overwriting anything
$PrevOutputDir = $env:PLAYWRIGHT_MCP_OUTPUT_DIR
$PrevConfig = $env:PLAYWRIGHT_MCP_CONFIG

# 2) Audit all three config locations (global, workspace, existing PLAYWRIGHT_MCP_CONFIG)
$ConfigCandidates = @(
    (Join-Path $HOME ".playwright\cli.config.json"),
    ".playwright\cli.config.json"
)
if (-not [string]::IsNullOrWhiteSpace($PrevConfig)) {
    $ConfigCandidates += $PrevConfig
    if (-not (Test-Path -LiteralPath $PrevConfig -PathType Leaf)) {
        throw "BLOCKED: existing PLAYWRIGHT_MCP_CONFIG path cannot be accessed; manual inspection required."
    }
}

foreach ($CfgPath in ($ConfigCandidates | Select-Object -Unique)) {
    if (Test-Path -LiteralPath $CfgPath -PathType Leaf) {
        try {
            $Cfg = Get-Content -LiteralPath $CfgPath -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
        } catch {
            throw "BLOCKED: config '$CfgPath' cannot be safely parsed as JSON; manual inspection required."
        }
        $Ctx = $Cfg.browser.contextOptions
        if ($null -ne $Ctx -and ($Ctx.PSObject.Properties.Name -contains "recordVideo" -or $Ctx.PSObject.Properties.Name -contains "recordHar")) {
            throw "BLOCKED: recordVideo or recordHar found in '$CfgPath' without explicit approval."
        }
        if ($Cfg.PSObject.Properties.Name -contains "saveVideo") {
            throw "BLOCKED: schema-only key 'saveVideo' found in '$CfgPath'; manual inspection required (not proven active in 0.1.27)."
        }
    }
}

# 3) Generate unique Run ID & enforce collision guard (NO -Force)
$RunId = "vqa-{0}-{1}" -f (Get-Date -Format "yyyyMMdd-HHmmss"), ([guid]::NewGuid().ToString("N").Substring(0, 8))
$QaOutput = Join-Path $env:TEMP "AIVIS-Visual-QA\$RunId"
$QaConfig = Join-Path $QaOutput "playwright-cli.config.json"

if (Test-Path -LiteralPath $QaOutput) {
    throw "BLOCKED: output directory '$QaOutput' already exists; refusing to reuse or overwrite prior evidence."
}
New-Item -ItemType Directory -Path $QaOutput -ErrorAction Stop | Out-Null
# At runtime (only when Stage C is authorized), write {"outputDir": "<escaped $QaOutput>"} to $QaConfig (NO outputMode / saveVideo)

$SessionOpened = $false
try {
    try {
        $env:PLAYWRIGHT_MCP_OUTPUT_DIR = $QaOutput
        $env:PLAYWRIGHT_MCP_CONFIG = $QaConfig

        # Runtime examples (only after wrapper + redactor are built and verified in an authorized stage):
        # & playwright-cli -s="aivis-vqa-$RunId" open "http://127.0.0.1:8000/"
        # $SessionOpened = $true
        # $ReqOut = Join-Path $QaOutput "requests-raw.stdout.log"; $ReqErr = Join-Path $QaOutput "requests-raw.stderr.log"
        # $ConOut = Join-Path $QaOutput "console-raw.stdout.log";  $ConErr = Join-Path $QaOutput "console-raw.stderr.log"
        # & playwright-cli -s="aivis-vqa-$RunId" requests 1> $ReqOut 2> $ReqErr
        # & playwright-cli -s="aivis-vqa-$RunId" console  1> $ConOut 2> $ConErr
        # Run local redactor (if missing or fails -> throw "BLOCKED"); pass only sanitized summary to agent.
    }
    finally {
        if ($SessionOpened) {
            & playwright-cli -s="aivis-vqa-$RunId" close
        }
    }
}
finally {
    if ($null -ne $PrevOutputDir) { $env:PLAYWRIGHT_MCP_OUTPUT_DIR = $PrevOutputDir } else { Remove-Item Env:PLAYWRIGHT_MCP_OUTPUT_DIR -ErrorAction SilentlyContinue }
    if ($null -ne $PrevConfig) { $env:PLAYWRIGHT_MCP_CONFIG = $PrevConfig } else { Remove-Item Env:PLAYWRIGHT_MCP_CONFIG -ErrorAction SilentlyContinue }
}
```

- Keep `PLAYWRIGHT_MCP_OUTPUT_DIR` and `PLAYWRIGHT_MCP_CONFIG` active when running `open` and automatic-output commands (or pass `--config="$QaConfig"` on `open`). Use **nested `try/finally`**: the inner `finally` attempts to close **only** the current Run ID's named session (`$SessionOpened` guard; never `close-all`/`kill-all`), and the outer `finally` unconditionally restores previous environment values even if `close` throws a terminating error. Do **not** create runtime directories, wrappers, or CLI config files during documentation-only stages.
- For any explicit `screenshot --filename` or `snapshot --filename`, always use an **absolute path inside `$QaOutput`** (outside the repository) because CWD-relative paths would write into the repo.
- Never assume root `.gitignore` ignores Playwright artifacts; never add `.gitignore` rules or write QA evidence into the repository without separate explicit approval.
- Never overwrite existing user evidence or screenshots, and never auto-delete generated QA outputs or files not created by this skill.
- **Recording & Artifact Safety (`Default Off` — Verified `0.1.27`):** Keep all four distinct mechanisms separated:
  - **Trace recording:** `tracing-start` / `tracing-stop`.
  - **Session video recording:** `video-start` / `video-stop` and `browser.contextOptions.recordVideo`. (`saveVideo` is schema-only in `0.1.27` — not wired to `configFromCLIOptions`, not proven active; avoid adding it and flag for manual inspection if found.)
  - **HAR / Network recording:** `browser.contextOptions.recordHar` (sensitive network artifact, not video).
  - **User Interaction Recording / Code Generation:** `recording-start` / `recording-stop` (records browser user actions to generate Playwright code — not video; can capture inputs/actions in generated code).
  - Keep all four **disabled by default**, never enable them without explicit user approval or on sessions with client data, Original Evidence, real credentials, or confidential data, treat authorized outputs as **sensitive** inside external `$QaOutput` (never auto-delete, never store sensitive artifacts in repo), and never expose raw artifacts to agent context without safe sanitization (`BLOCKED` if unsafe).
- Never save screenshots containing credentials, tokens, cookies, secrets, `.env` values, PII, or client data.
- Report the exact external filesystem paths of all artifacts actually generated (keep per-Run-ID external directory and no auto-delete policy intact).

---

## H. Safety

- Target **local development URLs only** (`localhost` / `127.0.0.1`) by default. Never automate production or client environments without explicit written authorization.
- Use **synthetic test data and local test accounts only**.
- Avoid persistent-data mutations (`Delete`, `Submit`, `Send`, `Approve`, `Finalize`) unless the user explicitly authorizes the action and confirms an isolated local test database.
- Never use or send client **Original Evidence** or confidential industrial data to any AI provider/model (`ADR-001`, `EVIDENCE-STORAGE.md`, `SECURITY-AND-PRIVACY.md`).
- Never read, log, or display secrets, tokens, cookies, or `.env` files.
- Never save `storageState`/cookies to the repository or keep persistent browser profiles by default.
- Never use browser automation to bypass CAPTCHA, OTP, MFA/2FA, or security controls.
- **Outbound Network, Snapshot Sanitization & CLI Output Redaction:** Running on `localhost` / `127.0.0.1` does **not** guarantee all browser requests remain local. Use synthetic fixtures and mocks/stubs for external APIs, email, payments, analytics, and unnecessary third-party services; never send test data to production APIs.
  - **Snapshot Boundaries:** Preserve accessibility snapshot + `e*` element-reference workflows, exposing to agent context **only** `e*` references, semantic roles, verified accessible names, relevant states (`checked`, `disabled`, `focused`), and minimum page structure; sanitize or strip form values, user-entered data, PII, client IDs, secrets, tokens, cookies, credentials, sensitive URL queries/dynamic path IDs, confidential page text/attributes, and raw network/console payloads.
  - **Network & Console Stdout/Stderr Capture + Local Redaction (`v0.1.27`):** Distinguish `playwright-cli requests` (request list; URLs may still expose sensitive query params or dynamic path IDs, so **never assume it is safe**) from `playwright-cli request <index>` (detailed request data including headers, cookies, tokens, payloads). Because `requests` and `console` lack `--filename` on `0.1.27` and emit to stdout, Stage C runtime requires a verified local wrapper capturing **stdout and stderr** into separate files inside `$QaOutput` (never read raw files before redaction, never print raw output to terminal) plus **local redaction** before exposing **only** sanitized QA summaries (HTTP method, sanitized endpoint with dynamic identifying path segments scrubbed, and HTTP status). If wrapper or redactor is missing or fails, report **`BLOCKED`**. Never show raw `requests`, raw `request <index>`, raw `console`, raw traces, headers, cookies, `Authorization`, bearer tokens, signed URLs, sensitive queries, PII, or request/response bodies. Avoid `request <index>` unless strictly needed and locally redacted first.
  - **`PLAYWRIGHT_MCP_REDACT_URL_PARAMS` Status (`0.1.27`):** Verified present in `@playwright/cli@0.1.27` (`redactUrlParams` in config), explicitly documented as *"a convenience, not a security feature"*. It does **not** replace local redaction, does **not** guarantee stripping all sensitive data, and **never** authorizes raw network output in agent context.
  - **Stop Condition:** Keep all four distinct recording mechanisms off by default unless explicitly approved (Sections C & G): **Trace recording** (`tracing-start`/`tracing-stop`), **Session video recording** (`video-start`/`video-stop`, `browser.contextOptions.recordVideo`; `saveVideo` is schema-only / not proven active in `0.1.27`), **HAR/network recording** (`browser.contextOptions.recordHar` — sensitive network artifact, not video), and **User interaction recording / codegen** (`recording-start`/`recording-stop` — records actions/inputs into generated Playwright code, not video). Note `PLAYWRIGHT_MCP_SAVE_TRACE`/`PLAYWRIGHT_MCP_SAVE_VIDEO` do not exist in `0.1.27`. If safe pre-context redaction/wrapper cannot be guaranteed, any config cannot be safely parsed, unauthorized recording config is present, or an external request/artifact risks leaking sensitive data, stop immediately and report **`BLOCKED`**. Do not unilaterally intercept or block APIs if doing so alters app behavior outside test scope.
- Do not modify application source code during a QA inspection unless the user explicitly asked for fixes.
- If any browser step risks real business side effects, stop immediately and request authorization.

---

## I. Output

Every Visual QA report must distinguish statuses explicitly:

- **`PASS`** — Verified against SSOT with required evidence.
- **`FAIL`** — Reproducible defect observed with evidence.
- **`BLOCKED`** — Prerequisite, tool, server, or authorization missing.
- **`NOT TESTED`** — Out of scope or skipped in this run.

Report findings using the structured fields from `VISUAL-QA-AND-BROWSER-AUTOMATION.md` Section 6:
`Run ID`, `Agent`, `Page`, `Viewport`, `Theme`, `Scenario`, `Result`, `Finding`, `Evidence`, `Console`, `Network`, and `Recommendation`.

- Never claim all pages pass based on inspecting a single page.
- Never claim visual compliance from an accessibility snapshot alone.
- Never claim a full accessibility audit from a snapshot alone.

---

## J. Flutter Boundary

This skill applies **only to AIVIS Web (`aivis-web/`)**.

For **AIVIS Field Mobile (`aivis_mobile/`)**, use native Flutter QA tooling per `docs/03-engineering/FLUTTER-ENGINEERING.md`:

- `flutter analyze`
- `flutter test`
- Widget tests (including responsive `<360dp`, `390×844dp`, `>=600dp` and touch target `>=48dp` checks)
- Golden tests or integration tests when separately approved

Never run Playwright against the native Flutter application as if it were a web target.

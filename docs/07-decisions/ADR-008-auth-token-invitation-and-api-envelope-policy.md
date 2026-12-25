# ADR-008 — Authentication Token, Account Invitation & API Envelope Policy

- **ID:** `ADR-008` (`TD-02`, `TD-05`, `TD-06` — formalizes approved PAT, invitation, versioning, envelope, HTTP mapping, pagination, and auth/WO endpoint policies)
- **Date:** `2026-12-21`
- **Forward Baseline Approval:** `Approved` (`TD-02`, `TD-05`, `TD-06`: `Approved for Forward Baseline`)
- **Formal Technical Decision:** `Approved` *(user-approved via Consolidated `BD-03` Decision Register, `2026-12-21`; complements `TD-03` and `ADR-004` without closing `BD-04`)*
- **Implementation Authorization:** **`PARTIAL - Expanded Mobile Authentication VS1 Scope` (`2026-12-23`); source-code execution held until independent documentation review passes**
- **Verification Status:** `PARTIAL` — PAT foundation (device binding, TTL, device cap/issuer) passed the documented SQLite and isolated MySQL 8.4.3 feature tests, plus the isolated MySQL concurrency check. **Static Source Alignment (`2026-12-24`):** `aivis-web/app/Services/MobilePersonalAccessTokenIssuer.php:80` already issues exact Sanctum ability `'abilities' => ['field:mobile']` (no wildcard `*`), and `EnsureMobileFieldInspector.php:34` checks exact equality (`$abilities !== ['field:mobile']`); the earlier note claiming wildcard `*` was stale and has been corrected. `POST /api/v1/auth/logout`, unified `audit_logs` integration, and full end-to-end runtime verification of all auth flows remain `Not Yet Implemented / Not Yet Verified`.
- **Authorized Implementation Scope (`2026-12-23`, PARTIAL / VS1 Mobile Auth only):** `POST /api/v1/auth/login`; `POST /api/v1/auth/two-factor-challenge`; `POST /api/v1/auth/logout`; `GET /api/v1/auth/me`; Sanctum PAT issuance/device binding/validation (absolute TTL `90` days, maximum `3` active devices/account, exactly one ability `field:mobile`); `user_roles` + PHP Backed Role Enum mapping for mobile eligibility; nullable `users.deactivated_at` and mobile status checks; `mobile_auth_challenges` and its 5-minute/one-time/5-failure protocol; API-specific login/challenge rate limiters; protected mobile API guard for active/verified/eligible/ability checks; and only the minimal `auth.logout` event written to the existing unified `audit_logs` within the same transaction as current-PAT revocation.
- **Execution Gate:** This authorization update is a documentation/governance reconciliation only. No further source-code changes may occur until the updated documents pass independent read-only review. Database migrations must not be run against development or production without a separate explicit authorization. Tests, when authorized after the gate, must use isolated test databases with strict identity guards.
- **Explicitly Not Authorized:** Controlled Account Invitation (`TD-05`), Work Orders, synchronization, Evidence, complete RBAC/permission matrix, role-management UI, admin deactivation/reactivation workflow, revoke-all PAT/web-session implementation, general Audit Log module/viewer/taxonomy/retention, Visual Intelligence, and all other API endpoints. `OQ-07`, `BD-04`/`OQ-10`, `OQ-11`, `DD-06`/`GAP-08`, and unresolved unified audit schema details remain open.

---

## 1. Context

`TD-02`, `TD-05`, and `TD-06` were approved for forward baseline without numeric TTLs, device caps, pagination bounds, unified response/error envelopes, or confirmed `GET /api/v1/auth/me` scope. `BD-03` finalized those policy baselines for `/api/v1/*`.

---

## 2. Decision

### 2.1 API Versioning & Envelopes (`/api/v1/*`)
- **Base Path:** `/api/v1/*` (`TD-06`).
- **Common Success Envelope:** `{"data": ..., "meta": {"request_id": "uuid", "server_time": "ISO-8601"}}`; collection endpoints include `meta.pagination` (`current_page`, `per_page`, `total`, `last_page`).
- **Common Error Envelope:** `{"message": "...", "error_code": "...", "errors": {}, "meta": {"request_id": "uuid", "server_time": "ISO-8601"}}` — never leaks tokens, passwords, secrets, stack traces, or sensitive internal details. For the **five canonical conflict codes** (`IDEMPOTENCY_KEY_PAYLOAD_MISMATCH`, `WORK_ORDER_CANCELLED`, `WORK_ORDER_REASSIGNED`, `SESSION_ALREADY_SYNCED_PAYLOAD_MISMATCH`, `SESSION_CLIENT_UUID_PAYLOAD_MISMATCH` — see `ADR-006` / `API-CONTRACT.md` §1), HTTP `409` **must include** `meta.reconciliation_required: true|false` (`false` for `IDEMPOTENCY_KEY_PAYLOAD_MISMATCH`, `true` for the other four). Other non-canonical HTTP `409` cases (if permitted by contract) may include it optionally; HTTP `422` finalization may include tenant-safe `meta.missing_evidence_uuids`.
- **Pagination:** Default `page_size = 20`, maximum `100`, first page `1`; `page_size > 100` returns HTTP `422`.
- **HTTP Error Mapping:** `400` invalid request/header; `401` invalid/expired/revoked token or deactivated account; `403` authenticated without permission; `404` missing or tenant-hidden resource; `409` conflict / idempotency mismatch (**not** transient retry); `413` file exceeds size limit; `422` business/payload validation failure; `429` rate limit with `Retry-After` when relevant; `500`/`502`/`503` internal server or storage disruption.

### 2.2 Sanctum PAT Policy (`TD-02`)
- Absolute TTL: **`90` days** from issuance (no auto-extension from sync activity); expiration requires re-authentication.
- Device binding: 1 PAT per device (`device_id`, `device_name`).
- **Maximum `3` active devices per account;** a 4th device login is rejected until an existing device token is revoked.
- `POST /api/v1/auth/logout` revokes only the active device token (`data.revoked = true`, never returns token).
- Account deactivation (`ADR-004`) revokes all relevant sessions and tokens.
- Stored only via secure mobile storage (`TD-08` `flutter_secure_storage`); never written to application logs.

### 2.3 Controlled Account Invitation (`TD-05`)
- Signed invitation link bound to the recipient email address.
- **TTL: `72` hours**, **single-use**.
- Expired invitations must be re-issued through the official process. Public signup remains disabled (`TD-03`).

### 2.4 Auth & Work Order Endpoints (`/api/v1/*`)
- **`POST /api/v1/auth/login`:** Accepts `email`, `password`, `device_id`, `device_name`; returns `200` with PAT, `token_type: "Bearer"`, `expires_at` (`90` days), and user profile (roles follow official Role Enum). Failed logins must **not** leak whether an email exists.
- **`POST /api/v1/auth/logout`:** Bearer PAT; revokes current device PAT only; returns `200` with `data.revoked = true`.
- **`GET /api/v1/auth/me`:** Bearer PAT; returns server-side profile & role (never returns PAT); invalid/expired/revoked/deactivated → `401`. Endpoint-level authorization is still enforced separately on every route.
- **`GET /api/v1/work-orders`:** Supports `updated_since` & pagination (`20`/`100`); server enforces user/assignment/tenant filtering (client cannot supply `client_id` to broaden access).
- **`GET /api/v1/work-orders/{id}`:** Read-only detail per SSOT; enforces tenant/user authorization; `404` when absent or hidden.

---

## 3. Rationale & Consequences

- Establishes predictable, safe envelopes and explicit security limits (90d PAT, 3-device cap, 72h single-use invitation) without requiring refresh tokens in VS1.
- Keeps `TD-03` strictly limited to verified Fortify config and keeps `BD-04` (per-role 2FA enforcement) separate and open.

---

## 4. Dependencies & Unresolved Details

- **Dependencies:** `TD-03` (Fortify existing config), `ADR-004` (account deactivation & revocation), `BD-04` (per-role 2FA enforcement for Web & Mobile), `OQ-07` / `BD-02` (official Role Enum & sub-role access matrix).
- **Unresolved / Open Details:**
  - Complete official Role Enum strings & granular RBAC matrix (`TD-04` / `OQ-07`).
  - Specific per-endpoint rate-limit thresholds beyond Fortify defaults.
  - Exact technical implementation for multi-session/multi-token revocation on deactivation (`ADR-004` / `OQ-11`).
  - Audit retention / privacy / anonymization (`DD-06`).
  - Additional query filters if proven necessary later.
  - Complete runtime verification of API route behavior; the route scaffold now exists, but authentication handlers and endpoint behavior still require implementation and tests.

---

## 5. References

- [ADR-INDEX.md](./ADR-INDEX.md), [ADR-004](./ADR-004-account-deactivation-and-restrictive-fk.md), [ADR-006](./ADR-006-offline-sync-finalization-and-conflict-recovery.md), [ADR-007](./ADR-007-evidence-storage-signed-upload-and-annotation-policy.md)
- [AUTHENTICATION-AUTHORIZATION.md](../02-architecture/AUTHENTICATION-AUTHORIZATION.md), [API-CONTRACT.md](../02-architecture/API-CONTRACT.md), [SECURITY-AND-PRIVACY.md](../04-quality/SECURITY-AND-PRIVACY.md)
## 8. Ratified VS1 Mobile Authentication Decisions (`2026-12-22` to `2026-12-23`)

This section records the user-ratified mobile authentication policy that extends the original partial authorization. It does not close full RBAC, universal 2FA requirements, account administration, or general Audit Log governance.

1. **Eligibility:** only `staff` accounts with `field_inspector` among internal roles may authenticate to AIVIS Field. `client_representative` is ineligible; mixed internal + external role assignments are rejected fail-closed. Multi-role internal accounts remain allowed. Effective mobile identity is `role=field_inspector`, `account_type=staff`.
2. **Role persistence:** use pivot `user_roles`, unique `(user_id, role_slug)`, with the eight approved `RoleSlug` values enforced by PHP Backed Enum. `account_type` is derived from role classification.
3. **Email and account status:** email must be verified before either 2FA challenge or PAT issuance. Nullable `users.deactivated_at` indicates deactivation for mobile authentication. This does not implement the administrator deactivation/reactivation workflow or revoke-all behavior.
4. **Conditional 2FA:** if 2FA is enabled and confirmed, a second factor is mandatory before PAT issuance. If not enabled, this policy does not reject the account solely for lacking 2FA; universal/per-role mandatory 2FA remains `BD-04`/`OQ-10`.
5. **Challenge:** `POST /api/v1/auth/two-factor-challenge` accepts opaque challenge ID, method `totp` or `recovery_code`, and code. Challenge is database-backed, stores SHA-256 hash only, is bound to user/device, expires in 5 minutes, is one-time, and allows at most 5 failed attempts. Recovery codes are single-use. Rate limit is 5 requests/minute; separate challenge failure count does not reset with the limiter window.
6. **Challenge response:** password login for a 2FA-enabled/confirmed user returns `202 Accepted` with `challenge_id`, `verification_methods`, and `expires_at`, never a PAT. After successful second factor and fresh eligibility checks, return the normal login `200` response with PAT.
7. **PAT:** fixed 90-day lifetime, no refresh token or auto-extension in VS1, at most 3 active devices per account, same user/device relogin rotates PAT atomically, and exactly one Sanctum ability `field:mobile` (no wildcard).
8. **Device:** `device_id` is UUID v4 generated per installation and persisted in `flutter_secure_storage`; `device_name` is required, trimmed length 1–255, and descriptive only. Backend validates UUID v4.
9. **Rate limits:** API login 5 requests/minute by normalized email + IP; challenge endpoint 5 requests/minute by server-resolved `user_id` from the challenge record + IP, with an IP-only fallback bucket for invalid/unresolvable challenge IDs. Fortify/Web limiters remain unchanged.
10. **Fresh checks:** immediately before PAT issuance, re-check verified email, active account, eligible roles, no mixed internal/external roles, confirmed 2FA on challenge path, and bound device identity. Check active/verified/role eligibility and `field:mobile` ability on each protected mobile API request.
11. **Status responses on protected requests:** inactive/unverified/token invalid/expired/revoked → `401`; role ineligible or missing ability → `403`.
12. **Logout audit:** revoke only the current PAT and write minimal `auth.logout` event into unified `audit_logs` atomically. If audit insertion fails, roll back the revoke and do not report success. Never log raw PAT/hash, password, TOTP secret/code, or recovery code.


### 8.1 Decision Register — Explicit Ratification Index

| Decision ID | Ratified outcome |
| :--- | :--- |
| `DP-2FA-01` | If Field 2FA is enabled and confirmed, a second factor is mandatory before PAT issuance; this does not mandate 2FA universally. |
| `DP-2FA-02` | Add `POST /auth/two-factor-challenge`; opaque DB-backed one-time challenge, 5-minute TTL, max 5 failed attempts, TOTP/recovery code, device binding, and API throttling. |
| `DP-AUTH-03` | Record the minimal `auth.logout` event as part of mobile logout only. |
| `DP-AUTH-04` | Reuse unified `audit_logs`; revoke current PAT and write event atomically; never log credentials/tokens/secrets. |
| `DP-AUTH-05` | Verified email required before 2FA challenge or PAT issuance. |
| `DP-AUTH-06` | Only `staff` with `field_inspector` may use Field; reject mixed internal + `client_representative`; effective identity remains `field_inspector`/`staff`. |
| `DP-AUTH-07` | Add nullable `users.deactivated_at` and enforce mobile authentication status checks only; no admin deactivate/reactivate or revoke-all workflow. |
| `DP-AUTH-08` | Use `user_roles` pivot with unique `(user_id, role_slug)` and the eight-value PHP Backed Role Enum; derive `account_type`. |
| `DP-AUTH-09` | Login limiter: normalized email + IP; challenge limiter: server-resolved `user_id` from challenge + IP, with IP-only fallback for unresolved challenge; each 5/minute. |
| `DP-AUTH-10` | Store only SHA-256 challenge hash; bind user/device; 5-minute expiry, single-use, max 5 failures, atomic/replay-safe verification. |
| `DP-AUTH-11` | Each Field PAT has exactly one Sanctum ability `field:mobile`; no wildcard. |
| `DP-AUTH-12` | Login returns `202` challenge without PAT when 2FA is active; successful challenge returns the normal `200` PAT response. |
| `DP-AUTH-13` | Device ID is UUID v4 persisted securely; device name 1–255 trimmed; same-device PAT rotates atomically; max three active devices. |
| `DP-AUTH-14` | PAT fixed TTL 90 days; no refresh token or automatic extension in VS1; re-login after expiry. |
| `DP-AUTH-15` | Re-check eligibility and device binding immediately before PAT issuance; invalidate challenge/no PAT if checks fail. |
| `DP-AUTH-16` | Re-check active status, verified email, eligible role, and `field:mobile` on each protected mobile request, subject to the explicit logout exception below. |
| `DP-AUTH-17` | Logout still requires `auth:sanctum` + `field:mobile` ability but bypasses only dynamic account-eligibility checks, so the user can revoke the current PAT after deactivation/role removal/email-status change. |
| `DP-AUTH-18` | Check the three-device cap before issuing a 2FA challenge and re-check atomically under row lock immediately before PAT issuance. A device already identified as fourth at pre-check gets neither challenge nor PAT; if capacity is consumed concurrently after challenge issuance, final check returns `400 DEVICE_LIMIT_REACHED`, invalidates the challenge, and issues no PAT. |
### Implementation Dependencies Still Open
- Exact login HTTP/error-code mapping for unverified, deactivated, or mobile-ineligible accounts while preserving non-disclosure of account existence/2FA state.
- Logout eligibility exemption is resolved by `DP-AUTH-17`: route uses `auth:sanctum` + `field:mobile` ability, but skips only the dynamic eligibility guard. No further decision is pending for logout middleware composition.
- **Ratified `2026-12-24` Unified `audit_logs` Foundation for `auth.logout`:** `actor_type VARCHAR(32) NOT NULL`, `action VARCHAR(64) NOT NULL`, `entity_type VARCHAR(64) NOT NULL`, `client_id BIGINT UNSIGNED NULL` (FK deferred until `clients` table exists; `NULL` for internal staff logout; no `clients` table created), `correlation_id CHAR(36) NULL` (`NULL` for standalone `auth.logout`), `ip_address VARCHAR(45) NULL`, `user_agent TEXT NULL`, `target_user_id BIGINT UNSIGNED NULL` (`FK -> users.id ON DELETE RESTRICT`), no `updated_at`/`deleted_at`, `auth.logout` `context_json` v1 = `{"schema_version": 1, "channel": "mobile_api"}` (no extra fields, no secrets; `JSON_SCHEMA_VALID` CHECK deferred to MySQL `8.4.3`), and optional `?string $requestId = null` on `MobileApiResponse::success()` so `audit_logs.request_id` matches `meta.request_id`.
- **Still Open:** JSON Schema contracts for `D5.5` and `OQ-11` event families; MySQL `8.4.3` verification of `CHECK (JSON_SCHEMA_VALID(...))`; retention/anonymization (`DD-06`/`GAP-08`); `OQ-07`/`ES-OPEN-10` (`OPEN / PARTIAL`); `ES-OPEN-11`; `BD-04`/`OQ-10` universal/per-role 2FA mandate; and `OQ-11` administrative deactivation/revoke-all mechanics.

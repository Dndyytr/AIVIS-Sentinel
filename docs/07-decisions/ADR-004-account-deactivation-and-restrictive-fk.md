# ADR-004 — Account Deactivation and Restrictive Foreign Keys

- **ID:** `ADR-004` (`OQ-11` — policy direction only)
- **Date:** `2026-12-20`
- **Forward Baseline Approval:** `Approved — Architecture Direction`
- **Formal Technical Decision:** `Approved` *(Decision C — `BD-03`, policy direction; extended by ratified `OQ-11` operational policies synchronized in `v1.36.1`)*
- **Implementation Authorization:** **`Implementation Not Authorized`**
- **Verification Status:** `Not Yet Verified` *(existing starter route `DELETE /settings/profile` and `ProfileController::destroy()` remain untouched)*

---

## 1. Context

Starter-kit `aivis-web/routes/settings.php:16` currently exposes `DELETE /settings/profile` (`profile.destroy`), and `ProfileController.php:55` executes **`$user->delete()`** (hard delete). `User.php` currently lacks `SoftDeletes`, `deactivated_at`, `account_type`, `role`, and `client_id`. Hard deletion risks either foreign-key failure or destroying historical attribution across `audit_logs`, `inspection_sessions`, `findings`, `technical_reviews`, `result_revisions`, `reinspection_requests`, and other actor references.

---

## 2. Decision

1. **Hard-delete via `DELETE /settings/profile` is not the applicable account-deletion mechanism for AIVIS Sentinel.**
2. Accounts use a **deactivation** mechanism instead of ordinary deletion.
3. Deactivation uses an explicit marker such as **`deactivated_at`** (exact schema/implementation details follow later approved decisions).
4. Deactivation must include **revoking all relevant sessions and tokens**, not only the currently active device/session.
5. Historical relations requiring user identity attribution must be protected against accidental deletion using **`ON DELETE RESTRICT`** or **`NO ACTION`** — **not** `CASCADE DELETE`.

---

## 3. Alternatives Evaluated

| Option | Summary | Putusan |
| :--- | :--- | :--- |
| **Hard delete (`DELETE /settings/profile`)** | Physically remove `users` rows. | Rejected — destroys attribution or breaks FK integrity. |
| **Laravel `SoftDeletes` (`deleted_at`)** | Global-scope hiding of deleted rows. | Not selected as primary mechanism — risks hiding historical actors from standard relation queries. |
| **Explicit account deactivation (`deactivated_at`) + `RESTRICT`/`NO ACTION` FK** | Keep historical rows readable while blocking login and revoking sessions/tokens. | **Approved (`ADR-004`).** Cleanly separates active access from historical identity preservation. |
| **Deactivation request workflow / Data anonymization** | Optional approval workflow / privacy erasure process. | Left open (not assumed / anonymization remains under `DD-06`). |

---

## 4. Ratified `OQ-11` Operational Policies & Remaining Open Technical Questions

### 4.1 Ratified `OQ-11` Policy Decisions (`v1.35`/`v1.36.1` — `Implementation Not Authorized`)

Subsequent user-ratified decisions resolved the policy questions below without altering existing `ADR-004` principles:

- **`system_administrator`** is the exclusive actor for deactivation and reactivation of Staff and Client accounts.
- VS1 does **not** include an in-app deactivation or reactivation request workflow.
- Reactivation requires the deactivation reason to have been resolved.
- Account deactivation **revokes all Sanctum PATs across devices**.
- **All Web sessions across browsers/devices are invalidated** on account deactivation.
- Subsequent API authentication using revoked credentials returns **HTTP `401`**.
- Deactivation of one user does **not** revoke or affect other users' sessions.
- Previous sessions and tokens are **not** restored after reactivation; fresh authentication is required.
- **Local unsynced mobile inspection data is not automatically erased** because server-side credentials are revoked.
- Active Work Orders and incomplete Inspection Sessions remain preserved.
- Pending review/approval is **not** automatically approved or rejected.
- Incomplete assignments require explicit review and reassignment by `system_administrator`.
- When an incomplete assignment has **no suitable replacement**, it remains **pending** until a legitimate authorized assignment is available.
- Client account deactivation does **not** deactivate its Client Company or associated data/work.
- Reassignment must preserve all **five SoD rules** and assignment history.
- Account deactivation and reactivation use the unified **`audit_logs`** event model (`ACCOUNT_DEACTIVATED` / `ACCOUNT_REACTIVATED`, with nullable `target_user_id` FK `-> users.id ON DELETE RESTRICT`).

### 4.2 Remaining Open / Unresolved Technical Questions (`OQ-11`)

Approval of these policy decisions does **not** close technical implementation questions. The following remain **unresolved / open**:

- Exact token and multi-session invalidation implementation (`TD-02` / Sanctum PAT & Web sessions).
- Audit storage and technical details not yet fully specified (including `OQ-11` JSON Schema contract per payload family, unratified column string lengths, `clients.id` type, collation, and runtime verification).
- Retention, privacy, and data anonymization policy — remains separate under **`DD-06`** (`GAP-08`).
- Any other technical question that remains genuinely unresolved across `OPEN-QUESTIONS.md`.

*Boundary:* Do **not** alter routes, controllers, models, migrations, or foreign keys until explicit `Implementation Authorization` is granted.

---

## 5. References

- [ADR-INDEX.md](./ADR-INDEX.md)
- [AUTHENTICATION-AUTHORIZATION.md](../02-architecture/AUTHENTICATION-AUTHORIZATION.md)
- [DATABASE-DESIGN.md](../02-architecture/DATABASE-DESIGN.md)
- [DATA-DICTIONARY.md](../02-architecture/DATA-DICTIONARY.md)
- [OPEN-QUESTIONS.md](../99-project-control/OPEN-QUESTIONS.md)

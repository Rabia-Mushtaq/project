# Offline Mode Plan

## Goal

Make CogniVoice usable offline for all features except voice-based stress prediction. The HuBERT/WavLM Stress Predictor remains online-only because the model and prediction endpoint run on the backend.

## User Decision

Offline sign-in mode: **restore previous session only**.

- Users can continue using the app offline if they have already signed in successfully before and a valid local session/profile cache exists.
- Login and registration still require backend connectivity.
- The app should not allow a brand new sign-in while offline.

## Current State Summary

The codebase already has local-first pieces, but cold-start offline access is blocked by authentication and sync behavior.

### Already Partially Offline

- Tasks are stored in local SQLite and queued in `sync_outbox` (`lib/data/repositories/task_repository.dart`, `lib/data/services/local_db_service.dart`).
- Stress logs, feedback, and daily plans have local SQLite tables and outbox sync support (`lib/data/repositories/stress_repository.dart`, `lib/data/repositories/feedback_repository.dart`, `lib/data/repositories/daily_plan_repository.dart`).
- Dashboard has a local productivity formula fallback when backend dashboard stats are unavailable (`lib/features/dashboard/controllers/dashboard_controller.dart`, `lib/core/utils/productivity_formula.dart`).
- Analytics and history views read local daily plan metrics (`lib/features/analytics/views/analytics_view.dart`, `lib/features/analytics/views/history_view.dart`).

### Current Blockers

1. **Cold-start session restore requires backend**
   - `AuthController.restoreSession()` calls `/auth/me` when a token exists.
   - Any exception currently marks the user unauthenticated.
   - Result: previously signed-in users cannot enter the app offline after restart.
   - Files: `lib/features/auth/controllers/auth_controller.dart`, `lib/data/repositories/auth_repository.dart`, `lib/data/services/api_service.dart`, `lib/routes/app_router.dart`.

2. **No cached user identity**
   - `TokenStorage` stores only access and refresh tokens.
   - No cached `user_id`, name, email, or role.
   - Local data is user-scoped; without a bound user ID, local repositories cannot safely load user data.
   - Files: `lib/data/services/token_storage.dart`, `lib/data/models/user_model.dart`, `lib/data/services/local_db_service.dart`.

3. **Repositories block on sync/network timeouts**
   - Many repository reads/writes call `sync()` directly.
   - API calls use 8 second timeouts, which makes offline use slow.
   - `SyncService` checks device connectivity, not backend reachability.
   - Files: `lib/data/services/api_service.dart`, `lib/data/services/sync_service.dart`, repository classes.

4. **Startup ordering and reload gaps**
   - Controllers are created before auth restore binds user IDs.
   - Dashboard and analytics are not explicitly refreshed after auth bind.
   - File: `lib/main.dart`.

5. **Voice prediction is backend-dependent**
   - Voice recording can be captured locally, but prediction uploads audio to `/predict-stress`.
   - This must remain online-only, but it needs clearer offline UX.
   - Files: `lib/features/stress_assessment/controllers/stress_assessment_controller.dart`, `lib/features/stress_assessment/views/voice_recording_view.dart`, `lib/data/services/api_service.dart`.

6. **Non-durable or inconsistent local state**
   - `ProductivityRepository` is in-memory mock data and is lost on restart.
   - Theme mode is not persisted.
   - README/AGENTS/auth.md contain stale statements about auth/offline behavior.

## Proposed Offline Architecture

### 1. Cached Session Restore

Implement restore-session-only offline access.

- Add cached user profile storage in secure storage or local DB. Recommended: secure storage alongside tokens.
- Cache minimal user fields: `user_id`, `email`, `full_name`, `role`, `student_id`.
- Add `UserModel.toJson()` and cache read/write/clear helpers.
- Update `restoreSession()` flow:
  - No token: unauthenticated.
  - Token exists: attempt `/auth/me`.
  - Success: save cached user, set authenticated, bind user, start sync.
  - 401 or invalid refresh: clear tokens and cached user, set unauthenticated.
  - Network/timeout/socket failure: if cached user exists, restore authenticated offline session using cached user; do not clear tokens. If no cached user exists, set unauthenticated with an appropriate message.

### 2. Auth and Network Error Classification

Distinguish network failures from authentication failures.

- Add typed exceptions or explicit checks for `SocketException`, `TimeoutException`, `ClientException`, and HTTP 401/403 auth failures.
- Ensure refresh-token network failure does not clear tokens.
- Keep login/register backend-required and show clear offline errors.

### 3. Local-First Repository Behavior

Make local reads and writes immediate.

- Read local SQLite first and return local data even when backend is unavailable.
- Write local SQLite and enqueue outbox first; return success to UI.
- Attempt sync in background when backend is reachable.
- Avoid calling blocking sync on every UI read.
- Keep outbox as the source of pending backend changes.

### 4. Backend Reachability and Sync

Improve sync so offline mode does not feel frozen.

- Add a lightweight backend reachability check with short TTL, or handle fast network failure paths.
- `SyncService` should sync on startup for authenticated/cached sessions and on connectivity restoration.
- Consider probing backend health before bulk sync.
- Ensure `SyncService.dispose()` is used where appropriate.

### 5. Startup and Controller Reload

Ensure cached sessions bind data correctly.

- After cached or online session restore, set user IDs on all user-scoped repositories.
- Reload tasks, daily plan, feedback, dashboard, and analytics/profile data.
- Avoid stale dashboard/analytics state caused by pre-auth initialization.

### 6. Voice Stress Analysis UX

Keep voice prediction online-only, but make the limitation explicit.

- Before upload, check connectivity/backend availability.
- If offline, show a clear message: voice stress analysis requires internet/backend connection; other features remain available offline.
- PSS-4 questionnaire should still work offline and save local results.
- Optional future improvement: queue failed voice recordings/prediction requests for later retry. This is not required for the first offline pass.

### 7. Durable Local Data Improvements

Improve persistence for a true offline experience.

- Persist theme mode locally.
- Consider persisting productivity logs/recommendations instead of in-memory mock lists.
- Ensure daily plan, tasks, stress logs, and feedback are fully available from local DB for the cached user.

### 8. UI Indicators

Add small, non-intrusive offline indicators.

- Show cached/offline session status where useful.
- Show sync pending/last synced/error state if feasible.
- Keep indicators subtle and avoid blocking normal local workflows.

## Files Expected To Change During Implementation

- `lib/features/auth/controllers/auth_controller.dart`
- `lib/data/repositories/auth_repository.dart`
- `lib/data/services/token_storage.dart`
- `lib/data/services/api_service.dart`
- `lib/routes/app_router.dart`
- `lib/main.dart`
- `lib/data/services/sync_service.dart`
- `lib/data/services/local_db_service.dart`
- `lib/data/repositories/task_repository.dart`
- `lib/data/repositories/stress_repository.dart`
- `lib/data/repositories/feedback_repository.dart`
- `lib/data/repositories/daily_plan_repository.dart`
- `lib/data/repositories/productivity_repository.dart` (if made durable)
- `lib/features/dashboard/controllers/dashboard_controller.dart`
- `lib/features/profile/controllers/profile_controller.dart`
- `lib/features/stress_assessment/controllers/stress_assessment_controller.dart`
- `lib/features/stress_assessment/views/voice_recording_view.dart`
- `README.md`
- `AGENTS.md`
- `auth.md`

## Testing Checklist

- Restore session offline with valid token and cached user: app enters authenticated local mode.
- Restore session online: `/auth/me` refreshes cached user and starts sync.
- Restore session with expired/invalid token and failed refresh: clear session and route to login.
- Login/register offline: show clear backend-required error; no false authenticated state.
- Tasks: create/edit/delete/complete/timer offline, then sync when backend returns.
- Daily plan: load/save/edit offline using cached user ID.
- Stress logs: PSS-4/offline-saved metadata persists locally and syncs later.
- Voice analysis offline: show online-required message; no crash; no blocking of other features.
- Dashboard: local productivity fallback works without backend.
- Analytics/history: render from local daily metrics offline.
- Feedback: submit and view offline.
- Theme/profile: cached user and theme persist across restart.

## Risks and Decisions

- **Revoked account/token**: cached offline session may remain usable until next successful online check. This is an accepted tradeoff for restore-only offline access.
- **Cached profile security**: store minimal profile data; avoid caching passwords. Tokens already live in secure storage.
- **Conflict resolution**: current outbox uses upsert push/pull with timestamps; complex conflicts may need clearer rules.
- **Productivity logs**: currently in-memory mock data; full offline parity requires local persistence.
- **Voice recordings**: storing audio for later retry adds storage/privacy complexity; initial implementation can keep prediction online-only with clear messaging.

## Recommended First Implementation Slice

1. Cached user profile + offline-safe `restoreSession()`.
2. Bind user IDs and reload controllers on restore.
3. Make repository reads/writes non-blocking when offline.
4. Add offline UX for voice prediction.
5. Update docs and tests.

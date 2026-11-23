# CogniVoice Authentication Architecture

## Status

This document defines the recommended login and signup architecture for CogniVoice. It is a design specification, not yet an implemented feature.

Mock authentication has been removed from the Flutter app. The current app uses local guest-only access with no login, registration, OTP, tokens, backend user model, or protected endpoints. Implement the architecture below before treating the app as secure or multi-user.

## Decision

Use **backend-owned JWT authentication** with the existing FastAPI and SQLite backend.

This is the best fit because:

- The backend already exists and owns persistent task and productivity data.
- The app is designed for local and LAN use, with no required cloud dependency.
- Flutter can keep its current `provider` state management.
- Every backend endpoint can enforce identity and ownership directly.

Avoid Firebase, Supabase, Auth0, or Clerk for the current FYP scope. They introduce external services and would duplicate the existing FastAPI backend.

## Target architecture

```text
Flutter app
  -> AuthController (Provider)
  -> AuthRepository
  -> ApiService with Authorization: Bearer <token>
  -> FastAPI auth dependency
  -> SQLite users table

Protected data request:
Flutter -> FastAPI /tasks or /dashboard
       -> get_current_user(token)
       -> service query filtered by user_id
       -> user-specific response
```

The client never decides access. The backend validates every request and applies user ownership rules.

## Recommended stack

### Backend

- `PyJWT` or `python-jose` for JWT encoding and decoding.
- `argon2-cffi` for password hashing, or `bcrypt` if preferred.
- FastAPI `OAuth2PasswordBearer` for Bearer token extraction.
- `python-multipart`, already present, for OAuth2 form login.
- Keep existing raw `sqlite3` unless the project is migrated to SQLAlchemy.

### Flutter

- Keep `provider` for auth state.
- Add `flutter_secure_storage` for access and refresh tokens.
- Keep the existing `http` package and add headers centrally in `ApiService`.
- Add route guards in `AppRouter`.
- Keep `intl`, `google_fonts`, and current UI packages unchanged.

## Data model

Add a `users` table in `backend/database.py`:

| Column | Type | Notes |
|---|---|---|
| `user_id` | `TEXT PRIMARY KEY` | UUID string |
| `email` | `TEXT UNIQUE NOT NULL` | Stored lowercase |
| `full_name` | `TEXT NOT NULL` | Display name |
| `password_hash` | `TEXT NOT NULL` | Argon2id or bcrypt hash |
| `role` | `TEXT NOT NULL DEFAULT 'user'` | `user`, `researcher`, or `admin` |
| `student_id` | `TEXT` | Optional, for student accounts |
| `is_active` | `INTEGER NOT NULL DEFAULT 1` | Allows disabling accounts |
| `created_at` | `TEXT NOT NULL` | ISO timestamp |
| `updated_at` | `TEXT` | ISO timestamp |

Add `user_id` ownership columns to:

- `tasks`
- `daily_task_entries`

Every task and daily entry query must include `WHERE user_id = ?`.

For an existing local database, use guarded migrations in `init_db()` similar to the current `timer_started_at` migration.

## Backend endpoints

Add an auth router in `backend/routers/auth.py` and register it in `backend/main.py`.

### Public endpoints

- `POST /auth/register`
  - Accepts email, password, full name, role, and optional student ID.
  - Validates email format and password strength.
  - Rejects duplicate email.
  - Stores only a password hash.

- `POST /auth/login`
  - Uses OAuth2 password form or JSON credentials.
  - Loads user by lowercase email.
  - Verifies password hash.
  - Returns access token, refresh token, token type, and user profile.
  - Uses the same generic error for wrong email or password.

- `POST /auth/refresh`
  - Accepts a valid refresh token.
  - Returns a new access token.
  - If refresh rotation is used, invalidates the old refresh token.

- `POST /auth/forgot-password`
  - Only enable when a real email service exists.
  - Generate a hashed, short-lived reset token.

- `POST /auth/reset-password`
  - Accepts reset token and new password.
  - Invalidates the token after use.

### Protected endpoints

- `GET /auth/me`
  - Returns the current user from the JWT.

- `POST /auth/logout`
  - Revokes the current refresh token or session.

All existing `/tasks`, `/dashboard`, `/daily-entries`, and `/predict-stress` endpoints become protected.

## Token design

Use short-lived access tokens and longer-lived refresh tokens.

- Access token lifetime: 15 to 30 minutes.
- Refresh token lifetime: 7 days.
- Signing algorithm: `HS256` for a single local backend, or `RS256` if multiple services are added later.
- Secret source: environment variable, for example `COGNIVOICE_SECRET_KEY`.
- Never commit the secret to Git.
- Store only an opaque identifier or hashed token if refresh tokens are persisted.
- Include `sub` as the `user_id` and `exp` as expiry.
- Optionally include `role`, but do not trust role for data ownership without backend lookup.

For a simpler FYP implementation, access token plus refresh token in SQLite is sufficient.

## Backend implementation map

| File | Change |
|---|---|
| `backend/config.py` | Add secret key, token expiry settings, and optional reset token expiry |
| `backend/requirements.txt` | Add JWT and password hashing packages |
| `backend/database.py` | Add `users`, optional `refresh_tokens`, and `user_id` migrations |
| `backend/models/user_schemas.py` | Add register, login, token, and user response schemas |
| `backend/routers/auth.py` | Add register, login, refresh, logout, and me endpoints |
| `backend/services/auth_service.py` | Hash passwords, verify passwords, create and decode tokens |
| `backend/services/task_service.py` | Filter all task queries by `user_id` |
| `backend/services/daily_entry_service.py` | Filter all daily entry queries by `user_id` |
| `backend/services/dashboard_service.py` | Calculate dashboard metrics for current user only |
| `backend/routers/tasks.py` | Add `current_user` dependency to every route |
| `backend/routers/stress.py` | Add `current_user` dependency and optional per-user request logging |
| `backend/routers/dashboard.py` | Add `current_user` dependency |
| `backend/routers/daily_entries.py` | Add `current_user` dependency |
| `backend/main.py` | Include auth router and tighten CORS |

## Flutter implementation map

| File | Change |
|---|---|
| `pubspec.yaml` | Add `flutter_secure_storage` |
| `lib/core/constants/api_constants.dart` | Add auth endpoint URIs |
| `lib/data/services/api_service.dart` | Add Bearer header and 401 refresh handling |
| `lib/data/repositories/auth_repository.dart` | Replace mock users with backend auth calls |
| `lib/features/auth/controllers/auth_controller.dart` | Add auth status, session restore, refresh, and logout |
| `lib/features/auth/views/login_view.dart` | Remove prefilled credentials and consume `errorMessage` |
| `lib/features/auth/views/register_view.dart` | Pass password to the repository |
| `lib/features/auth/views/forgot_password_view.dart` | Remove demo OTP or connect to real reset endpoints |
| `lib/features/auth/views/welcome_view.dart` | Route based on auth state |
| `lib/routes/app_router.dart` | Add guarded routes and redirect unauthenticated users |
| `lib/main.dart` | Restore session before showing the app |
| `lib/core/widgets/app_drawer.dart` | Show identity and role from `/auth/me` |

## Auth state model

Use a single enum in `AuthController`:

```dart
enum AuthStatus { unknown, authenticated, unauthenticated, guest }
```

App startup flow:

1. `AuthStatus.unknown` while checking secure storage.
2. If no token, set `unauthenticated`.
3. If token exists, call `/auth/me`.
4. On success, set `authenticated`.
5. On 401, try refresh.
6. If refresh fails, clear storage and set `unauthenticated`.

## Route guard policy

Public routes:

- Splash
- Onboarding
- Welcome
- Login
- Register
- Forgot password
- Privacy policy
- Terms and conditions

Protected routes:

- Main shell
- Dashboard
- Voice recording
- PSS-4 survey
- Assessment result
- Tasks
- Task detail
- Analytics
- History
- Recommendations
- Breathing exercise
- Profile
- Feedback
- Settings

`AppRouter` must redirect protected routes to login when the user is unauthenticated.

## Guest mode

Choose one policy before implementation:

### Option A, remove guest mode

Delete the guest button and require login or signup. This is simpler and safer.

### Option B, keep guest mode

Create a real anonymous backend user with a generated email such as `guest_<uuid>@local`. Store its token in secure storage and isolate its data by `user_id`.

Do not use a shared global guest account.

## Password policy

- Minimum length: 8 characters.
- Require at least one letter and one number.
- Reject common weak passwords where practical.
- Store only Argon2id or bcrypt hashes.
- Never log passwords or tokens.
- Never hardcode demo passwords in the app.
- Use generic login errors to avoid user enumeration.

## Security requirements

- Use HTTPS for deployed environments. LAN HTTP is acceptable only for local development.
- Restrict CORS to known origins instead of `"*"`.
- Avoid `allow_credentials=True` with wildcard origins.
- Add rate limiting to login and register endpoints.
- Add ownership checks on every task, entry, and dashboard query.
- Return `401` for invalid or expired tokens.
- Return `403` for authenticated users who lack permission.
- Add token expiry and refresh revocation.
- Avoid raw exception body text in production error responses.
- Add tests for register, login, wrong password, duplicate email, expired token, and cross-user access denial.

## Implementation phases

### Phase 1, backend foundation

- Add dependencies and configuration.
- Add `users` table and token tables.
- Add auth schemas, service, and router.
- Implement register and login.
- Implement `get_current_user`.

### Phase 2, data ownership

- Add `user_id` to task and daily entry tables.
- Migrate existing local rows to a default user for development.
- Filter all service queries by current user.
- Update dashboard aggregation to current user only.

### Phase 3, Flutter integration

- Add secure storage.
- Replace mock auth repository.
- Add Authorization header to `ApiService`.
- Restore session on startup.
- Add route guards.
- Remove hardcoded credentials and fake OTP.

### Phase 4, hardening

- Add refresh token rotation and logout revocation.
- Add password reset with real email delivery.
- Restrict CORS.
- Add HTTPS configuration.
- Add auth and authorization tests.

## Verification checklist

- New user can register and log in.
- Wrong password is rejected.
- Duplicate email is rejected.
- Token is stored in secure storage, not plain text.
- App restores login after restart.
- Protected routes redirect when logged out.
- Every API request includes `Authorization: Bearer <token>`.
- User A cannot read, edit, or delete User B tasks.
- Dashboard only shows the current user's data.
- Expired tokens are refreshed or rejected.
- Logout clears local tokens and revokes server-side session state.

## Final recommendation

If authentication is added later, implement it in the backend first, then connect Flutter. Keep the current Provider structure and `http` client, but add a real auth repository rather than a mock. Until then, CogniVoice should be treated as local guest-only.

```text
FastAPI owns identity.
SQLite stores hashed credentials and user-owned records.
JWT proves identity on every request.
Flutter stores tokens securely and guards navigation.
All data queries are scoped by user_id.
```

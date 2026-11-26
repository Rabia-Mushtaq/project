# CogniVoice Database and Offline Architecture

> This file is an older architecture note. The current database tables, schemas, and queries are documented in [database.md](database.md).

## Purpose

This document defines the required database and offline-working architecture for CogniVoice. It is based on the current Flutter + FastAPI + SQLite implementation and the required data scope: stress predictions, task management, and user feedback.

## Current State

### Backend

- SQLite database: `backend/cognivoice.db`.
- Existing persistent tables: `tasks`, `daily_task_entries`.
- Task CRUD, timer state, dashboard, and daily-entry endpoints use SQLite.
- Stress prediction endpoint `POST /predict-stress` returns `stress_label`, `confidence_score`, `model_name`, and `audio_duration_seconds`; it does not persist prediction records.
- No feedback table or feedback API exists.

### Flutter

- `TaskRepository` is backend-first with an in-memory cache and mock fallback. Task data is not durably persisted on-device.
- `StressRepository` stores stress logs in memory only.
- `FeedbackRepository` stores feedback in memory only and seeds mock feedback.
- `DailyPlanRepository` stores daily plan state as local JSON via `path_provider`. This is local persistence, but not a database and not part of a sync system.
- `pubspec.yaml` includes `path_provider`; it does not include a local database package such as `drift`, `sqflite`, `isar`, or `hive`.

### Gaps Against Required Scope

| Required data | Current state | Required change |
|---|---|---|
| Stress label, AI confidence, date and time | Returned by backend, kept in memory only | Persist in local device DB and backend DB |
| All about tasks | Persisted in backend SQLite; not durably offline on device | Persist in local device DB with sync |
| Feedbacks | In-memory mock only | Persist in local device DB and backend DB |

## Target Architecture

Use a local-first, syncable architecture.

```text
Flutter UI / Controllers (Provider)
                |
        Repositories
          /      \
 Local SQLite DAOs  Remote FastAPI client
          \      /
        Sync Service
                |
        Backend SQLite
```

### Principles

- **Local device database is the UI source of truth.** Screens read from local SQLite, not directly from network responses.
- **Writes are local-first.** Create, update, and delete operations write to local SQLite immediately and enqueue a sync event.
- **Sync is eventual.** When the backend is reachable, the app pushes pending outbox events and pulls remote changes.
- **Backend database is the durable remote store.** It preserves records across reinstalls/devices and supports future multi-user auth.
- **No mock fallback as data source.** Mock data may be used only for isolated tests or development fixtures, never as runtime fallback that masks missing persistence.

## Technology Selection

### Recommended Flutter Local Database

Use **Drift** with `sqlite3_flutter_libs` and `path_provider`.

Reasoning:

- Typed tables and queries fit existing Dart models.
- Explicit schema migrations are safer than ad-hoc JSON/file storage.
- SQLite supports relational task/stress/feedback records and sync metadata.
- Works well for local-first offline queues.

Alternative: `sqflite` is acceptable if the team prefers handwritten SQL and simpler dependencies. Drift is preferred for maintainability.

### Backend Database

Keep **SQLite** for the current FYP scope. Add proper tables, timestamps, and optional future `user_id` columns. Migration to PostgreSQL can be done later if multi-user/cloud deployment becomes a requirement.

## Required Data Model

All timestamps should be stored as UTC ISO-8601 strings. Display conversion to local time happens in the UI.

### 1. Stress Logs

Required by product scope: stress label, AI confidence, date and time.

Recommended table: `stress_logs`

| Column | Type | Required | Notes |
|---|---|---:|---|
| `stress_id` | TEXT PK | Yes | Stable UUID/ID generated on device or backend |
| `stress_label` | TEXT | Yes | `Low Stress`, `Medium Stress`, `High Stress` or normalized enum |
| `confidence_score` | REAL | Yes | 0-100 or 0-1; choose one and document consistently |
| `recorded_at` | TEXT | Yes | Date and time when prediction was produced |
| `model_name` | TEXT | No | e.g. `hubert_base` |
| `audio_duration_seconds` | REAL | No | Useful audit/debug metadata |
| `jitter_val` | REAL | No | Existing frontend acoustic field |
| `shimmer_val` | REAL | No | Existing frontend acoustic field |
| `pitch_f0` | REAL | No | Existing frontend acoustic field |
| `transcript` | TEXT | No | Existing frontend field; avoid storing sensitive raw text unnecessarily |
| `pss4_score` | INTEGER | No | Existing frontend field |
| `task_id` | TEXT | No | Optional task linkage |
| `task_title` | TEXT | No | Denormalized display aid; prefer join by `task_id` |
| `created_at` | TEXT | Yes | Record creation timestamp |
| `updated_at` | TEXT | Yes | Last update timestamp |
| `deleted_at` | TEXT | No | Tombstone for sync-safe deletion |
| `sync_status` | TEXT | Yes | `pending`, `synced`, `failed` |

### 2. Tasks

Required by product scope: all about tasks.

Recommended table: `tasks`

| Column | Type | Required | Notes |
|---|---|---:|---|
| `task_id` | TEXT PK | Yes | Stable ID |
| `title` | TEXT | Yes | Task title |
| `description` | TEXT | No | Task description |
| `priority` | TEXT | Yes | `Low`, `Medium`, `High` |
| `status` | TEXT | Yes | `pending`, `completed` or app enum mapped consistently |
| `due_date` | TEXT | No | Due date/time |
| `created_at` | TEXT | Yes | Creation date/time |
| `completed_at` | TEXT | No | Completion date/time |
| `elapsed_seconds` | INTEGER | Yes | Timer accumulation |
| `difficulty_weight` | INTEGER | Yes | Used by productivity formula |
| `timer_started_at` | TEXT | No | UTC timestamp when running |
| `velocity_score` | REAL | Yes | Existing timer metric |
| `estimated_minutes` | INTEGER | Yes | Estimated duration |
| `updated_at` | TEXT | Yes | Needed for sync conflict resolution |
| `deleted_at` | TEXT | No | Tombstone for sync-safe deletion |
| `sync_status` | TEXT | Yes | Sync metadata |

### 3. Feedback

Required by product scope: feedbacks.

Recommended table: `feedbacks`

| Column | Type | Required | Notes |
|---|---|---:|---|
| `feed_id` | TEXT PK | Yes | Stable ID |
| `rating` | INTEGER | Yes | 1-5 |
| `description` | TEXT | Yes | User feedback text |
| `accuracy_match` | INTEGER/BOOLEAN | Yes | Whether prediction matched user feeling |
| `category` | TEXT | Yes | Feedback category |
| `created_at` | TEXT | Yes | Date/time submitted |
| `updated_at` | TEXT | Yes | Last update timestamp |
| `deleted_at` | TEXT | No | Tombstone if deletion is supported |
| `sync_status` | TEXT | Yes | Sync metadata |

### 4. Sync Metadata

Recommended local tables:

#### `sync_outbox`

| Column | Type | Notes |
|---|---|---|
| `id` | INTEGER PK AUTOINCREMENT | Local queue ID |
| `entity_type` | TEXT | `task`, `stress_log`, `feedback` |
| `entity_id` | TEXT | Entity primary key |
| `operation` | TEXT | `upsert`, `delete` |
| `payload_json` | TEXT | Serialized entity payload |
| `created_at` | TEXT | Queue time |
| `attempt_count` | INTEGER | Retry count |
| `last_attempt_at` | TEXT | Last sync attempt |
| `last_error` | TEXT | Debug/error visibility |
| `synced_at` | TEXT | Null until successful |

#### `sync_state`

| Column | Type | Notes |
|---|---|---|
| `entity_type` | TEXT PK | Entity name |
| `last_pulled_at` | TEXT | Incremental pull cursor |
| `last_pushed_at` | TEXT | Optional diagnostics |

## Backend API Requirements

### Existing Endpoints To Keep

- `GET /tasks`
- `POST /tasks`
- `GET /tasks/{id}`
- `PUT /tasks/{id}`
- `DELETE /tasks/{id}`
- `PATCH /tasks/{id}/complete`
- `POST /tasks/{id}/timer`
- `GET /dashboard`

### Endpoints To Add

#### Stress Logs

- `POST /stress-logs`: persist a stress prediction record.
- `GET /stress-logs`: list logs, support `since` for sync.
- `GET /stress-logs/{stress_id}`: fetch single record.
- Optional: `DELETE /stress-logs/{stress_id}` with tombstone behavior.

`POST /predict-stress` should either:

1. Persist the prediction and return `stress_id`, `stress_label`, `confidence_score`, `recorded_at`, `model_name`, `audio_duration_seconds`; or
2. Remain inference-only while the client persists through `POST /stress-logs`.

Option 1 is preferred because it avoids losing prediction records after a successful inference.

#### Feedback

- `POST /feedback`: persist feedback.
- `GET /feedback`: list feedback, support `since` for sync.
- Optional: `GET /feedback/{feed_id}`, `DELETE /feedback/{feed_id}`.

### Sync-Friendly Backend Behavior

- Add `updated_at` to mutable records.
- Use soft deletes/tombstones for synced deletions.
- Accept client-generated IDs for idempotent upserts.
- Return canonical server timestamps.
- Filter by `updated_at > since` for incremental pull.

## Flutter Repository Behavior

### TaskRepository

- Read from local task DAO.
- Write task changes to local DB in a transaction.
- Enqueue outbox event in the same transaction.
- Sync outbox when backend is available.
- Remove mock-task fallback as a runtime data source.
- If backend returns empty list, local synced state should be respected; do not resurrect mock tasks.

### StressRepository

- Persist every completed assessment result locally with `stress_label`, `confidence_score`, and `recorded_at`.
- When online, call backend prediction, save returned record locally, and mark synced/pending appropriately.
- When offline, do not fake AI prediction. The UI should clearly state that stress prediction requires the backend/model service. Survey drafts or local UI state may be saved separately if needed.
- History screens must read from local `stress_logs`.

### FeedbackRepository

- Remove seeded mock feedback from runtime repository.
- Save submitted feedback locally first.
- Enqueue sync event and push when online.
- Read feedback history from local DB.

## Offline Rules

| Feature | Offline behavior | Notes |
|---|---|---|
| Task list/create/edit/delete/complete/timer | Fully available | Local SQLite write + outbox sync |
| Dashboard/productivity from local task data | Available if computed locally | Can also refresh from backend when online |
| Stress prediction | Limited | Audio inference currently depends on FastAPI/HuBERT backend; record cannot be invented offline |
| Stress history | Available | Read from local `stress_logs` |
| Feedback submit/history | Fully available | Local SQLite write + outbox sync |
| Daily plan | Available | Can remain local JSON initially, but preferably migrate into local DB for consistency |

## Sync Strategy

### Write Path

1. User performs action.
2. Repository validates input.
3. App starts local DB transaction.
4. App writes entity row.
5. App writes `sync_outbox` row.
6. Transaction commits.
7. UI updates from local DB.
8. Sync worker attempts push in background.

### Push Path

1. Read oldest pending outbox rows.
2. Send idempotent request to backend.
3. On success, mark outbox row synced and update entity `sync_status`.
4. On failure, increment attempt count, store error, retry with backoff.

### Pull Path

1. Read `last_pulled_at` per entity.
2. Request backend changes since cursor.
3. Upsert remote rows into local DB.
4. Apply tombstones for deleted records.
5. Update `last_pulled_at`.

### Conflict Resolution

For current single-user/local FYP scope, use **last-write-wins by `updated_at`**. If timestamps are equal, prefer backend record. When authentication/multi-device editing is added, revisit with field-level merges or server revision numbers.

## Migration Plan

1. **Add backend tables**: `stress_logs`, `feedbacks`; add `updated_at`/`deleted_at` where missing.
2. **Add backend endpoints**: stress log persistence/listing and feedback persistence/listing.
3. **Add Flutter local DB**: Drift schema, DAOs, migrations, database provider.
4. **Refactor repositories**: local DB primary, API secondary sync.
5. **Add sync service**: outbox push, incremental pull, connectivity-aware retry.
6. **Migrate daily plan JSON**: optional but recommended; import existing `cognivoice_daily_plan.json` into local DB on first run.
7. **Remove runtime mock data paths**: keep mocks only in tests/fixtures.
8. **Update UI states**: show synced/pending/offline indicators where useful.

## Verification Checklist

- Create, edit, complete, delete, and timer-update tasks offline; data persists after app restart.
- Reconnect backend; offline task changes sync to `backend/cognivoice.db`.
- Run stress prediction while backend is online; local `stress_logs` stores label, confidence, and recorded date/time.
- Restart app; stress history and feedback history load from local DB without network.
- Submit feedback offline; it persists locally and syncs when backend becomes available.
- No mock tasks/stress logs/feedback appear when backend is unavailable.
- Database migration from previous app version succeeds without data loss.

## Recommended Next Implementation Order

1. Persist stress logs and feedback in backend SQLite.
2. Add Flutter local SQLite with Drift.
3. Move TaskRepository to local-first.
4. Move StressRepository and FeedbackRepository to local-first.
5. Add sync outbox and background sync.
6. Add tests for offline create/restart/sync behavior.
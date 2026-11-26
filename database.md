# CogniVoice Database Reference

## Purpose

This document records the current database tables, schemas, and query patterns used by CogniVoice. It describes the existing implementation only. It does not change application behavior.

Primary source files:

- Backend schema: `backend/database.py`
- Backend database path: `backend/config.py`
- Backend queries: `backend/services/*.py`
- Local schema: `lib/data/services/local_db_service.dart`
- Local queries: `lib/data/repositories/*.dart`
- Daily metric shape: `lib/data/models/daily_plan_model.dart`
- Schema diagrams: [PlantUML Schema Diagrams](#7-plantuml-schema-diagrams)

---

## Storage Locations

| Store | Location | Version | Purpose |
|---|---|---:|---|
| Backend SQLite | `backend/cognivoice.db` by default | `PRAGMA user_version = 1` | Durable server-side records for users, tasks, daily entries, daily plans, stress logs, and feedback. |
| Local SQLite | `cognivoice_local.db` in the app databases directory | `version: 2` | Device source of truth for tasks, stress logs, feedback, daily plans, sync outbox, and sync cursors. |
| Secure storage | `cognivoice_access_token`, `cognivoice_refresh_token`, `cognivoice_cached_user` | Not versioned | Session tokens and cached user profile. |
| SharedPreferences | `cognivoice_productivity_logs`, `cognivoice_theme_dark` | Not versioned | Legacy Yerkes style productivity log and theme preference. |

The backend path can be overridden with the `COGNIVOICE_DB_PATH` environment variable (`backend/config.py:9`). The local database falls back to an in-memory database if normal SQLite opening fails (`lib/data/services/local_db_service.dart:15-24`).

---

# 1. Backend SQLite Database

## 1.1 Initialization

The backend initializes the schema at import time through `init_db()` (`backend/database.py:194-221`).

```sql
PRAGMA foreign_keys = ON;
PRAGMA user_version;
```

`SCHEMA_VERSION` is `1`. The `MIGRATIONS` list is currently empty, so a fresh database is stamped with version 1 after `_create_schema()` runs (`backend/database.py:167-203`). Connections use `sqlite3.Row`, which gives dictionary-like access to columns.

## 1.2 Backend Table Index

| Table | Primary key | Main purpose |
|---|---|---|
| `users` | `user_id` | Registered user accounts and roles. |
| `refresh_tokens` | `token_id` | Hashed refresh tokens and revocation state. |
| `tasks` | `task_id` | Task CRUD, due dates, status, timer state, and estimated minutes. |
| `daily_task_entries` | `entry_id` | Per-day formula inputs for productivity. No score column. |
| `daily_plans` | `(user_id, date)` | Daily setup flags, selected tasks, and JSON metric history. |
| `stress_logs` | `stress_id` | Stress predictions, confidence, acoustics, PSS-4, and optional task link. |
| `feedbacks` | `feed_id` | User feedback ratings and descriptions. |

Only `refresh_tokens` has a declared foreign key to `users`. All other user scoping is enforced in query predicates with `WHERE user_id = ?`.

## 1.3 Backend Schema

Reproduced from `backend/database.py:10-165`.

```sql
CREATE TABLE IF NOT EXISTS users (
    user_id TEXT PRIMARY KEY,
    email TEXT UNIQUE NOT NULL,
    full_name TEXT NOT NULL,
    password_hash TEXT NOT NULL,
    role TEXT NOT NULL DEFAULT 'user',
    is_active INTEGER NOT NULL DEFAULT 1,
    created_at TEXT NOT NULL,
    updated_at TEXT
);

CREATE TABLE IF NOT EXISTS refresh_tokens (
    token_id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL,
    token_hash TEXT NOT NULL,
    expires_at TEXT NOT NULL,
    revoked_at TEXT,
    created_at TEXT NOT NULL,
    FOREIGN KEY(user_id) REFERENCES users(user_id)
);

CREATE INDEX IF NOT EXISTS idx_refresh_tokens_user_id
    ON refresh_tokens(user_id);

CREATE TABLE IF NOT EXISTS tasks (
    task_id TEXT PRIMARY KEY,
    user_id TEXT,
    title TEXT NOT NULL,
    description TEXT,
    priority TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'pending',
    due_date TEXT,
    created_at TEXT NOT NULL,
    completed_at TEXT,
    elapsed_seconds INTEGER NOT NULL DEFAULT 0,
    difficulty_weight INTEGER NOT NULL DEFAULT 2,
    timer_started_at TEXT,
    velocity_score REAL NOT NULL DEFAULT 0,
    estimated_minutes INTEGER NOT NULL DEFAULT 30,
    updated_at TEXT,
    deleted_at TEXT
);

CREATE INDEX IF NOT EXISTS idx_tasks_user_id
    ON tasks(user_id);

CREATE TABLE IF NOT EXISTS daily_task_entries (
    entry_id TEXT PRIMARY KEY,
    user_id TEXT,
    task_id TEXT,
    entry_date TEXT NOT NULL,
    expected_minutes REAL NOT NULL,
    actual_minutes REAL NOT NULL DEFAULT 0,
    completion_percentage REAL NOT NULL DEFAULT 0,
    difficulty INTEGER NOT NULL DEFAULT 3,
    parent_task_id TEXT,
    source TEXT NOT NULL DEFAULT 'manual',
    created_at TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_daily_entries_date
    ON daily_task_entries(entry_date);

CREATE INDEX IF NOT EXISTS idx_daily_entries_user_id
    ON daily_task_entries(user_id);

CREATE TABLE IF NOT EXISTS daily_plans (
    user_id TEXT NOT NULL,
    date TEXT NOT NULL,
    stress_checked INTEGER NOT NULL DEFAULT 0,
    questionnaire_done INTEGER NOT NULL DEFAULT 0,
    plan_created INTEGER NOT NULL DEFAULT 0,
    questionnaire_score INTEGER,
    stress_label TEXT,
    stress_confidence REAL,
    task_ids_json TEXT NOT NULL DEFAULT '[]',
    metrics_json TEXT NOT NULL DEFAULT '[]',
    updated_at TEXT NOT NULL,
    deleted_at TEXT,
    PRIMARY KEY (user_id, date)
);

CREATE INDEX IF NOT EXISTS idx_daily_plans_user_updated
    ON daily_plans(user_id, updated_at);

CREATE TABLE IF NOT EXISTS stress_logs (
    stress_id TEXT PRIMARY KEY,
    user_id TEXT,
    stress_label TEXT NOT NULL,
    confidence_score REAL NOT NULL,
    recorded_at TEXT NOT NULL,
    model_name TEXT,
    audio_duration_seconds REAL,
    jitter_val REAL,
    shimmer_val REAL,
    pitch_f0 REAL,
    transcript TEXT,
    pss4_score INTEGER,
    task_id TEXT,
    task_title TEXT,
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    deleted_at TEXT
);

CREATE INDEX IF NOT EXISTS idx_stress_logs_recorded_at
    ON stress_logs(recorded_at DESC);

CREATE INDEX IF NOT EXISTS idx_stress_logs_user_id
    ON stress_logs(user_id);

CREATE TABLE IF NOT EXISTS feedbacks (
    feed_id TEXT PRIMARY KEY,
    user_id TEXT,
    rating INTEGER NOT NULL,
    description TEXT NOT NULL DEFAULT '',
    accuracy_match INTEGER NOT NULL DEFAULT 0,
    category TEXT NOT NULL DEFAULT 'General',
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    deleted_at TEXT
);

CREATE INDEX IF NOT EXISTS idx_feedbacks_created_at
    ON feedbacks(created_at DESC);

CREATE INDEX IF NOT EXISTS idx_feedbacks_user_id
    ON feedbacks(user_id);
```

## 1.4 Backend Table Details

### `users`

- `email` is unique and compared case-insensitively during login.
- `password_hash` is an Argon2 hash produced by `backend/services/auth_service.py`.
- `role` accepts `user`, `researcher`, or `admin` at registration time.
- `is_active` is stored as `1` or `0`.

### `refresh_tokens`

- `token_hash` is the SHA-256 hash of the JWT refresh token, not the raw token.
- `revoked_at` is `NULL` until logout.
- `expires_at` and all timestamps are ISO-8601 strings.

### `tasks`

- `status` is normally `pending` or `completed`.
- `priority` is normalized to `Low`, `Medium`, or `High`.
- `elapsed_seconds` is the accumulated timer value.
- `timer_started_at` is set while a timer is running and cleared when paused or stopped.
- `difficulty_weight` defaults to `2` in the task schema. The productivity formula normalizes task difficulty to `1`, `3`, or `5`.
- `estimated_minutes` is the allocated expected time `E_i`.
- `deleted_at` implements soft deletion.

### `daily_task_entries`

- `entry_date` is a local date string in `YYYY-MM-DD` format.
- `expected_minutes` is `E_i`.
- `actual_minutes` is `A_i`.
- `completion_percentage` is `0` to `100` and is converted to `p_i` by dividing by 100.
- `difficulty` is normalized to `1`, `3`, or `5`.
- `source` is `manual` for explicit entries and `derived` for entries generated from tasks.
- `parent_task_id` supports precedence rules that prevent double counting.
- This table stores formula inputs only. It has no `productivity_score` column.

### `daily_plans`

- `date` is the local day key in `YYYY-MM-DD` format.
- `task_ids_json` is a JSON array of selected task IDs.
- `metrics_json` is a JSON array of `DailyMetric` objects.
- `stress_checked`, `questionnaire_done`, and `plan_created` are stored as `1` or `0`.
- `questionnaire_score` is the PSS-4 total and is constrained by the API schema to `0` to `16`.
- `stress_confidence` is a percentage from `0` to `100`.

The `metrics_json` element shape is defined by `backend/models/daily_plan_schemas.py:5-12` and `lib/data/models/daily_plan_model.dart:53-80`:

```json
{
  "date": "YYYY-MM-DD",
  "stress_label": null,
  "stress_confidence": null,
  "stress_recorded_at": null,
  "productivity_score": null,
  "productivity_label": null,
  "completed_tasks": null
}
```

This is where day-wise productivity snapshots are stored. The backend `GET /dashboard` endpoint computes the current score but does not write it to a dedicated table. Flutter writes the snapshot into local `daily_plans.metrics_json`, then syncs that row to backend `daily_plans.metrics_json`.

### `stress_logs`

- `confidence_score` is validated by the API as `0` to `100`.
- `recorded_at` is the prediction or assessment time.
- `model_name` is normally `hubert_base` for backend predictions.
- `jitter_val`, `shimmer_val`, and `pitch_f0` are acoustic metadata.
- `pss4_score` is the optional PSS-4 total.
- `task_id` and `task_title` are optional links to a task.
- `deleted_at` is a soft-delete tombstone.

### `feedbacks`

- `rating` is `1` to `5`.
- `accuracy_match` is stored as `1` or `0`.
- `category` defaults to `General`.
- `deleted_at` is a soft-delete tombstone.

---

## 1.5 Backend Query Patterns

Queries below are the actual SQL patterns used by the backend services. Parameter placeholders are shown as `?`.

### Auth and users

`backend/services/auth_service.py`

```sql
SELECT * FROM users WHERE lower(email)=lower(?);

SELECT * FROM users WHERE user_id=?;

INSERT INTO users (
    user_id, email, full_name, password_hash, role, is_active, created_at, updated_at
) VALUES (?, ?, ?, ?, ?, 1, ?, ?);

INSERT INTO refresh_tokens (
    token_id, user_id, token_hash, expires_at, revoked_at, created_at
) VALUES (?, ?, ?, ?, NULL, ?);

SELECT * FROM refresh_tokens
WHERE token_id=? AND user_id=? AND token_hash=?;

SELECT role, is_active FROM users WHERE user_id=?;

UPDATE refresh_tokens
SET revoked_at=?
WHERE token_id=? AND revoked_at IS NULL;
```

### Tasks

`backend/services/task_service.py`

Create is an idempotent upsert so client-generated task IDs can be retried safely:

```sql
INSERT INTO tasks (
    task_id, user_id, title, description, priority, status, due_date, created_at,
    completed_at, elapsed_seconds, difficulty_weight, timer_started_at,
    velocity_score, estimated_minutes, updated_at, deleted_at
) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
ON CONFLICT(task_id) DO UPDATE SET
    title=excluded.title,
    description=excluded.description,
    priority=excluded.priority,
    status=excluded.status,
    due_date=excluded.due_date,
    completed_at=excluded.completed_at,
    elapsed_seconds=excluded.elapsed_seconds,
    difficulty_weight=excluded.difficulty_weight,
    timer_started_at=excluded.timer_started_at,
    velocity_score=excluded.velocity_score,
    estimated_minutes=excluded.estimated_minutes,
    updated_at=excluded.updated_at,
    deleted_at=excluded.deleted_at;
```

List with optional filters:

```sql
SELECT * FROM tasks WHERE user_id = ?;

SELECT * FROM tasks
WHERE user_id = ? AND COALESCE(updated_at, created_at) > ?;

SELECT * FROM tasks
WHERE user_id = ? AND deleted_at IS NULL;

SELECT * FROM tasks
WHERE user_id = ? AND deleted_at IS NULL AND status = ?;

SELECT * FROM tasks
WHERE user_id = ? AND deleted_at IS NULL AND priority = ?;

SELECT * FROM tasks
WHERE user_id = ? AND deleted_at IS NULL
ORDER BY created_at DESC;
```

When `since` is supplied, the service includes tombstones by using `updated_at > ?` instead of `deleted_at IS NULL`. This supports incremental sync.

Single task, update, soft delete, toggle, and timer:

```sql
SELECT * FROM tasks WHERE task_id = ? AND user_id = ?;

UPDATE tasks SET <dynamic_columns> WHERE task_id = ? AND user_id = ?;

UPDATE tasks
SET deleted_at = ?, updated_at = ?
WHERE task_id = ? AND user_id = ? AND deleted_at IS NULL;

UPDATE tasks
SET status = ?, completed_at = ?, updated_at = ?
WHERE task_id = ? AND user_id = ?;

UPDATE tasks
SET elapsed_seconds = ?, timer_started_at = ?, velocity_score = ?, updated_at = ?
WHERE task_id = ? AND user_id = ?;
```

The timer update adds `status = 'completed'` and, on first completion, `completed_at = ?` when the request includes `complete: true`.

### Daily task entries

`backend/services/daily_entry_service.py`

Manual create and read:

```sql
INSERT INTO daily_task_entries (
    entry_id, user_id, task_id, entry_date, expected_minutes, actual_minutes,
    completion_percentage, difficulty, parent_task_id, source, created_at
) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 'manual', ?);

SELECT * FROM daily_task_entries WHERE entry_id = ? AND user_id = ?;

SELECT * FROM daily_task_entries
WHERE user_id = ? AND entry_date = ?
ORDER BY created_at;

SELECT * FROM daily_task_entries
WHERE user_id = ?
ORDER BY entry_date, created_at;

DELETE FROM daily_task_entries WHERE entry_id = ? AND user_id = ?;
```

Task to entry sync:

```sql
SELECT * FROM tasks WHERE user_id = ?;

SELECT * FROM daily_task_entries
WHERE user_id = ? AND entry_date = ?;

UPDATE daily_task_entries
SET expected_minutes = ?, actual_minutes = ?,
    completion_percentage = ?, difficulty = ?
WHERE entry_id = ? AND user_id = ?;

INSERT INTO daily_task_entries (
    entry_id, user_id, task_id, entry_date, expected_minutes, actual_minutes,
    completion_percentage, difficulty, parent_task_id, source, created_at
) VALUES (?, ?, ?, ?, ?, ?, ?, ?, NULL, 'derived', ?);
```

A task contributes a derived entry when `created_at`, `due_date`, or `completed_at` falls on the target local day. Manual entries take precedence over derived entries for the same `task_id`.

### Daily plans

`backend/services/daily_plan_service.py`

```sql
SELECT * FROM daily_plans WHERE user_id=?;

SELECT * FROM daily_plans
WHERE user_id=? AND updated_at > ?
ORDER BY date ASC;

SELECT updated_at FROM daily_plans
WHERE user_id=? AND date=?;

SELECT * FROM daily_plans
WHERE user_id=? AND date=?;

INSERT INTO daily_plans (
    user_id, date, stress_checked, questionnaire_done, plan_created,
    questionnaire_score, stress_label, stress_confidence,
    task_ids_json, metrics_json, updated_at, deleted_at
) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
ON CONFLICT(user_id, date) DO UPDATE SET
    stress_checked=excluded.stress_checked,
    questionnaire_done=excluded.questionnaire_done,
    plan_created=excluded.plan_created,
    questionnaire_score=excluded.questionnaire_score,
    stress_label=excluded.stress_label,
    stress_confidence=excluded.stress_confidence,
    task_ids_json=excluded.task_ids_json,
    metrics_json=excluded.metrics_json,
    updated_at=excluded.updated_at,
    deleted_at=excluded.deleted_at;
```

The service first checks `updated_at` and keeps the existing row when the remote timestamp is newer than the incoming timestamp.

### Stress logs

`backend/services/stress_log_service.py`

```sql
INSERT INTO stress_logs (
    stress_id, user_id, stress_label, confidence_score, recorded_at, model_name,
    audio_duration_seconds, jitter_val, shimmer_val, pitch_f0, transcript,
    pss4_score, task_id, task_title, created_at, updated_at, deleted_at
) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
ON CONFLICT(stress_id) DO UPDATE SET
    stress_label=excluded.stress_label,
    confidence_score=excluded.confidence_score,
    recorded_at=excluded.recorded_at,
    model_name=excluded.model_name,
    audio_duration_seconds=excluded.audio_duration_seconds,
    jitter_val=excluded.jitter_val,
    shimmer_val=excluded.shimmer_val,
    pitch_f0=excluded.pitch_f0,
    transcript=excluded.transcript,
    pss4_score=excluded.pss4_score,
    task_id=excluded.task_id,
    task_title=excluded.task_title,
    updated_at=excluded.updated_at,
    deleted_at=excluded.deleted_at;

SELECT * FROM stress_logs
WHERE user_id = ? AND updated_at > ?
ORDER BY recorded_at DESC;

SELECT * FROM stress_logs
WHERE user_id = ? AND deleted_at IS NULL
ORDER BY recorded_at DESC;

SELECT * FROM stress_logs
WHERE stress_id = ? AND user_id = ?;
```

### Feedback

`backend/services/feedback_service.py`

```sql
INSERT INTO feedbacks (
    feed_id, user_id, rating, description, accuracy_match, category,
    created_at, updated_at, deleted_at
) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
ON CONFLICT(feed_id) DO UPDATE SET
    rating=excluded.rating,
    description=excluded.description,
    accuracy_match=excluded.accuracy_match,
    category=excluded.category,
    updated_at=excluded.updated_at,
    deleted_at=excluded.deleted_at;

SELECT * FROM feedbacks
WHERE user_id = ? AND updated_at > ?
ORDER BY created_at DESC;

SELECT * FROM feedbacks
WHERE user_id = ? AND deleted_at IS NULL
ORDER BY created_at DESC;
```

### Dashboard

`backend/services/dashboard_service.py`

```sql
SELECT COUNT(*) FROM tasks WHERE user_id = ?;

SELECT COUNT(*) FROM tasks WHERE user_id = ? AND status = 'completed';

SELECT COUNT(*) FROM tasks WHERE user_id = ? AND status = 'pending';

SELECT status, COUNT(*) FROM tasks WHERE user_id = ? GROUP BY status;

SELECT priority, COUNT(*) FROM tasks WHERE user_id = ? GROUP BY priority;

SELECT status, created_at, due_date, completed_at, elapsed_seconds
FROM tasks WHERE user_id = ?;
```

The dashboard then calls `sync_entries_from_tasks()` for the current local date and reads the resulting `daily_task_entries` rows through the queries listed above. The productivity score is calculated in Python and returned in `GET /dashboard`. Stress labels are not queried by the dashboard formula.

---

# 2. Flutter Local SQLite Database

## 2.1 Initialization

`lib/data/services/local_db_service.dart` opens `cognivoice_local.db` with `version: 2`. `PRAGMA foreign_keys = ON` is enabled, but the local tables do not declare foreign key constraints.

`_upgrade()` creates the `daily_plans` table when upgrading from version 1 to version 2. All other tables are created in `_create()`.

## 2.2 Local Table Index

| Table | Primary key | Main purpose |
|---|---|---|
| `tasks` | `task_id` | Local task cache and offline task writes. |
| `stress_logs` | `stress_id` | Local stress history and offline log writes. |
| `feedbacks` | `feed_id` | Local feedback history and offline feedback writes. |
| `sync_outbox` | `id` | Pending create or update operations waiting for backend sync. |
| `sync_state` | `(entity_type, user_id)` | Last successful pull cursor per entity type. |
| `daily_plans` | `(user_id, date)` | Daily setup state, selected tasks, and metric history. |

## 2.3 Local Schema

Reproduced from `lib/data/services/local_db_service.dart:33-142`.

```sql
CREATE TABLE tasks (
    task_id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL DEFAULT '',
    title TEXT NOT NULL,
    description TEXT,
    priority TEXT NOT NULL,
    status TEXT NOT NULL,
    due_date TEXT,
    created_at TEXT NOT NULL,
    completed_at TEXT,
    elapsed_seconds INTEGER NOT NULL DEFAULT 0,
    difficulty_weight INTEGER NOT NULL DEFAULT 2,
    timer_started_at TEXT,
    velocity_score REAL NOT NULL DEFAULT 0,
    estimated_minutes INTEGER NOT NULL DEFAULT 30,
    updated_at TEXT NOT NULL,
    deleted_at TEXT,
    sync_status TEXT NOT NULL DEFAULT 'pending'
);

CREATE TABLE stress_logs (
    stress_id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL DEFAULT '',
    stress_label TEXT NOT NULL,
    confidence_score REAL NOT NULL,
    recorded_at TEXT NOT NULL,
    model_name TEXT,
    audio_duration_seconds REAL,
    jitter_val REAL,
    shimmer_val REAL,
    pitch_f0 REAL,
    transcript TEXT,
    pss4_score INTEGER,
    task_id TEXT,
    task_title TEXT,
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    deleted_at TEXT,
    sync_status TEXT NOT NULL DEFAULT 'pending'
);

CREATE TABLE feedbacks (
    feed_id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL DEFAULT '',
    rating INTEGER NOT NULL,
    description TEXT NOT NULL DEFAULT '',
    accuracy_match INTEGER NOT NULL DEFAULT 0,
    category TEXT NOT NULL DEFAULT 'General',
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    deleted_at TEXT,
    sync_status TEXT NOT NULL DEFAULT 'pending'
);

CREATE TABLE sync_outbox (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id TEXT NOT NULL DEFAULT '',
    entity_type TEXT NOT NULL,
    entity_id TEXT NOT NULL,
    operation TEXT NOT NULL,
    payload_json TEXT NOT NULL,
    created_at TEXT NOT NULL,
    attempt_count INTEGER NOT NULL DEFAULT 0,
    last_attempt_at TEXT,
    last_error TEXT,
    synced_at TEXT
);

CREATE TABLE sync_state (
    entity_type TEXT NOT NULL,
    user_id TEXT NOT NULL DEFAULT '',
    last_pulled_at TEXT,
    last_pushed_at TEXT,
    PRIMARY KEY(entity_type, user_id)
);

CREATE TABLE IF NOT EXISTS daily_plans (
    user_id TEXT NOT NULL,
    date TEXT NOT NULL,
    stress_checked INTEGER NOT NULL DEFAULT 0,
    questionnaire_done INTEGER NOT NULL DEFAULT 0,
    plan_created INTEGER NOT NULL DEFAULT 0,
    questionnaire_score INTEGER,
    stress_label TEXT,
    stress_confidence REAL,
    task_ids_json TEXT NOT NULL DEFAULT '[]',
    metrics_json TEXT NOT NULL DEFAULT '[]',
    updated_at TEXT NOT NULL,
    deleted_at TEXT,
    sync_status TEXT NOT NULL DEFAULT 'pending',
    PRIMARY KEY (user_id, date)
);

CREATE INDEX idx_tasks_user
    ON tasks(user_id, updated_at);

CREATE INDEX idx_stress_user
    ON stress_logs(user_id, recorded_at);

CREATE INDEX idx_feedback_user
    ON feedbacks(user_id, created_at);

CREATE INDEX idx_outbox_pending
    ON sync_outbox(synced_at, created_at);

CREATE INDEX IF NOT EXISTS idx_daily_plans_user_updated
    ON daily_plans(user_id, updated_at);
```

## 2.4 Local Table Details

### Local `tasks`

Mirrors the backend task columns and adds `sync_status`. UI reads exclude soft-deleted rows. Writes use `ConflictAlgorithm.replace`, which maps to `INSERT OR REPLACE`.

### Local `stress_logs`

Mirrors the backend stress log columns and adds `sync_status`. Local `confidence_score` values are normalized to `0` to `1`. The repository multiplies by 100 when pushing to the backend and divides by 100 when reading backend values above 1.

### Local `feedbacks`

Mirrors the backend feedback columns and adds `sync_status`.

### Local `sync_outbox`

Used by all four local-first repositories. Current `entity_type` values are:

- `task`
- `stress_log`
- `feedback`
- `daily_plan`

`operation` is currently `upsert` for all repository writes. `synced_at` is `NULL` until the backend accepts the payload. Failures increment `attempt_count` and populate `last_attempt_at` and `last_error`.

### Local `sync_state`

Stores the last successful pull timestamp per entity type and user. `last_pushed_at` exists in the schema but is not written by the current repositories.

### Local `daily_plans`

Mirrors the backend daily plan table and adds `sync_status`. It stores the same `task_ids_json` and `metrics_json` payloads sent through `PUT /daily-plans`.

`lib/features/dashboard/controllers/daily_plan_controller.dart` caps `metrics` at 31 entries, so rolling history supports a full calendar month.

---

## 2.5 Local Query Patterns

The repositories use the `sqflite` query helpers. The statements below show the equivalent SQL.

### Task queries

`lib/data/repositories/task_repository.dart`

```sql
SELECT * FROM tasks
WHERE user_id = ? AND deleted_at IS NULL
ORDER BY created_at DESC;

SELECT * FROM tasks
WHERE task_id = ? AND user_id = ?
LIMIT 1;

INSERT OR REPLACE INTO tasks (
    task_id, user_id, title, description, priority, status, due_date,
    created_at, completed_at, elapsed_seconds, difficulty_weight,
    timer_started_at, velocity_score, estimated_minutes, updated_at,
    deleted_at, sync_status
) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);

UPDATE tasks
SET deleted_at = ?, updated_at = ?, sync_status = 'pending'
WHERE task_id = ? AND user_id = ?;
```

Every local task insert or update is paired with an outbox insert inside the same transaction:

```sql
INSERT INTO sync_outbox (
    user_id, entity_type, entity_id, operation, payload_json,
    created_at, attempt_count
) VALUES (?, 'task', ?, 'upsert', ?, ?, 0);
```

Remote pull uses:

```sql
INSERT OR REPLACE INTO tasks (...) VALUES (...);

UPDATE tasks
SET sync_status = 'synced'
WHERE user_id = ? AND sync_status = 'pending';
```

### Stress log queries

`lib/data/repositories/stress_repository.dart`

```sql
SELECT * FROM stress_logs
WHERE user_id = ? AND deleted_at IS NULL
ORDER BY recorded_at DESC;

INSERT OR REPLACE INTO stress_logs (...) VALUES (...);

INSERT INTO sync_outbox (
    user_id, entity_type, entity_id, operation, payload_json,
    created_at, attempt_count
) VALUES (?, 'stress_log', ?, 'upsert', ?, ?, 0);
```

### Feedback queries

`lib/data/repositories/feedback_repository.dart`

```sql
SELECT * FROM feedbacks
WHERE user_id = ? AND deleted_at IS NULL
ORDER BY created_at DESC;

INSERT OR REPLACE INTO feedbacks (...) VALUES (...);

INSERT INTO sync_outbox (
    user_id, entity_type, entity_id, operation, payload_json,
    created_at, attempt_count
) VALUES (?, 'feedback', ?, 'upsert', ?, ?, 0);
```

### Daily plan queries

`lib/data/repositories/daily_plan_repository.dart`

```sql
SELECT * FROM daily_plans
WHERE user_id = ? AND date = ? AND deleted_at IS NULL
LIMIT 1;

SELECT * FROM daily_plans
WHERE user_id = ? AND deleted_at IS NULL
ORDER BY date DESC
LIMIT 1;

INSERT OR REPLACE INTO daily_plans (
    user_id, date, stress_checked, questionnaire_done, plan_created,
    questionnaire_score, stress_label, stress_confidence,
    task_ids_json, metrics_json, updated_at, deleted_at, sync_status
) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);

INSERT INTO sync_outbox (
    user_id, entity_type, entity_id, operation, payload_json,
    created_at, attempt_count
) VALUES (?, 'daily_plan', ?, 'upsert', ?, ?, 0);
```

The first query loads today's plan. If no row exists, the repository reuses the most recent plan metrics for the current date and writes a new local row.

### Outbox and sync state queries

`lib/data/services/local_db_service.dart`

```sql
SELECT * FROM sync_outbox
WHERE user_id = ? AND synced_at IS NULL
ORDER BY id ASC
LIMIT ?;

UPDATE sync_outbox
SET synced_at = ?
WHERE id = ?;

UPDATE sync_outbox
SET attempt_count = attempt_count + 1,
    last_attempt_at = ?,
    last_error = ?
WHERE id = ?;

SELECT * FROM sync_state
WHERE entity_type = ? AND user_id = ?
LIMIT 1;

INSERT OR REPLACE INTO sync_state (
    entity_type, user_id, last_pulled_at
) VALUES (?, ?, ?);
```

### User data clearing

```sql
DELETE FROM tasks WHERE user_id = ?;
DELETE FROM stress_logs WHERE user_id = ?;
DELETE FROM feedbacks WHERE user_id = ?;
DELETE FROM daily_plans WHERE user_id = ?;
DELETE FROM sync_outbox WHERE user_id = ?;
DELETE FROM sync_state WHERE user_id = ?;

DELETE FROM tasks WHERE user_id IS NULL OR user_id = '';
DELETE FROM stress_logs WHERE user_id IS NULL OR user_id = '';
DELETE FROM feedbacks WHERE user_id IS NULL OR user_id = '';
DELETE FROM daily_plans WHERE user_id IS NULL OR user_id = '';
DELETE FROM sync_outbox WHERE user_id IS NULL OR user_id = '';
DELETE FROM sync_state WHERE user_id IS NULL OR user_id = '';
```

The second group is used to clear legacy unscoped rows.

---

# 3. Data Flow by Feature

## 3.1 Tasks

1. UI writes to local `tasks` first.
2. The same transaction inserts a `sync_outbox` row.
3. Background sync pushes the JSON payload to `POST /tasks`.
4. Backend `create_task()` uses `ON CONFLICT(task_id) DO UPDATE`, making retries idempotent.
5. Sync pulls remote rows using `since` from `sync_state` and replaces local rows.

## 3.2 Stress Logs

1. `POST /predict-stress` performs inference only. It does not write to SQLite by itself.
2. After a successful prediction, the client saves a `stress_logs` row locally and queues an outbox event.
3. Background sync pushes the record to `POST /stress-logs`.
4. `GET /stress-logs` reads from local `stress_logs`, not directly from the network.

Stress label, confidence, and PSS-4 are stored in `stress_logs`. The daily plan also stores a compact stress snapshot in `daily_plans.metrics_json` for trend graphs.

## 3.3 Feedback

1. Feedback is written to local `feedbacks` with a `sync_outbox` event.
2. Background sync pushes it to `POST /feedback`.
3. History reads from local `feedbacks`.

## 3.4 Daily Plans and Productivity

1. Daily setup state is written to local `daily_plans`.
2. `task_ids` and `metrics` are serialized into `task_ids_json` and `metrics_json`.
3. Background sync pushes the daily plan to `PUT /daily-plans`.
4. Backend `GET /dashboard` derives or reads `daily_task_entries` and computes today's productivity score.
5. Flutter records that score as a dated `DailyMetric` in `daily_plans.metrics_json`.

Important details:

- `daily_task_entries` stores formula inputs, not the score.
- There is no dedicated `productivity_scores` table.
- Day-wise scores are retained as JSON snapshots in `daily_plans.metrics_json`, locally and on the backend.
- Analytics and history screens read those snapshots.
- Stress labels are stored in the same `metrics_json` element but are not inputs to the productivity formula.

The implemented formula is:

```text
d_i = 1 (Low), 3 (Medium), 5 (High)
p_i = completion_percentage / 100
C_d = sum(E_i * d_i * p_i) / sum(E_i * d_i)
V_d = min(1, sum(E_i * p_i) / sum(A_i)), or 0 when total actual time is zero
PS_d = 100 * (0.60 * C_d + 0.40 * V_d)
```

Labels are `Low` for `0` to `49.99` and `Optimal` for `50` to `100`. No valid entries returns `null` score and `null` label.

## 3.5 Authentication and Session Cache

- Backend user records live in `users`.
- Refresh tokens live in `refresh_tokens` as hashes.
- Flutter stores tokens and the cached user in `FlutterSecureStorage`, not in SQLite.
- Local business tables are scoped by the bound `user_id`.
- When no user ID is bound, `DailyPlanRepository.load()` returns in-memory state and `save()` does not persist.

---

# 4. Endpoint to Table Map

| Endpoint | Tables read or written |
|---|---|
| `POST /auth/register` | `users` insert |
| `POST /auth/login` | `users` select, `refresh_tokens` insert |
| `POST /auth/refresh` | `refresh_tokens` select, `users` select |
| `GET /auth/me` | `users` select |
| `POST /auth/logout` | `refresh_tokens` update |
| `GET /tasks` | `tasks` select |
| `POST /tasks` | `tasks` upsert |
| `GET /tasks/{task_id}` | `tasks` select |
| `PUT /tasks/{task_id}` | `tasks` select and update |
| `DELETE /tasks/{task_id}` | `tasks` soft delete update |
| `PATCH /tasks/{task_id}/complete` | `tasks` select and update |
| `POST /tasks/{task_id}/timer` | `tasks` select and update |
| `POST /daily-entries` | `daily_task_entries` insert |
| `GET /daily-entries` | `daily_task_entries` select |
| `POST /daily-entries/sync` | `tasks` select, `daily_task_entries` select, update, and insert |
| `DELETE /daily-entries/{entry_id}` | `daily_task_entries` delete |
| `GET /daily-plans` | `daily_plans` select |
| `PUT /daily-plans` | `daily_plans` select and upsert |
| `POST /stress-logs` | `stress_logs` upsert |
| `GET /stress-logs` | `stress_logs` select |
| `POST /feedback` | `feedbacks` upsert |
| `GET /feedback` | `feedbacks` select |
| `GET /dashboard` | `tasks` select, `daily_task_entries` select, update, and insert through sync |
| `POST /predict-stress` | No direct database write |

---

# 5. Conventions and Invariants

- Timestamps are ISO-8601 strings. Local repository writes generally use UTC via `DateTime.now().toUtc()`.
- `entry_date`, `daily_plans.date`, and `DailyMetric.date` use local `YYYY-MM-DD` keys.
- SQLite booleans are `INTEGER` values `0` or `1`.
- Soft deletion uses `deleted_at` on `users` scoped tables that support sync. `daily_task_entries` uses hard deletion.
- Incremental sync uses `updated_at > since`. Non-incremental reads use `deleted_at IS NULL`.
- Backend and local create operations use client-generated IDs and upserts for idempotency.
- Domain queries are scoped by `user_id`.
- There are no declared foreign keys from `tasks`, `stress_logs`, `feedbacks`, or `daily_plans` to `users`.
- `daily_task_entries` has no local SQLite counterpart. It is backend-only.
- `sync_outbox` currently stores `upsert` operations only.
- The productivity score is a computed value. It is persisted only as a daily JSON snapshot in `daily_plans.metrics_json`.

---

# 6. Inspection Queries

Useful read-only checks against either SQLite file:

```sql
PRAGMA user_version;

SELECT name, type
FROM sqlite_master
WHERE type IN ('table', 'index')
ORDER BY type, name;

SELECT COUNT(*) AS task_count FROM tasks;
SELECT COUNT(*) AS daily_entry_count FROM daily_task_entries;
SELECT COUNT(*) AS daily_plan_count FROM daily_plans;
SELECT COUNT(*) AS stress_log_count FROM stress_logs;
SELECT COUNT(*) AS feedback_count FROM feedbacks;

SELECT user_id, date, updated_at
FROM daily_plans
ORDER BY date DESC;

SELECT json_extract(value, '$.date') AS metric_date,
       json_extract(value, '$.productivity_score') AS productivity_score,
       json_extract(value, '$.productivity_label') AS productivity_label,
       json_extract(value, '$.stress_label') AS stress_label
FROM daily_plans, json_each(daily_plans.metrics_json)
ORDER BY metric_date DESC;

SELECT user_id, entity_type, entity_id, attempt_count, last_error
FROM sync_outbox
WHERE synced_at IS NULL
ORDER BY id ASC;

SELECT entity_type, user_id, last_pulled_at
FROM sync_state
ORDER BY entity_type, user_id;
```

`json_each` requires a SQLite build with JSON support, which is standard in current Python and Flutter SQLite environments. If unavailable, read `metrics_json` directly.

---

# 7. PlantUML Schema Diagrams

Copy either block into a PlantUML renderer to view the schema as an entity relationship diagram. The relationships shown as dotted lines are logical application relationships, not declared SQLite foreign keys.

## 7.1 Backend SQLite Schema

```plantuml
@startuml CogniVoiceBackendSchema
hide circle
skinparam linetype ortho

entity USERS {
  * user_id : TEXT
  * email : TEXT
  * full_name : TEXT
  * password_hash : TEXT
  role : TEXT
  is_active : INTEGER
  * created_at : TEXT
  updated_at : TEXT
}

entity REFRESH_TOKENS {
  * token_id : TEXT
  * user_id : TEXT
  * token_hash : TEXT
  * expires_at : TEXT
  revoked_at : TEXT
  * created_at : TEXT
}

entity TASKS {
  * task_id : TEXT
  user_id : TEXT
  * title : TEXT
  description : TEXT
  * priority : TEXT
  * status : TEXT
  due_date : TEXT
  * created_at : TEXT
  completed_at : TEXT
  elapsed_seconds : INTEGER
  difficulty_weight : INTEGER
  timer_started_at : TEXT
  velocity_score : REAL
  estimated_minutes : INTEGER
  updated_at : TEXT
  deleted_at : TEXT
}

entity DAILY_TASK_ENTRIES {
  * entry_id : TEXT
  user_id : TEXT
  task_id : TEXT
  * entry_date : TEXT
  * expected_minutes : REAL
  actual_minutes : REAL
  completion_percentage : REAL
  difficulty : INTEGER
  parent_task_id : TEXT
  * source : TEXT
  * created_at : TEXT
}

entity DAILY_PLANS {
  * user_id : TEXT
  * date : TEXT
  stress_checked : INTEGER
  questionnaire_done : INTEGER
  plan_created : INTEGER
  questionnaire_score : INTEGER
  stress_label : TEXT
  stress_confidence : REAL
  task_ids_json : TEXT
  metrics_json : TEXT
  * updated_at : TEXT
  deleted_at : TEXT
}

entity STRESS_LOGS {
  * stress_id : TEXT
  user_id : TEXT
  * stress_label : TEXT
  * confidence_score : REAL
  * recorded_at : TEXT
  model_name : TEXT
  audio_duration_seconds : REAL
  jitter_val : REAL
  shimmer_val : REAL
  pitch_f0 : REAL
  transcript : TEXT
  pss4_score : INTEGER
  task_id : TEXT
  task_title : TEXT
  * created_at : TEXT
  * updated_at : TEXT
  deleted_at : TEXT
}

entity FEEDBACKS {
  * feed_id : TEXT
  user_id : TEXT
  * rating : INTEGER
  description : TEXT
  accuracy_match : INTEGER
  category : TEXT
  * created_at : TEXT
  * updated_at : TEXT
  deleted_at : TEXT
}

USERS ||--o{ REFRESH_TOKENS : "declared foreign key"
USERS ||..o{ TASKS : "logical user_id scope"
USERS ||..o{ DAILY_TASK_ENTRIES : "logical user_id scope"
USERS ||--o{ DAILY_PLANS : "user_id primary key part"
USERS ||..o{ STRESS_LOGS : "logical user_id scope"
USERS ||..o{ FEEDBACKS : "logical user_id scope"
TASKS ||..o{ DAILY_TASK_ENTRIES : "task_id and parent_task_id"
TASKS }o..o{ DAILY_PLANS : "task_ids_json"
TASKS ||..o{ STRESS_LOGS : "optional task_id"

note right of DAILY_TASK_ENTRIES
  Stores formula inputs only.
  No productivity_score column.
end note

note right of DAILY_PLANS
  metrics_json stores dated DailyMetric snapshots.
  Productivity score is not a dedicated column.
  Stress and productivity are independent.
end note

note bottom of STRESS_LOGS
  confidence_score is 0 to 100 on the backend API.
end note

@enduml
```

## 7.2 Flutter Local SQLite Schema

```plantuml
@startuml CogniVoiceLocalSchema
hide circle
skinparam linetype ortho

entity LOCAL_TASKS {
  * task_id : TEXT
  * user_id : TEXT
  * title : TEXT
  description : TEXT
  * priority : TEXT
  * status : TEXT
  due_date : TEXT
  * created_at : TEXT
  completed_at : TEXT
  elapsed_seconds : INTEGER
  difficulty_weight : INTEGER
  timer_started_at : TEXT
  velocity_score : REAL
  estimated_minutes : INTEGER
  * updated_at : TEXT
  deleted_at : TEXT
  * sync_status : TEXT
}

entity LOCAL_STRESS_LOGS {
  * stress_id : TEXT
  * user_id : TEXT
  * stress_label : TEXT
  * confidence_score : REAL
  * recorded_at : TEXT
  model_name : TEXT
  audio_duration_seconds : REAL
  jitter_val : REAL
  shimmer_val : REAL
  pitch_f0 : REAL
  transcript : TEXT
  pss4_score : INTEGER
  task_id : TEXT
  task_title : TEXT
  * created_at : TEXT
  * updated_at : TEXT
  deleted_at : TEXT
  * sync_status : TEXT
}

entity LOCAL_FEEDBACKS {
  * feed_id : TEXT
  * user_id : TEXT
  * rating : INTEGER
  description : TEXT
  accuracy_match : INTEGER
  category : TEXT
  * created_at : TEXT
  * updated_at : TEXT
  deleted_at : TEXT
  * sync_status : TEXT
}

entity LOCAL_DAILY_PLANS {
  * user_id : TEXT
  * date : TEXT
  stress_checked : INTEGER
  questionnaire_done : INTEGER
  plan_created : INTEGER
  questionnaire_score : INTEGER
  stress_label : TEXT
  stress_confidence : REAL
  task_ids_json : TEXT
  metrics_json : TEXT
  * updated_at : TEXT
  deleted_at : TEXT
  * sync_status : TEXT
}

entity SYNC_OUTBOX {
  * id : INTEGER
  * user_id : TEXT
  * entity_type : TEXT
  * entity_id : TEXT
  * operation : TEXT
  * payload_json : TEXT
  * created_at : TEXT
  attempt_count : INTEGER
  last_attempt_at : TEXT
  last_error : TEXT
  synced_at : TEXT
}

entity SYNC_STATE {
  * entity_type : TEXT
  * user_id : TEXT
  last_pulled_at : TEXT
  last_pushed_at : TEXT
}

SYNC_OUTBOX }o..o{ LOCAL_TASKS : "entity_type=task"
SYNC_OUTBOX }o..o{ LOCAL_STRESS_LOGS : "entity_type=stress_log"
SYNC_OUTBOX }o..o{ LOCAL_FEEDBACKS : "entity_type=feedback"
SYNC_OUTBOX }o..o{ LOCAL_DAILY_PLANS : "entity_type=daily_plan"
SYNC_STATE ||..o{ SYNC_OUTBOX : "cursor by entity_type and user_id"
LOCAL_DAILY_PLANS }o..o{ LOCAL_TASKS : "task_ids_json"

note bottom of LOCAL_STRESS_LOGS
  confidence_score is normalized to 0 to 1 locally.
  Repository converts it to 0 to 100 for backend sync.
end note

note right of LOCAL_DAILY_PLANS
  metrics_json holds up to 31 dated snapshots.
  Snapshots include stress and productivity fields.
  Productivity is computed from task data only.
end note

note bottom of SYNC_OUTBOX
  No foreign keys are declared in local SQLite.
  Pending rows have synced_at IS NULL.
end note

@enduml
```

---

# 8. Related Documentation

- `README.md`: feature and setup overview.
- `auth.md`: future authentication design reference.
- `offline.md`: offline mode architecture and session restore notes.
- `productivity_formula.md`: authoritative productivity formula specification.

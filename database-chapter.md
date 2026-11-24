# Chapter: Database Design and Implementation

## Database Introduction

CogniVoice stores structured application data in SQLite at two levels:

1. **Backend database** in `backend/cognivoice.db`, accessed by the FastAPI service through Python's built-in `sqlite3` module.
2. **Device database** in `cognivoice_local.db`, accessed by the Flutter application through the `sqflite` package.

The database layer supports the main CogniVoice functions:

- User identity and refresh token records for backend authentication
- Task creation, editing, completion, deletion, and timer state
- Daily task entries used by the daily productivity formula
- Daily plan state, including stress check status, questionnaire status, selected task IDs, and metric history
- Stress prediction logs with label, confidence, time, model name, acoustic metadata, and optional survey score
- User feedback records with rating, description, accuracy match, and category
- Local sync metadata that allows the mobile app to queue changes and pull backend changes

The backend database is initialized automatically when `backend/database.py` is imported and again during FastAPI startup through `init_db()`. The device database is opened by `LocalDbService`, with schema version 2 and a guarded upgrade path for daily plan support.

The selected design is a local first architecture. The Flutter screens read and write the device database first. Repository classes enqueue outgoing changes in `sync_outbox`, then push pending records to the FastAPI backend and pull remote changes using a last pulled timestamp. This allows task, stress log, feedback, and daily plan data to remain available when the backend is unreachable.

Timestamps are stored as ISO 8601 text strings. The backend generally writes UTC timestamps, while the Flutter layer converts stored timestamps to local time for display and uses local date keys such as `YYYY-MM-DD` for daily plans and daily entries.

Raw audio files are not stored in either SQLite database. Stress records store prediction metadata, optional transcript text, and acoustic values only.

## Selected Database

The selected database engine for CogniVoice is **SQLite**.

| Location | Access layer | Database file | Main purpose |
|---|---|---|---|
| FastAPI backend | Python `sqlite3` | `backend/cognivoice.db` | Durable server side store for users, tokens, tasks, daily entries, daily plans, stress logs, and feedback |
| Flutter application | `sqflite` | `cognivoice_local.db` | Device store for offline first reads, writes, sync queue, and local copies of core records |

The backend path is configurable through the `COGNIVOICE_DB_PATH` environment variable in `backend/config.py`. If no override is supplied, the database is created inside the backend directory.

The device database is created in the platform database directory returned by `getDatabasesPath()`. If database opening fails, the service falls back to an in memory database so the application can continue running during development or unsupported test environments.

Authentication tokens are not stored in SQLite. Access and refresh tokens are stored using `flutter_secure_storage` through `TokenStorage`. The backend stores hashed refresh token records in the `refresh_tokens` table.

## Reasons for Selection of the Database

SQLite was selected for the following reasons:

1. **Fit for the FYP scope**
   CogniVoice is a prototype mobile and backend system with a small number of records and no requirement for a dedicated database server. SQLite provides complete relational storage with minimal operational setup.

2. **Available on both sides of the stack**
   Python includes `sqlite3` in the standard library, and Flutter supports SQLite through `sqflite`. Using the same database engine on the backend and device keeps the data model consistent.

3. **Support for offline first behavior**
   The mobile app needs local persistence when the backend is unavailable. SQLite gives the Flutter application durable local storage, transactions, indexes, and a reliable place to keep the sync outbox.

4. **Transactional writes**
   Local writes and outbox events are performed in the same transaction in repositories such as `TaskRepository`, `StressRepository`, `FeedbackRepository`, and `DailyPlanRepository`. This reduces the chance of saving a record without its sync event.

5. **Relational structure**
   Tasks, stress logs, feedback, daily plans, users, and daily entries are naturally represented as tables. Queries such as task counts, status groups, priority groups, incremental pulls, and daily entry lists are direct SQL operations.

6. **Simple deployment and demonstration**
   The database is a single file. It can be created, inspected, reset, and copied without installing a database server. This is useful for academic demonstration and testing.

7. **Incremental migration support**
   The backend uses `PRAGMA table_info` with guarded `ALTER TABLE` statements. The Flutter database uses `onCreate` and `onUpgrade` callbacks with a version number. These mechanisms support schema evolution without replacing the whole database.

8. **Clear migration path**
   If the project later needs multi server deployment, higher concurrency, or centralized analytics, the SQL oriented data access layer can be migrated to PostgreSQL with changes concentrated in services and repositories.

## Benefits of the Selected Database

- **Zero server setup:** No separate database process, port, or administration tool is required for normal FYP use.
- **Fast local access:** Mobile screens read local tables directly, so list and history views do not depend on network latency.
- **Offline continuity:** Tasks, stress logs, feedback, and daily plans can be saved locally and synchronized later.
- **Atomic local writes:** Repository transactions write entity rows and outbox rows together.
- **Organized history:** Stress logs and daily plan metrics support trend cards and day wise history views.
- **User scoped data:** Records include `user_id`, allowing queries and updates to be restricted to the current user.
- **Flexible daily entries:** The `daily_task_entries` table stores both manual entries and derived task entries through the `source` column.
- **Soft deletion support:** Tasks, stress logs, feedback, and daily plans include `deleted_at`, allowing tombstone style synchronization.
- **Efficient lookups:** Indexes on user IDs, dates, recorded times, created times, and outbox state speed up common reads.
- **Auditable productivity inputs:** The productivity formula reads from stored expected minutes, actual minutes, completion percentage, and difficulty values.
- **Small storage footprint:** The schema stores metadata and compact JSON text rather than large binary audio payloads.

## Limitations of the Selected Database

- **Limited concurrency:** SQLite allows one writer at a time. It is suitable for this FYP but not ideal for many simultaneous backend users or write heavy workloads.
- **No network database service:** The backend file is local to the machine running FastAPI. Multi device or cloud deployment would need shared storage or a server database.
- **Schema is duplicated:** Core tables exist in both backend and device databases with small differences. This requires careful mapping in repositories.
- **Sync conflict handling is simple:** Daily plans use timestamp comparison, while other repositories mainly use client generated IDs, idempotent upserts, and replace based local writes. This is adequate for a prototype but not a full conflict resolution system.
- **JSON columns reduce normalization:** `daily_plans.task_ids_json` and `daily_plans.metrics_json` are stored as text. They are portable but cannot be queried efficiently with normal SQL joins.
- **Foreign keys are mostly logical:** Only `refresh_tokens` has an explicit foreign key to `users`. Relationships such as task to daily entry and task to stress log are enforced in application logic.
- **Timestamps are text:** Correct filtering depends on consistent ISO 8601 formatting and careful local date conversion.
- **Device data can be lost:** Clearing app data or uninstalling the app removes `cognivoice_local.db`. Synchronization reduces but does not eliminate this risk.
- **Daily entries are backend focused:** `daily_task_entries` exists in the backend database but not in the device database. Daily productivity depends on backend calculation or Flutter fallback logic.
- **Some domain data remains in memory:** `ProductivityRepository` still uses in memory mock logs and recommendations, so not every concept in the app is database backed.
- **Analytics scale is limited:** Month and week trend queries are based on a small local metric history window, which is suitable for the prototype but not for long term data warehousing.

## Database Queries

The following queries represent the main data access patterns used by the backend and Flutter repositories. Parameter placeholders are shown as `?` because the implementation uses parameterized SQL.

### User and token queries

```sql
SELECT *
FROM users
WHERE lower(email) = lower(?);

SELECT *
FROM users
WHERE user_id = ?;

INSERT INTO users (
    user_id, email, full_name, password_hash, role,
    student_id, is_active, created_at, updated_at
)
VALUES (?, ?, ?, ?, ?, ?, 1, ?, ?);

INSERT INTO refresh_tokens (
    token_id, user_id, token_hash, expires_at, revoked_at, created_at
)
VALUES (?, ?, ?, ?, NULL, ?);

SELECT *
FROM refresh_tokens
WHERE token_id = ? AND user_id = ? AND token_hash = ?;

UPDATE refresh_tokens
SET revoked_at = ?
WHERE token_id = ? AND revoked_at IS NULL;
```

### Task queries

```sql
INSERT INTO tasks (
    task_id, user_id, title, description, priority, status, due_date,
    created_at, completed_at, elapsed_seconds, difficulty_weight,
    timer_started_at, velocity_score, estimated_minutes, updated_at, deleted_at
)
VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
ON CONFLICT(task_id) DO UPDATE SET
    title = excluded.title,
    description = excluded.description,
    priority = excluded.priority,
    status = excluded.status,
    due_date = excluded.due_date,
    completed_at = excluded.completed_at,
    elapsed_seconds = excluded.elapsed_seconds,
    difficulty_weight = excluded.difficulty_weight,
    timer_started_at = excluded.timer_started_at,
    velocity_score = excluded.velocity_score,
    estimated_minutes = excluded.estimated_minutes,
    updated_at = excluded.updated_at,
    deleted_at = excluded.deleted_at;

SELECT *
FROM tasks
WHERE user_id = ?;

SELECT *
FROM tasks
WHERE user_id = ?
  AND COALESCE(updated_at, created_at) > ?;

SELECT *
FROM tasks
WHERE user_id = ?
  AND deleted_at IS NULL
  AND status = ?
  AND priority = ?
ORDER BY created_at DESC;

SELECT *
FROM tasks
WHERE task_id = ? AND user_id = ?;

UPDATE tasks
SET deleted_at = ?, updated_at = ?
WHERE task_id = ? AND user_id = ? AND deleted_at IS NULL;

UPDATE tasks
SET status = ?, completed_at = ?, updated_at = ?
WHERE task_id = ? AND user_id = ?;

UPDATE tasks
SET elapsed_seconds = ?,
    timer_started_at = ?,
    velocity_score = ?,
    updated_at = ?,
    status = ?,
    completed_at = ?
WHERE task_id = ? AND user_id = ?;
```

The backend builds the task list query dynamically. If a sync cursor is supplied, it filters by `updated_at > since` and includes deleted records. Otherwise it filters by `deleted_at IS NULL`.

### Daily task entry queries

```sql
INSERT INTO daily_task_entries (
    entry_id, user_id, task_id, entry_date, expected_minutes,
    actual_minutes, completion_percentage, difficulty,
    parent_task_id, source, created_at
)
VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 'manual', ?);

SELECT *
FROM daily_task_entries
WHERE user_id = ? AND entry_date = ?
ORDER BY created_at;

SELECT *
FROM daily_task_entries
WHERE user_id = ?
ORDER BY entry_date, created_at;

DELETE FROM daily_task_entries
WHERE entry_id = ? AND user_id = ?;

SELECT *
FROM tasks
WHERE user_id = ?;

SELECT *
FROM daily_task_entries
WHERE user_id = ? AND entry_date = ?;

UPDATE daily_task_entries
SET expected_minutes = ?,
    actual_minutes = ?,
    completion_percentage = ?,
    difficulty = ?
WHERE entry_id = ? AND user_id = ?;
```

The sync process derives entries only for tasks whose `created_at`, `due_date`, or `completed_at` belongs to the target local day. Manual entries take precedence over derived entries for the same task ID.

### Dashboard queries

```sql
SELECT COUNT(*)
FROM tasks
WHERE user_id = ?;

SELECT COUNT(*)
FROM tasks
WHERE user_id = ? AND status = 'completed';

SELECT COUNT(*)
FROM tasks
WHERE user_id = ? AND status = 'pending';

SELECT status, COUNT(*)
FROM tasks
WHERE user_id = ?
GROUP BY status;

SELECT priority, COUNT(*)
FROM tasks
WHERE user_id = ?
GROUP BY priority;

SELECT status, created_at, due_date, completed_at, elapsed_seconds
FROM tasks
WHERE user_id = ?;
```

The dashboard service feeds the productivity formula with daily entries after calling the daily entry sync process. The formula normalizes difficulty as Low = 1, Medium = 3, and High = 5, then computes the completion component and time efficiency component.

### Stress log queries

```sql
INSERT INTO stress_logs (
    stress_id, user_id, stress_label, confidence_score, recorded_at,
    model_name, audio_duration_seconds, jitter_val, shimmer_val,
    pitch_f0, transcript, pss4_score, task_id, task_title,
    created_at, updated_at, deleted_at
)
VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
ON CONFLICT(stress_id) DO UPDATE SET
    stress_label = excluded.stress_label,
    confidence_score = excluded.confidence_score,
    recorded_at = excluded.recorded_at,
    model_name = excluded.model_name,
    audio_duration_seconds = excluded.audio_duration_seconds,
    jitter_val = excluded.jitter_val,
    shimmer_val = excluded.shimmer_val,
    pitch_f0 = excluded.pitch_f0,
    transcript = excluded.transcript,
    pss4_score = excluded.pss4_score,
    task_id = excluded.task_id,
    task_title = excluded.task_title,
    updated_at = excluded.updated_at,
    deleted_at = excluded.deleted_at;

SELECT *
FROM stress_logs
WHERE user_id = ? AND updated_at > ?
ORDER BY recorded_at DESC;

SELECT *
FROM stress_logs
WHERE user_id = ? AND deleted_at IS NULL
ORDER BY recorded_at DESC;

SELECT *
FROM stress_logs
WHERE stress_id = ? AND user_id = ?;
```

### Feedback queries

```sql
INSERT INTO feedbacks (
    feed_id, user_id, rating, description, accuracy_match,
    category, created_at, updated_at, deleted_at
)
VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
ON CONFLICT(feed_id) DO UPDATE SET
    rating = excluded.rating,
    description = excluded.description,
    accuracy_match = excluded.accuracy_match,
    category = excluded.category,
    updated_at = excluded.updated_at,
    deleted_at = excluded.deleted_at;

SELECT *
FROM feedbacks
WHERE user_id = ? AND updated_at > ?
ORDER BY created_at DESC;

SELECT *
FROM feedbacks
WHERE user_id = ? AND deleted_at IS NULL
ORDER BY created_at DESC;
```

### Daily plan queries

```sql
SELECT *
FROM daily_plans
WHERE user_id = ?;

SELECT *
FROM daily_plans
WHERE user_id = ? AND updated_at > ?
ORDER BY date ASC;

SELECT updated_at
FROM daily_plans
WHERE user_id = ? AND date = ?;

INSERT INTO daily_plans (
    user_id, date, stress_checked, questionnaire_done, plan_created,
    questionnaire_score, stress_label, stress_confidence,
    task_ids_json, metrics_json, updated_at, deleted_at
)
VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
ON CONFLICT(user_id, date) DO UPDATE SET
    stress_checked = excluded.stress_checked,
    questionnaire_done = excluded.questionnaire_done,
    plan_created = excluded.plan_created,
    questionnaire_score = excluded.questionnaire_score,
    stress_label = excluded.stress_label,
    stress_confidence = excluded.stress_confidence,
    task_ids_json = excluded.task_ids_json,
    metrics_json = excluded.metrics_json,
    updated_at = excluded.updated_at,
    deleted_at = excluded.deleted_at;
```

The backend rejects an older daily plan update by comparing the incoming `updated_at` with the stored value.

### Device database and synchronization queries

```sql
SELECT *
FROM tasks
WHERE user_id = ? AND deleted_at IS NULL
ORDER BY created_at DESC;

SELECT *
FROM stress_logs
WHERE user_id = ? AND deleted_at IS NULL
ORDER BY recorded_at DESC;

SELECT *
FROM feedbacks
WHERE user_id = ? AND deleted_at IS NULL
ORDER BY created_at DESC;

SELECT *
FROM daily_plans
WHERE user_id = ? AND date = ? AND deleted_at IS NULL
LIMIT 1;

SELECT *
FROM sync_outbox
WHERE user_id = ? AND synced_at IS NULL
ORDER BY id ASC
LIMIT 50;

UPDATE sync_outbox
SET synced_at = ?
WHERE id = ?;

UPDATE sync_outbox
SET attempt_count = attempt_count + 1,
    last_attempt_at = ?,
    last_error = ?
WHERE id = ?;

SELECT last_pulled_at
FROM sync_state
WHERE entity_type = ? AND user_id = ?
LIMIT 1;

INSERT OR REPLACE INTO sync_state (
    entity_type, user_id, last_pulled_at
)
VALUES (?, ?, ?);
```

Local entity writes are paired with this outbox insert inside the same transaction:

```sql
INSERT INTO sync_outbox (
    user_id, entity_type, entity_id, operation,
    payload_json, created_at, attempt_count
)
VALUES (?, ?, ?, ?, ?, ?, 0);
```

## Database Tables

### Backend database tables

The backend schema is defined in `backend/database.py`.

| Table | Purpose | Main columns |
|---|---|---|
| `users` | Stores registered user identity and password hash | `user_id` PK, `email` UNIQUE, `full_name`, `password_hash`, `role`, `student_id`, `is_active`, `created_at`, `updated_at` |
| `refresh_tokens` | Stores hashed refresh tokens for JWT refresh flow | `token_id` PK, `user_id`, `token_hash`, `expires_at`, `revoked_at`, `created_at` |
| `tasks` | Stores task records, timer state, and soft delete state | `task_id` PK, `user_id`, `title`, `description`, `priority`, `status`, `due_date`, `created_at`, `completed_at`, `elapsed_seconds`, `difficulty_weight`, `timer_started_at`, `velocity_score`, `estimated_minutes`, `updated_at`, `deleted_at` |
| `daily_task_entries` | Stores manual and derived productivity inputs for a local date | `entry_id` PK, `user_id`, `task_id`, `entry_date`, `expected_minutes`, `actual_minutes`, `completion_percentage`, `difficulty`, `parent_task_id`, `source`, `created_at` |
| `daily_plans` | Stores one daily setup and metric snapshot per user and date | `user_id`, `date`, `stress_checked`, `questionnaire_done`, `plan_created`, `questionnaire_score`, `stress_label`, `stress_confidence`, `task_ids_json`, `metrics_json`, `updated_at`, `deleted_at`; PRIMARY KEY (`user_id`, `date`) |
| `stress_logs` | Stores stress prediction results and optional assessment metadata | `stress_id` PK, `user_id`, `stress_label`, `confidence_score`, `recorded_at`, `model_name`, `audio_duration_seconds`, `jitter_val`, `shimmer_val`, `pitch_f0`, `transcript`, `pss4_score`, `task_id`, `task_title`, `created_at`, `updated_at`, `deleted_at` |
| `feedbacks` | Stores user feedback and prediction accuracy agreement | `feed_id` PK, `user_id`, `rating`, `description`, `accuracy_match`, `category`, `created_at`, `updated_at`, `deleted_at` |

Backend indexes:

| Index | Table and columns |
|---|---|
| `idx_refresh_tokens_user_id` | `refresh_tokens(user_id)` |
| `idx_tasks_user_id` | `tasks(user_id)` |
| `idx_daily_entries_date` | `daily_task_entries(entry_date)` |
| `idx_daily_entries_user_id` | `daily_task_entries(user_id)` |
| `idx_daily_plans_user_updated` | `daily_plans(user_id, updated_at)` |
| `idx_stress_logs_recorded_at` | `stress_logs(recorded_at DESC)` |
| `idx_stress_logs_user_id` | `stress_logs(user_id)` |
| `idx_feedbacks_created_at` | `feedbacks(created_at DESC)` |
| `idx_feedbacks_user_id` | `feedbacks(user_id)` |

### Device database tables

The device schema is defined in `lib/data/services/local_db_service.dart`.

| Table | Purpose | Main columns |
|---|---|---|
| `tasks` | Local source of truth for task screens | `task_id` PK, `user_id`, `title`, `description`, `priority`, `status`, `due_date`, `created_at`, `completed_at`, `elapsed_seconds`, `difficulty_weight`, `timer_started_at`, `velocity_score`, `estimated_minutes`, `updated_at`, `deleted_at`, `sync_status` |
| `stress_logs` | Local stress history and pending stress log records | `stress_id` PK, `user_id`, `stress_label`, `confidence_score`, `recorded_at`, `model_name`, `audio_duration_seconds`, `jitter_val`, `shimmer_val`, `pitch_f0`, `transcript`, `pss4_score`, `task_id`, `task_title`, `created_at`, `updated_at`, `deleted_at`, `sync_status` |
| `feedbacks` | Local feedback history and pending feedback records | `feed_id` PK, `user_id`, `rating`, `description`, `accuracy_match`, `category`, `created_at`, `updated_at`, `deleted_at`, `sync_status` |
| `daily_plans` | Local daily setup state and rolling metric history | `user_id`, `date`, `stress_checked`, `questionnaire_done`, `plan_created`, `questionnaire_score`, `stress_label`, `stress_confidence`, `task_ids_json`, `metrics_json`, `updated_at`, `deleted_at`, `sync_status`; PRIMARY KEY (`user_id`, `date`) |
| `sync_outbox` | Queue of local changes waiting to be pushed | `id` PK AUTOINCREMENT, `user_id`, `entity_type`, `entity_id`, `operation`, `payload_json`, `created_at`, `attempt_count`, `last_attempt_at`, `last_error`, `synced_at` |
| `sync_state` | Stores incremental pull cursors by entity and user | `entity_type`, `user_id`, `last_pulled_at`, `last_pushed_at`; PRIMARY KEY (`entity_type`, `user_id`) |

Device indexes:

| Index | Table and columns |
|---|---|
| `idx_tasks_user` | `tasks(user_id, updated_at)` |
| `idx_stress_user` | `stress_logs(user_id, recorded_at)` |
| `idx_feedback_user` | `feedbacks(user_id, created_at)` |
| `idx_outbox_pending` | `sync_outbox(synced_at, created_at)` |
| `idx_daily_plans_user_updated` | `daily_plans(user_id, updated_at)` |

### Field notes

- `priority` uses `Low`, `Medium`, and `High`.
- `status` uses `pending` and `completed`.
- `source` in `daily_task_entries` uses `manual` and `derived`.
- `sync_status` in local tables uses `pending` and `synced`.
- `deleted_at` acts as a soft delete marker. A null value means the record is active.
- `accuracy_match` and boolean daily plan flags are stored as integers.
- `task_ids_json` and `metrics_json` contain serialized Dart and Python compatible JSON data.

## Database Schema Diagram

The backend diagram shows the logical model. Most relationships are enforced by application queries through `user_id`, `task_id`, or date keys rather than by database foreign key constraints.

```mermaid
erDiagram
    USERS {
        string user_id PK
        string email UK
        string full_name
        string password_hash
        string role
        string student_id
        int is_active
        string created_at
        string updated_at
    }

    REFRESH_TOKENS {
        string token_id PK
        string user_id FK
        string token_hash
        string expires_at
        string revoked_at
        string created_at
    }

    TASKS {
        string task_id PK
        string user_id
        string title
        string priority
        string status
        string due_date
        string created_at
        string completed_at
        int elapsed_seconds
        int difficulty_weight
        int estimated_minutes
        string updated_at
        string deleted_at
    }

    DAILY_TASK_ENTRIES {
        string entry_id PK
        string user_id
        string task_id
        string entry_date
        real expected_minutes
        real actual_minutes
        real completion_percentage
        int difficulty
        string parent_task_id
        string source
        string created_at
    }

    DAILY_PLANS {
        string user_id PK
        string date PK
        int stress_checked
        int questionnaire_done
        int plan_created
        int questionnaire_score
        string stress_label
        real stress_confidence
        string task_ids_json
        string metrics_json
        string updated_at
        string deleted_at
    }

    STRESS_LOGS {
        string stress_id PK
        string user_id
        string stress_label
        real confidence_score
        string recorded_at
        string model_name
        string transcript
        int pss4_score
        string task_id
        string created_at
        string updated_at
        string deleted_at
    }

    FEEDBACKS {
        string feed_id PK
        string user_id
        int rating
        string description
        int accuracy_match
        string category
        string created_at
        string updated_at
        string deleted_at
    }

    USERS ||--o{ REFRESH_TOKENS : "has"
    USERS ||--o{ TASKS : "owns"
    USERS ||--o{ DAILY_TASK_ENTRIES : "has"
    USERS ||--o{ DAILY_PLANS : "has"
    USERS ||--o{ STRESS_LOGS : "has"
    USERS ||--o{ FEEDBACKS : "has"
    TASKS ||--o{ DAILY_TASK_ENTRIES : "produces"
    TASKS ||--o{ STRESS_LOGS : "optional context"
    DAILY_PLANS }o--o{ TASKS : "task_ids_json references selected tasks"
```

The device diagram shows the local database and its synchronization tables.

```mermaid
erDiagram
    LOCAL_TASKS {
        string task_id PK
        string user_id
        string title
        string status
        string updated_at
        string deleted_at
        string sync_status
    }

    LOCAL_STRESS_LOGS {
        string stress_id PK
        string user_id
        string stress_label
        real confidence_score
        string recorded_at
        string updated_at
        string deleted_at
        string sync_status
    }

    LOCAL_FEEDBACKS {
        string feed_id PK
        string user_id
        int rating
        string description
        string created_at
        string updated_at
        string deleted_at
        string sync_status
    }

    LOCAL_DAILY_PLANS {
        string user_id PK
        string date PK
        string task_ids_json
        string metrics_json
        string updated_at
        string deleted_at
        string sync_status
    }

    SYNC_OUTBOX {
        int id PK
        string user_id
        string entity_type
        string entity_id
        string operation
        string payload_json
        string created_at
        int attempt_count
        string last_attempt_at
        string last_error
        string synced_at
    }

    SYNC_STATE {
        string entity_type PK
        string user_id PK
        string last_pulled_at
        string last_pushed_at
    }

    LOCAL_TASKS ||--o{ SYNC_OUTBOX : "queues task changes"
    LOCAL_STRESS_LOGS ||--o{ SYNC_OUTBOX : "queues stress log changes"
    LOCAL_FEEDBACKS ||--o{ SYNC_OUTBOX : "queues feedback changes"
    LOCAL_DAILY_PLANS ||--o{ SYNC_OUTBOX : "queues daily plan changes"
```

## Chapter Summary

This chapter presented the database design used by CogniVoice. SQLite was selected as the database engine for both the FastAPI backend and the Flutter device storage. The backend database provides durable server side records for users, tokens, tasks, daily productivity entries, daily plans, stress logs, and feedback. The device database provides offline first storage, local history, and a sync outbox for reliable synchronization with the backend.

The main reasons for selecting SQLite were its low setup cost, availability in Python and Flutter, transactional writes, support for the local first design, and suitability for a final year prototype. The chapter also described the benefits and limitations of this choice, including strong local performance and simple deployment, balanced against limited write concurrency, duplicated schemas, simple conflict handling, and JSON columns that are not fully relational.

The query section covered the main SQL patterns for authentication, task management, daily entries, dashboard statistics, stress logs, feedback, daily plans, and device synchronization. The table section documented all current backend and device tables, including indexes and field conventions. The schema diagrams summarized the logical relationships and the sync structure.

Overall, the database layer supports the core CogniVoice requirement of combining voice based stress records with task and productivity tracking while allowing the mobile application to continue working when the network is unavailable.

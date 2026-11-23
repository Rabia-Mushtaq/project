import sqlite3
from contextlib import contextmanager
from backend.config import DB_PATH

_db_initialized = False

def init_db():
    """Initializes the SQLite database schema for persistent task management."""
    global _db_initialized
    with sqlite3.connect(DB_PATH) as conn:
        cursor = conn.cursor()
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS users (
                user_id TEXT PRIMARY KEY,
                email TEXT UNIQUE NOT NULL,
                full_name TEXT NOT NULL,
                password_hash TEXT NOT NULL,
                role TEXT NOT NULL DEFAULT 'user',
                student_id TEXT,
                is_active INTEGER NOT NULL DEFAULT 1,
                created_at TEXT NOT NULL,
                updated_at TEXT
            )
        """)

        cursor.execute("""
            CREATE TABLE IF NOT EXISTS refresh_tokens (
                token_id TEXT PRIMARY KEY,
                user_id TEXT NOT NULL,
                token_hash TEXT NOT NULL,
                expires_at TEXT NOT NULL,
                revoked_at TEXT,
                created_at TEXT NOT NULL,
                FOREIGN KEY(user_id) REFERENCES users(user_id)
            )
        """)
        cursor.execute(
            "CREATE INDEX IF NOT EXISTS idx_refresh_tokens_user_id ON refresh_tokens(user_id)"
        )

        cursor.execute("""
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
            )
        """)

        # Guarded migrations for existing databases.
        task_columns = {
            row[1] for row in cursor.execute("PRAGMA table_info(tasks)").fetchall()
        }
        if "timer_started_at" not in task_columns:
            cursor.execute("ALTER TABLE tasks ADD COLUMN timer_started_at TEXT")
        if "velocity_score" not in task_columns:
            cursor.execute("ALTER TABLE tasks ADD COLUMN velocity_score REAL DEFAULT 0")
        if "estimated_minutes" not in task_columns:
            cursor.execute("ALTER TABLE tasks ADD COLUMN estimated_minutes INTEGER DEFAULT 60")
        if "user_id" not in task_columns:
            cursor.execute("ALTER TABLE tasks ADD COLUMN user_id TEXT")
        if "updated_at" not in task_columns:
            cursor.execute("ALTER TABLE tasks ADD COLUMN updated_at TEXT")
        if "deleted_at" not in task_columns:
            cursor.execute("ALTER TABLE tasks ADD COLUMN deleted_at TEXT")
        cursor.execute("UPDATE tasks SET updated_at = COALESCE(updated_at, created_at) WHERE updated_at IS NULL")
        cursor.execute(
            "CREATE INDEX IF NOT EXISTS idx_tasks_user_id ON tasks(user_id)"
        )

        cursor.execute("""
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
            )
        """)
        daily_columns = {
            row[1] for row in cursor.execute("PRAGMA table_info(daily_task_entries)").fetchall()
        }
        if "user_id" not in daily_columns:
            cursor.execute("ALTER TABLE daily_task_entries ADD COLUMN user_id TEXT")
        cursor.execute(
            "CREATE INDEX IF NOT EXISTS idx_daily_entries_date ON daily_task_entries(entry_date)"
        )
        cursor.execute(
            "CREATE INDEX IF NOT EXISTS idx_daily_entries_user_id ON daily_task_entries(user_id)"
        )

        cursor.execute("""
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
            )
        """)
        cursor.execute(
            "CREATE INDEX IF NOT EXISTS idx_daily_plans_user_updated ON daily_plans(user_id, updated_at)"
        )

        cursor.execute("""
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
            )
        """)
        stress_columns = {
            row[1] for row in cursor.execute("PRAGMA table_info(stress_logs)").fetchall()
        }
        if "user_id" not in stress_columns:
            cursor.execute("ALTER TABLE stress_logs ADD COLUMN user_id TEXT")
        if "deleted_at" not in stress_columns:
            cursor.execute("ALTER TABLE stress_logs ADD COLUMN deleted_at TEXT")
        cursor.execute("CREATE INDEX IF NOT EXISTS idx_stress_logs_recorded_at ON stress_logs(recorded_at DESC)")
        cursor.execute("CREATE INDEX IF NOT EXISTS idx_stress_logs_user_id ON stress_logs(user_id)")

        cursor.execute("""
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
            )
        """)
        feedback_columns = {
            row[1] for row in cursor.execute("PRAGMA table_info(feedbacks)").fetchall()
        }
        if "user_id" not in feedback_columns:
            cursor.execute("ALTER TABLE feedbacks ADD COLUMN user_id TEXT")
        if "deleted_at" not in feedback_columns:
            cursor.execute("ALTER TABLE feedbacks ADD COLUMN deleted_at TEXT")
        cursor.execute("CREATE INDEX IF NOT EXISTS idx_feedbacks_created_at ON feedbacks(created_at DESC)")
        cursor.execute("CREATE INDEX IF NOT EXISTS idx_feedbacks_user_id ON feedbacks(user_id)")

        # Legacy null-user data is pre-auth local-only; wipe to avoid cross-user leakage.
        cursor.execute("SELECT COUNT(*) FROM users")
        user_count = cursor.fetchone()[0]
        legacy_tables = [
            ("tasks", "user_id IS NULL"),
            ("stress_logs", "user_id IS NULL"),
            ("feedbacks", "user_id IS NULL"),
            ("daily_task_entries", "user_id IS NULL"),
        ]
        for table, where in legacy_tables:
            cursor.execute(f"SELECT COUNT(*) FROM {table} WHERE {where}")
            if cursor.fetchone()[0] > 0:
                cursor.execute(f"DELETE FROM {table} WHERE {where}")
        if user_count > 0:
            cursor.execute("DELETE FROM tasks WHERE user_id IS NOT NULL AND user_id NOT IN (SELECT user_id FROM users)")
            cursor.execute("DELETE FROM stress_logs WHERE user_id IS NOT NULL AND user_id NOT IN (SELECT user_id FROM users)")
            cursor.execute("DELETE FROM feedbacks WHERE user_id IS NOT NULL AND user_id NOT IN (SELECT user_id FROM users)")
            cursor.execute("DELETE FROM daily_task_entries WHERE user_id IS NOT NULL AND user_id NOT IN (SELECT user_id FROM users)")

        conn.commit()
    _db_initialized = True

@contextmanager
def get_db_connection():
    """Context manager yielding a SQLite connection with dictionary-like row access."""
    global _db_initialized
    if not _db_initialized:
        init_db()
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    try:
        yield conn
    finally:
        conn.close()

# Auto-initialize schema on import
init_db()

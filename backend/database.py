import sqlite3
from contextlib import closing, contextmanager

from backend.config import DB_PATH

SCHEMA_VERSION = 2
_db_initialized = False


def _create_schema(cursor: sqlite3.Cursor) -> None:
    cursor.execute(
        """
        CREATE TABLE IF NOT EXISTS users (
            user_id TEXT PRIMARY KEY,
            email TEXT UNIQUE NOT NULL,
            full_name TEXT NOT NULL,
            password_hash TEXT NOT NULL,
            role TEXT NOT NULL DEFAULT 'user',
            is_active INTEGER NOT NULL DEFAULT 1,
            created_at TEXT NOT NULL,
            updated_at TEXT
        )
        """
    )

    cursor.execute(
        """
        CREATE TABLE IF NOT EXISTS refresh_tokens (
            token_id TEXT PRIMARY KEY,
            user_id TEXT NOT NULL,
            token_hash TEXT NOT NULL,
            expires_at TEXT NOT NULL,
            revoked_at TEXT,
            created_at TEXT NOT NULL,
            FOREIGN KEY(user_id) REFERENCES users(user_id)
        )
        """
    )
    cursor.execute(
        "CREATE INDEX IF NOT EXISTS idx_refresh_tokens_user_id ON refresh_tokens(user_id)"
    )

    cursor.execute(
        """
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
        """
    )
    cursor.execute("CREATE INDEX IF NOT EXISTS idx_tasks_user_id ON tasks(user_id)")

    cursor.execute(
        """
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
        """
    )
    cursor.execute(
        "CREATE INDEX IF NOT EXISTS idx_daily_entries_date ON daily_task_entries(entry_date)"
    )
    cursor.execute(
        "CREATE INDEX IF NOT EXISTS idx_daily_entries_user_id ON daily_task_entries(user_id)"
    )

    cursor.execute(
        """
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
        """
    )
    cursor.execute(
        "CREATE INDEX IF NOT EXISTS idx_daily_plans_user_updated ON daily_plans(user_id, updated_at)"
    )

    cursor.execute(
        """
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
            text_stress_label TEXT,
            text_confidence_score REAL,
            text_model_name TEXT,
            pss4_score INTEGER,
            task_id TEXT,
            task_title TEXT,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            deleted_at TEXT
        )
        """
    )
    cursor.execute(
        "CREATE INDEX IF NOT EXISTS idx_stress_logs_recorded_at ON stress_logs(recorded_at DESC)"
    )
    cursor.execute(
        "CREATE INDEX IF NOT EXISTS idx_stress_logs_user_id ON stress_logs(user_id)"
    )

    cursor.execute(
        """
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
        """
    )
    cursor.execute(
        "CREATE INDEX IF NOT EXISTS idx_feedbacks_created_at ON feedbacks(created_at DESC)"
    )
    cursor.execute(
        "CREATE INDEX IF NOT EXISTS idx_feedbacks_user_id ON feedbacks(user_id)"
    )


def migrate_v1_to_v2(conn: sqlite3.Connection) -> None:
    columns = {row[1] for row in conn.execute("PRAGMA table_info(stress_logs)").fetchall()}
    if "text_stress_label" not in columns:
        conn.execute("ALTER TABLE stress_logs ADD COLUMN text_stress_label TEXT")
    if "text_confidence_score" not in columns:
        conn.execute("ALTER TABLE stress_logs ADD COLUMN text_confidence_score REAL")
    if "text_model_name" not in columns:
        conn.execute("ALTER TABLE stress_logs ADD COLUMN text_model_name TEXT")


MIGRATIONS: list[tuple[int, callable]] = [
    (2, migrate_v1_to_v2),
]


def _apply_migrations(conn: sqlite3.Connection) -> None:
    current_version = conn.execute("PRAGMA user_version").fetchone()[0]
    if current_version > SCHEMA_VERSION:
        raise RuntimeError(
            f"Database schema version {current_version} is newer than supported {SCHEMA_VERSION}."
        )

    if current_version == 0:
        conn.execute(f"PRAGMA user_version = {SCHEMA_VERSION}")
        return

    for version, migrate in MIGRATIONS:
        if version <= current_version:
            continue
        if version != current_version + 1:
            raise RuntimeError(
                f"Missing migration: expected version {current_version + 1}, found {version}."
            )
        migrate(conn)
        conn.execute(f"PRAGMA user_version = {version}")
        current_version = version


def init_db() -> None:
    """Initialize the SQLite schema and apply forward migrations."""
    global _db_initialized
    with closing(sqlite3.connect(DB_PATH)) as conn:
        conn.execute("PRAGMA foreign_keys=ON")
        cursor = conn.cursor()
        _create_schema(cursor)
        _apply_migrations(conn)
        conn.commit()
    _db_initialized = True


@contextmanager
def get_db_connection():
    """Yield a SQLite connection with dictionary-like row access."""
    global _db_initialized
    if not _db_initialized:
        init_db()
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA foreign_keys=ON")
    try:
        yield conn
    finally:
        conn.close()


init_db()

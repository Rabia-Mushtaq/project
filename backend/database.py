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
            CREATE TABLE IF NOT EXISTS tasks (
                task_id TEXT PRIMARY KEY,
                title TEXT NOT NULL,
                description TEXT DEFAULT '',
                priority TEXT NOT NULL DEFAULT 'Medium',
                status TEXT NOT NULL DEFAULT 'pending',
                due_date TEXT,
                created_at TEXT NOT NULL,
                completed_at TEXT,
                elapsed_seconds INTEGER DEFAULT 0,
                difficulty_weight INTEGER DEFAULT 2,
                timer_started_at TEXT,
                velocity_score REAL DEFAULT 0,
                estimated_minutes INTEGER DEFAULT 60
            )
        """)

        # Guarded migration for databases created before timer tracking existed.
        existing_columns = {
            row[1] for row in cursor.execute("PRAGMA table_info(tasks)").fetchall()
        }
        if "timer_started_at" not in existing_columns:
            cursor.execute("ALTER TABLE tasks ADD COLUMN timer_started_at TEXT")
        if "velocity_score" not in existing_columns:
            cursor.execute("ALTER TABLE tasks ADD COLUMN velocity_score REAL DEFAULT 0")
        if "estimated_minutes" not in existing_columns:
            cursor.execute("ALTER TABLE tasks ADD COLUMN estimated_minutes INTEGER DEFAULT 60")

        cursor.execute("""
            CREATE TABLE IF NOT EXISTS daily_task_entries (
                entry_id TEXT PRIMARY KEY,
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
        cursor.execute(
            "CREATE INDEX IF NOT EXISTS idx_daily_entries_date ON daily_task_entries(entry_date)"
        )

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

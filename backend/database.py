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
                difficulty_weight INTEGER DEFAULT 2
            )
        """)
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

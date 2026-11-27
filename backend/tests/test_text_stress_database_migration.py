import sqlite3
import tempfile
import unittest
from contextlib import closing
from pathlib import Path

from backend import database


class TextStressDatabaseMigrationTests(unittest.TestCase):
    def setUp(self):
        self.temp_dir = tempfile.TemporaryDirectory()
        self.db_path = str(Path(self.temp_dir.name) / "migration.db")
        self.original_db_path = database.DB_PATH
        self.original_initialized = database._db_initialized
        database.DB_PATH = self.db_path
        database._db_initialized = False

        with closing(sqlite3.connect(self.db_path)) as conn:
            conn.execute(
                """
                CREATE TABLE stress_logs (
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
                """
            )
            conn.execute(
                """
                INSERT INTO stress_logs (
                    stress_id, user_id, stress_label, confidence_score, recorded_at,
                    model_name, transcript, created_at, updated_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    "stress_old",
                    "user_old",
                    "Medium Stress",
                    75.5,
                    "2026-01-01T00:00:00+00:00",
                    "hubert_base",
                    "old transcript",
                    "2026-01-01T00:00:00+00:00",
                    "2026-01-01T00:00:00+00:00",
                ),
            )
            conn.execute("PRAGMA user_version = 1")
            conn.commit()

    def tearDown(self):
        database.DB_PATH = self.original_db_path
        database._db_initialized = self.original_initialized
        self.temp_dir.cleanup()

    def test_v1_to_v2_migration_preserves_rows(self):
        database.init_db()

        with closing(sqlite3.connect(self.db_path)) as conn:
            version = conn.execute("PRAGMA user_version").fetchone()[0]
            columns = {row[1] for row in conn.execute("PRAGMA table_info(stress_logs)").fetchall()}
            row = conn.execute(
                """
                SELECT stress_label, confidence_score, transcript, text_stress_label,
                       text_confidence_score, text_model_name
                FROM stress_logs WHERE stress_id = ?
                """,
                ("stress_old",),
            ).fetchone()

        self.assertEqual(version, 2)
        self.assertIn("text_stress_label", columns)
        self.assertIn("text_confidence_score", columns)
        self.assertIn("text_model_name", columns)
        self.assertIsNotNone(row)
        self.assertEqual(row[0], "Medium Stress")
        self.assertEqual(row[1], 75.5)
        self.assertEqual(row[2], "old transcript")
        self.assertIsNone(row[3])
        self.assertIsNone(row[4])
        self.assertIsNone(row[5])

    def test_new_text_fields_are_persisted_and_mapped(self):
        database.init_db()

        from backend.models.stress_log_schemas import StressLogCreate
        from backend.services.stress_log_service import create_stress_log, get_stress_log

        created = create_stress_log(
            StressLogCreate(
                stress_id="stress_new",
                stress_label="Low Stress",
                confidence_score=91.2,
                recorded_at="2026-01-02T00:00:00+00:00",
                transcript="I feel calm and ready to work today.",
                text_stress_label="Low Stress",
                text_confidence_score=60.0,
                text_model_name="keyword_fallback",
            ),
            "user_new",
        )
        fetched = get_stress_log("stress_new", "user_new")

        self.assertIsNotNone(created)
        self.assertEqual(created.text_stress_label, "Low Stress")
        self.assertEqual(created.text_confidence_score, 60.0)
        self.assertEqual(created.text_model_name, "keyword_fallback")
        self.assertIsNotNone(fetched)
        self.assertEqual(fetched.text_stress_label, "Low Stress")
        self.assertEqual(fetched.text_confidence_score, 60.0)
        self.assertEqual(fetched.text_model_name, "keyword_fallback")


if __name__ == "__main__":
    unittest.main()

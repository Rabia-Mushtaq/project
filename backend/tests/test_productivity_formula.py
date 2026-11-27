import os
import tempfile
import unittest
from datetime import datetime, timezone
from pathlib import Path

TEST_DB = Path(tempfile.gettempdir()) / "cognivoice_productivity_formula_test.db"
os.environ["COGNIVOICE_DB_PATH"] = str(TEST_DB)

from backend.database import get_db_connection
from backend.models.daily_entry_schemas import DailyTaskEntryCreate
from backend.models.task_schemas import TaskCreate
from backend.services.daily_entry_service import (
    create_entry,
    normalize_difficulty,
    sync_entries_from_tasks,
)
from backend.services.dashboard_service import ProductivityEntry, compute_productivity_formula


class ProductivityFormulaTests(unittest.TestCase):
    def setUp(self):
        with get_db_connection() as conn:
            conn.execute("DELETE FROM daily_task_entries")
            conn.execute("DELETE FROM tasks")
            conn.commit()

    def test_normalize_difficulty(self):
        self.assertEqual(normalize_difficulty("Low"), 1)
        self.assertEqual(normalize_difficulty("Medium"), 3)
        self.assertEqual(normalize_difficulty("High"), 5)
        self.assertEqual(normalize_difficulty(1), 1)
        self.assertEqual(normalize_difficulty(2), 3)
        self.assertEqual(normalize_difficulty(3), 5)

    def test_formula_components_and_weights(self):
        result = compute_productivity_formula([
            ProductivityEntry(60, 30, 100, 1),
            ProductivityEntry(60, 90, 50, 5),
        ])
        self.assertAlmostEqual(result.completion_component, 0.5833, places=3)
        self.assertAlmostEqual(result.time_efficiency, 0.75, places=3)
        self.assertEqual(result.score, 65.0)
        self.assertEqual(result.label, "Optimal")

    def test_no_entries_returns_null_score(self):
        result = compute_productivity_formula([])
        self.assertIsNone(result.score)
        self.assertIsNone(result.label)
        self.assertIsNone(result.completion_component)
        self.assertIsNone(result.time_efficiency)

    def test_zero_actual_time_uses_zero_efficiency(self):
        result = compute_productivity_formula([ProductivityEntry(60, 0, 50, 5)])
        self.assertEqual(result.time_efficiency, 0.0)
        self.assertEqual(result.score, 30.0)
        self.assertEqual(result.label, "Low")

    def test_explicit_entry_overrides_derived_task_entry(self):
        from backend.services.task_service import create_task

        today = datetime.now().astimezone().date().isoformat()
        task = create_task(TaskCreate(title="Study", priority="High", estimated_minutes=60), "test_user")
        create_entry(DailyTaskEntryCreate(
            task_id=task.task_id,
            entry_date=today,
            expected_minutes=120,
            actual_minutes=60,
            completion_percentage=100,
            difficulty="High",
        ), "test_user")
        entries = sync_entries_from_tasks("test_user", today)
        self.assertEqual(len(entries), 1)
        self.assertEqual(entries[0].source, "manual")
        self.assertEqual(entries[0].difficulty, 5)
        self.assertEqual(entries[0].expected_minutes, 120.0)

    def test_synced_entries_apply_normalized_difficulty(self):
        from backend.services.task_service import create_task, toggle_complete_task, update_task
        from backend.models.task_schemas import TaskUpdate

        today = datetime.now().astimezone().date().isoformat()
        task = create_task(
            TaskCreate(title="Study", priority="High", difficulty_weight=3, estimated_minutes=60),
            "test_user",
        )
        toggle_complete_task(task.task_id, "test_user")
        update_task(task.task_id, TaskUpdate(elapsed_seconds=1800), "test_user")

        entries = sync_entries_from_tasks("test_user", today)
        self.assertEqual(len(entries), 1)
        self.assertEqual(entries[0].difficulty, 5)
        self.assertEqual(entries[0].completion_percentage, 100.0)
        self.assertEqual(entries[0].actual_minutes, 30.0)

        result = compute_productivity_formula([
            ProductivityEntry(
                expected_minutes=e.expected_minutes,
                actual_minutes=e.actual_minutes,
                completion_percentage=e.completion_percentage,
                difficulty=e.difficulty,
            )
            for e in entries
        ])
        self.assertEqual(result.score, 100.0)
        self.assertEqual(result.label, "Optimal")


if __name__ == "__main__":
    unittest.main()

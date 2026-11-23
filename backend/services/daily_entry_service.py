import uuid
from datetime import date, datetime, timezone
from typing import List, Optional, Union

from backend.database import get_db_connection
from backend.models.daily_entry_schemas import DailyTaskEntryCreate, DailyTaskEntryResponse


def normalize_difficulty(value: Union[int, str, None]) -> int:
    if value is None:
        return 3
    if isinstance(value, str):
        text = value.strip().lower()
        if text == "low":
            return 1
        if text == "medium":
            return 3
        if text == "high":
            return 5
        try:
            value = int(text)
        except ValueError:
            return 3
    number = int(value)
    if number <= 1:
        return 1
    if number == 2:
        return 3
    return 5


def _row_to_response(row) -> DailyTaskEntryResponse:
    return DailyTaskEntryResponse(
        entry_id=row["entry_id"],
        task_id=row["task_id"],
        entry_date=row["entry_date"],
        expected_minutes=float(row["expected_minutes"]),
        actual_minutes=float(row["actual_minutes"] or 0),
        completion_percentage=float(row["completion_percentage"] or 0),
        difficulty=int(row["difficulty"]),
        parent_task_id=row["parent_task_id"],
        source=row["source"] or "manual",
    )


def _is_same_local_day(value, target_date: date) -> bool:
    if not value:
        return False
    try:
        parsed = datetime.fromisoformat(str(value).replace("Z", "+00:00"))
    except ValueError:
        return False
    if parsed.tzinfo is not None:
        parsed = parsed.astimezone()
    return parsed.date() == target_date


def create_entry(entry_in: DailyTaskEntryCreate, user_id: str) -> DailyTaskEntryResponse:
    entry_id = f"entry_{uuid.uuid4().hex[:10]}"
    created_at = datetime.now(timezone.utc).isoformat()
    with get_db_connection() as conn:
        cursor = conn.cursor()
        cursor.execute(
            """
            INSERT INTO daily_task_entries (
                entry_id, user_id, task_id, entry_date, expected_minutes, actual_minutes,
                completion_percentage, difficulty, parent_task_id, source, created_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 'manual', ?)
            """,
            (
                entry_id,
                user_id,
                entry_in.task_id,
                entry_in.entry_date,
                entry_in.expected_minutes,
                entry_in.actual_minutes,
                entry_in.completion_percentage,
                normalize_difficulty(entry_in.difficulty),
                entry_in.parent_task_id,
                created_at,
            ),
        )
        conn.commit()
    return get_entry_by_id(entry_id, user_id)


def get_entry_by_id(entry_id: str, user_id: str) -> Optional[DailyTaskEntryResponse]:
    with get_db_connection() as conn:
        cursor = conn.cursor()
        cursor.execute("SELECT * FROM daily_task_entries WHERE entry_id = ? AND user_id = ?", (entry_id, user_id))
        row = cursor.fetchone()
        return _row_to_response(row) if row else None


def list_entries(user_id: str, entry_date: Optional[str] = None) -> List[DailyTaskEntryResponse]:
    with get_db_connection() as conn:
        cursor = conn.cursor()
        if entry_date:
            cursor.execute(
                "SELECT * FROM daily_task_entries WHERE user_id = ? AND entry_date = ? ORDER BY created_at",
                (user_id, entry_date),
            )
        else:
            cursor.execute("SELECT * FROM daily_task_entries WHERE user_id = ? ORDER BY entry_date, created_at", (user_id,))
        return [_row_to_response(row) for row in cursor.fetchall()]


def delete_entry(entry_id: str, user_id: str) -> bool:
    with get_db_connection() as conn:
        cursor = conn.cursor()
        cursor.execute("DELETE FROM daily_task_entries WHERE entry_id = ? AND user_id = ?", (entry_id, user_id))
        conn.commit()
        return cursor.rowcount > 0


def sync_entries_from_tasks(user_id: str, entry_date: Optional[str] = None) -> List[DailyTaskEntryResponse]:
    target_date = (
        datetime.strptime(entry_date, "%Y-%m-%d").date()
        if entry_date
        else datetime.now().astimezone().date()
    )
    date_key = target_date.isoformat()

    with get_db_connection() as conn:
        cursor = conn.cursor()
        cursor.execute("SELECT * FROM tasks WHERE user_id = ?", (user_id,))
        task_rows = cursor.fetchall()

        cursor.execute(
            "SELECT * FROM daily_task_entries WHERE user_id = ? AND entry_date = ?", (user_id, date_key)
        )
        existing = cursor.fetchall()

        manual_task_ids = {
            row["task_id"]
            for row in existing
            if row["source"] == "manual" and row["task_id"]
        }
        derived_by_task = {
            row["task_id"]: row for row in existing if row["source"] == "derived"
        }

        for task in task_rows:
            task_id = task["task_id"]
            if task_id in manual_task_ids:
                continue
            if not any(
                _is_same_local_day(task[field], target_date)
                for field in ("created_at", "due_date", "completed_at")
            ):
                continue

            expected = float(task["estimated_minutes"] or 60)
            actual = float(task["elapsed_seconds"] or 0) / 60.0
            completion = 100.0 if task["status"] == "completed" else 0.0
            difficulty = normalize_difficulty(task["difficulty_weight"])

            existing_derived = derived_by_task.get(task_id)
            if existing_derived:
                cursor.execute(
                    """
                    UPDATE daily_task_entries
                    SET expected_minutes = ?, actual_minutes = ?,
                        completion_percentage = ?, difficulty = ?
                    WHERE entry_id = ? AND user_id = ?
                    """,
                    (expected, actual, completion, difficulty, existing_derived["entry_id"], user_id),
                )
            else:
                entry_id = f"entry_{uuid.uuid4().hex[:10]}"
                cursor.execute(
                    """
                    INSERT INTO daily_task_entries (
                        entry_id, user_id, task_id, entry_date, expected_minutes, actual_minutes,
                        completion_percentage, difficulty, parent_task_id, source, created_at
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, NULL, 'derived', ?)
                    """,
                    (
                        entry_id,
                        user_id,
                        task_id,
                        date_key,
                        expected,
                        actual,
                        completion,
                        difficulty,
                        datetime.now(timezone.utc).isoformat(),
                    ),
                )
        conn.commit()

    return list_entries(user_id, date_key)

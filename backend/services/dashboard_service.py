from dataclasses import dataclass
from datetime import datetime
from typing import NamedTuple, Sequence, Tuple

from backend.database import get_db_connection
from backend.models.dashboard_schemas import DashboardResponse
from backend.services.daily_entry_service import sync_entries_from_tasks

COMPLETION_WEIGHT = 0.60
TIME_EFFICIENCY_WEIGHT = 0.40
OPTIMAL_SCORE_THRESHOLD = 50.0


@dataclass(frozen=True)
class ProductivityEntry:
    expected_minutes: float
    actual_minutes: float
    completion_percentage: float
    difficulty: int


class ProductivityResult(NamedTuple):
    score: float | None
    label: str | None
    completion_component: float | None
    time_efficiency: float | None


def _parse_local_datetime(value) -> datetime | None:
    if not value:
        return None
    if isinstance(value, datetime):
        parsed = value
    else:
        try:
            parsed = datetime.fromisoformat(str(value).replace("Z", "+00:00"))
        except ValueError:
            return None
    if parsed.tzinfo is not None:
        parsed = parsed.astimezone()
    return parsed


def _is_same_local_day(value, target_date) -> bool:
    parsed = _parse_local_datetime(value)
    return parsed is not None and parsed.date() == target_date


def _get_daily_task_metrics(cursor, user_id: str) -> Tuple[int, int, int, int]:
    target_date = datetime.now().astimezone().date()
    cursor.execute(
        "SELECT status, created_at, due_date, completed_at, elapsed_seconds FROM tasks WHERE user_id = ?",
        (user_id,),
    )
    rows = cursor.fetchall()

    daily_rows = [
        row
        for row in rows
        if any(
            _is_same_local_day(row[field], target_date)
            for field in ("created_at", "due_date", "completed_at")
        )
    ]
    completed_rows = [
        row
        for row in daily_rows
        if row["status"] == "completed"
        and (
            _is_same_local_day(row["completed_at"], target_date)
            or (not row["completed_at"] and _is_same_local_day(row["created_at"], target_date))
        )
    ]

    total_elapsed = sum(int(row["elapsed_seconds"] or 0) for row in daily_rows)
    completed_elapsed = sum(int(row["elapsed_seconds"] or 0) for row in completed_rows)
    return len(daily_rows), len(completed_rows), total_elapsed, completed_elapsed


# Productivity formula logic code goes here
def compute_productivity_formula(
    entries: Sequence[ProductivityEntry],
) -> ProductivityResult:
    """
    Difficulty-adjusted daily productivity score from productivity_formula.md.

    d_i = 1 (Low), 3 (Medium), 5 (High)
    p_i = completion_percentage / 100
    C_d = sum(E_i * d_i * p_i) / sum(E_i * d_i)
    V_d = min(1, sum(E_i * p_i) / sum(A_i)), or 0 when A_i totals zero
    PS_d = 100 * (0.60 * C_d + 0.40 * V_d)

    Returns null components when there are no valid daily entries or when the
    C_d denominator is zero. Labels are Low (0-49.99) and Optimal (50-100).
    """
    valid = [
        entry
        for entry in entries
        if entry.expected_minutes > 0
        and entry.actual_minutes >= 0
        and 0 <= entry.completion_percentage <= 100
        and entry.difficulty > 0
    ]
    if not valid:
        return ProductivityResult(None, None, None, None)

    completion_denominator = sum(
        entry.expected_minutes * entry.difficulty for entry in valid
    )
    if completion_denominator <= 0:
        return ProductivityResult(None, None, None, None)

    completion_component = sum(
        entry.expected_minutes * entry.difficulty * entry.completion_percentage / 100.0
        for entry in valid
    ) / completion_denominator

    total_actual = sum(entry.actual_minutes for entry in valid)
    completed_expected = sum(
        entry.expected_minutes * entry.completion_percentage / 100.0 for entry in valid
    )
    time_efficiency = (
        min(1.0, completed_expected / total_actual) if total_actual > 0 else 0.0
    )

    completion_component = max(0.0, min(completion_component, 1.0))
    time_efficiency = max(0.0, min(time_efficiency, 1.0))

    score = round(
        100.0
        * (
            COMPLETION_WEIGHT * completion_component
            + TIME_EFFICIENCY_WEIGHT * time_efficiency
        ),
        1,
    )
    label = "Optimal" if score >= OPTIMAL_SCORE_THRESHOLD else "Low"

    return ProductivityResult(
        score=score,
        label=label,
        completion_component=completion_component,
        time_efficiency=time_efficiency,
    )


def get_dashboard_statistics(user_id: str) -> DashboardResponse:
    with get_db_connection() as conn:
        cursor = conn.cursor()

        cursor.execute("SELECT COUNT(*) FROM tasks WHERE user_id = ?", (user_id,))
        total_tasks = cursor.fetchone()[0] or 0

        cursor.execute("SELECT COUNT(*) FROM tasks WHERE user_id = ? AND status = 'completed'", (user_id,))
        completed_tasks = cursor.fetchone()[0] or 0

        cursor.execute("SELECT COUNT(*) FROM tasks WHERE user_id = ? AND status = 'pending'", (user_id,))
        pending_tasks = cursor.fetchone()[0] or 0

        cursor.execute("SELECT status, COUNT(*) FROM tasks WHERE user_id = ? GROUP BY status", (user_id,))
        status_dist = {row[0]: row[1] for row in cursor.fetchall()}

        cursor.execute("SELECT priority, COUNT(*) FROM tasks WHERE user_id = ? GROUP BY priority", (user_id,))
        priority_dist = {row[0]: row[1] for row in cursor.fetchall()}

        completion_percentage = 0.0
        if total_tasks > 0:
            completion_percentage = round((completed_tasks / total_tasks) * 100.0, 1)

        (
            daily_total_tasks,
            daily_completed_tasks,
            daily_total_elapsed,
            daily_completed_elapsed,
        ) = _get_daily_task_metrics(cursor, user_id)

    today_key = datetime.now().astimezone().date().isoformat()
    entries = sync_entries_from_tasks(user_id, today_key)

    parent_task_ids = {entry.parent_task_id for entry in entries if entry.parent_task_id}
    formula_entries = [
        ProductivityEntry(
            expected_minutes=entry.expected_minutes,
            actual_minutes=entry.actual_minutes,
            completion_percentage=entry.completion_percentage,
            difficulty=entry.difficulty,
        )
        for entry in entries
        if entry.task_id is None or entry.task_id not in parent_task_ids
    ]

    result = compute_productivity_formula(formula_entries)

    return DashboardResponse(
        total_tasks=total_tasks,
        completed_tasks=completed_tasks,
        pending_tasks=pending_tasks,
        completion_percentage=completion_percentage,
        productivity_label=result.label,
        productivity_score=result.score,
        completion_component=(
            round(result.completion_component * 100.0, 1)
            if result.completion_component is not None
            else None
        ),
        time_efficiency=(
            round(result.time_efficiency * 100.0, 1)
            if result.time_efficiency is not None
            else None
        ),
        daily_total_entries=len(formula_entries),
        daily_total_tasks=daily_total_tasks,
        daily_completed_tasks=daily_completed_tasks,
        daily_total_elapsed_seconds=int(daily_total_elapsed),
        daily_completed_elapsed_seconds=int(daily_completed_elapsed),
        status_distribution=status_dist,
        priority_distribution=priority_dist,
    )

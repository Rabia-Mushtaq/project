from datetime import datetime
from typing import Tuple

from backend.database import get_db_connection
from backend.models.dashboard_schemas import DashboardResponse

TIME_EFFICIENCY_WEIGHT = 0.5
TASK_EFFICIENCY_WEIGHT = 0.5
OPTIMAL_SCORE_THRESHOLD = 60.0
BURNOUT_SESSION_SECONDS = 6 * 60 * 60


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


def _get_daily_task_metrics(cursor) -> Tuple[int, int, int, int]:
    target_date = datetime.now().astimezone().date()
    cursor.execute(
        "SELECT status, created_at, due_date, completed_at, elapsed_seconds FROM tasks"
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
    total_tasks: int,
    completed_tasks: int,
    total_elapsed_seconds: int,
    completed_elapsed_seconds: int,
) -> Tuple[str, float]:
    """
    Daily productivity score and label.

    time_efficiency = time spent on completed tasks today / total time spent today
    task_efficiency = tasks completed today / total tasks today
    score = 100 * (0.5 * time_efficiency + 0.5 * task_efficiency)

    Labels: Low, Optimal, Burnout (Burnout when a long day still has under half
    of the tasks completed).
    """
    if total_tasks <= 0:
        return "Low", 0.0

    task_efficiency = completed_tasks / total_tasks
    time_efficiency = (
        completed_elapsed_seconds / total_elapsed_seconds
        if total_elapsed_seconds > 0
        else 0.0
    )
    time_efficiency = max(0.0, min(time_efficiency, 1.0))
    task_efficiency = max(0.0, min(task_efficiency, 1.0))

    score = round(
        100.0
        * (
            TIME_EFFICIENCY_WEIGHT * time_efficiency
            + TASK_EFFICIENCY_WEIGHT * task_efficiency
        ),
        1,
    )

    if (
        total_elapsed_seconds >= BURNOUT_SESSION_SECONDS
        and task_efficiency < 0.5
    ):
        label = "Burnout"
    elif score >= OPTIMAL_SCORE_THRESHOLD:
        label = "Optimal"
    else:
        label = "Low"

    return label, score


def get_dashboard_statistics() -> DashboardResponse:
    """
    Retrieves task statistics from SQLite and computes dashboard metrics.
    """
    with get_db_connection() as conn:
        cursor = conn.cursor()

        # Total counts
        cursor.execute("SELECT COUNT(*) FROM tasks")
        total_tasks = cursor.fetchone()[0] or 0

        cursor.execute("SELECT COUNT(*) FROM tasks WHERE status = 'completed'")
        completed_tasks = cursor.fetchone()[0] or 0

        cursor.execute("SELECT COUNT(*) FROM tasks WHERE status = 'pending'")
        pending_tasks = cursor.fetchone()[0] or 0

        # Status distribution
        cursor.execute("SELECT status, COUNT(*) FROM tasks GROUP BY status")
        status_rows = cursor.fetchall()
        status_dist = {row[0]: row[1] for row in status_rows}

        # Priority distribution
        cursor.execute("SELECT priority, COUNT(*) FROM tasks GROUP BY priority")
        priority_rows = cursor.fetchall()
        priority_dist = {row[0]: row[1] for row in priority_rows}

        # Completion percentage
        completion_percentage = 0.0
        if total_tasks > 0:
            completion_percentage = round((completed_tasks / total_tasks) * 100.0, 1)

        # Daily metrics for the productivity formula
        (
            daily_total_tasks,
            daily_completed_tasks,
            daily_total_elapsed,
            daily_completed_elapsed,
        ) = _get_daily_task_metrics(cursor)

    time_efficiency = (
        daily_completed_elapsed / daily_total_elapsed
        if daily_total_elapsed > 0
        else 0.0
    )
    task_efficiency = (
        daily_completed_tasks / daily_total_tasks
        if daily_total_tasks > 0
        else 0.0
    )

    # Call the dedicated formula function
    prod_label, prod_score = compute_productivity_formula(
        total_tasks=daily_total_tasks,
        completed_tasks=daily_completed_tasks,
        total_elapsed_seconds=int(daily_total_elapsed),
        completed_elapsed_seconds=int(daily_completed_elapsed),
    )

    return DashboardResponse(
        total_tasks=total_tasks,
        completed_tasks=completed_tasks,
        pending_tasks=pending_tasks,
        completion_percentage=completion_percentage,
        productivity_label=prod_label,
        productivity_score=prod_score,
        time_efficiency=round(time_efficiency * 100.0, 1),
        task_efficiency=round(task_efficiency * 100.0, 1),
        daily_total_tasks=daily_total_tasks,
        daily_completed_tasks=daily_completed_tasks,
        daily_total_elapsed_seconds=int(daily_total_elapsed),
        daily_completed_elapsed_seconds=int(daily_completed_elapsed),
        status_distribution=status_dist,
        priority_distribution=priority_dist,
    )

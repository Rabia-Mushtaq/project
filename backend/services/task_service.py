import uuid
from datetime import datetime, timezone
from typing import List, Optional
from backend.database import get_db_connection
from backend.models.task_schemas import TaskCreate, TaskUpdate, TimerUpdate, TaskResponse

def _row_to_response(row) -> TaskResponse:
    keys = row.keys()
    est = row["estimated_minutes"] if "estimated_minutes" in keys and row["estimated_minutes"] is not None else 60
    return TaskResponse(
        task_id=row["task_id"],
        title=row["title"],
        description=row["description"],
        priority=row["priority"],
        status=row["status"],
        due_date=row["due_date"],
        created_at=row["created_at"],
        completed_at=row["completed_at"],
        elapsed_seconds=row["elapsed_seconds"] or 0,
        difficulty_weight=row["difficulty_weight"] or 2,
        timer_started_at=row["timer_started_at"],
        velocity_score=row["velocity_score"] or 0.0,
        estimated_minutes=est,
        updated_at=row["updated_at"] if "updated_at" in keys else row["created_at"],
        deleted_at=row["deleted_at"] if "deleted_at" in keys else None,
    )

def create_task(task_in: TaskCreate, user_id: str) -> TaskResponse:
    task_id = task_in.task_id or f"task_{uuid.uuid4().hex[:10]}"
    now = datetime.now(timezone.utc).isoformat()
    created_at = task_in.created_at or now
    updated_at = task_in.updated_at or created_at
    priority = task_in.priority if task_in.priority in ["Low", "Medium", "High"] else "Medium"
    estimated_minutes = task_in.estimated_minutes if task_in.estimated_minutes is not None else 60
    status = task_in.status if task_in.status in ["pending", "completed"] else "pending"

    with get_db_connection() as conn:
        cursor = conn.cursor()
        cursor.execute(
            """
            INSERT INTO tasks (task_id, user_id, title, description, priority, status, due_date, created_at, completed_at, elapsed_seconds, difficulty_weight, timer_started_at, velocity_score, estimated_minutes, updated_at, deleted_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            ON CONFLICT(task_id) DO UPDATE SET
                title=excluded.title, description=excluded.description, priority=excluded.priority, status=excluded.status,
                due_date=excluded.due_date, completed_at=excluded.completed_at, elapsed_seconds=excluded.elapsed_seconds,
                difficulty_weight=excluded.difficulty_weight, timer_started_at=excluded.timer_started_at,
                velocity_score=excluded.velocity_score, estimated_minutes=excluded.estimated_minutes,
                updated_at=excluded.updated_at, deleted_at=excluded.deleted_at
            """,
            (
                task_id, user_id, task_in.title, task_in.description or "", priority, status, task_in.due_date,
                created_at, task_in.completed_at, task_in.elapsed_seconds or 0, task_in.difficulty_weight or 2,
                task_in.timer_started_at, task_in.velocity_score or 0.0, estimated_minutes, updated_at, task_in.deleted_at,
            )
        )
        conn.commit()

    return get_task_by_id(task_id, user_id)

def get_tasks(user_id: str, status: Optional[str] = None, priority: Optional[str] = None, since: Optional[str] = None) -> List[TaskResponse]:
    query = "SELECT * FROM tasks WHERE user_id = ?"
    params = [user_id]

    if since:
        query += " AND COALESCE(updated_at, created_at) > ?"
        params.append(since)
    else:
        query += " AND deleted_at IS NULL"

    if status and status.lower() != "all":
        query += " AND status = ?"
        params.append(status.lower())

    if priority and priority.lower() != "all":
        query += " AND priority = ?"
        params.append(priority.capitalize())

    query += " ORDER BY created_at DESC"

    with get_db_connection() as conn:
        cursor = conn.cursor()
        cursor.execute(query, params)
        rows = cursor.fetchall()
        return [_row_to_response(row) for row in rows]

def get_task_by_id(task_id: str, user_id: str) -> Optional[TaskResponse]:
    with get_db_connection() as conn:
        cursor = conn.cursor()
        cursor.execute("SELECT * FROM tasks WHERE task_id = ? AND user_id = ?", (task_id, user_id))
        row = cursor.fetchone()
        if not row:
            return None
        return _row_to_response(row)

def update_task(task_id: str, task_in: TaskUpdate, user_id: str) -> Optional[TaskResponse]:
    existing = get_task_by_id(task_id, user_id)
    if not existing:
        return None

    updates = []
    params = []

    if task_in.title is not None:
        updates.append("title = ?")
        params.append(task_in.title)
    if task_in.description is not None:
        updates.append("description = ?")
        params.append(task_in.description)
    if task_in.priority is not None:
        p = task_in.priority.capitalize()
        if p in ["Low", "Medium", "High"]:
            updates.append("priority = ?")
            params.append(p)
    if task_in.status is not None:
        s = task_in.status.lower()
        if s in ["pending", "completed"]:
            updates.append("status = ?")
            params.append(s)
            # Only touch completed_at when the completion state actually changes.
            if s == "completed" and existing.status != "completed":
                updates.append("completed_at = ?")
                params.append(datetime.now(timezone.utc).isoformat())
            elif s == "pending" and existing.status == "completed":
                updates.append("completed_at = NULL")
    if task_in.due_date is not None:
        updates.append("due_date = ?")
        params.append(task_in.due_date)
    if task_in.elapsed_seconds is not None:
        updates.append("elapsed_seconds = ?")
        params.append(task_in.elapsed_seconds)
    if task_in.difficulty_weight is not None:
        updates.append("difficulty_weight = ?")
        params.append(task_in.difficulty_weight)
    if task_in.timer_started_at is not None:
        updates.append("timer_started_at = ?")
        params.append(task_in.timer_started_at)
    if task_in.velocity_score is not None:
        updates.append("velocity_score = ?")
        params.append(task_in.velocity_score)
    if task_in.estimated_minutes is not None:
        updates.append("estimated_minutes = ?")
        params.append(task_in.estimated_minutes)
    if task_in.completed_at is not None:
        updates.append("completed_at = ?")
        params.append(task_in.completed_at)
    if task_in.deleted_at is not None:
        updates.append("deleted_at = ?")
        params.append(task_in.deleted_at)

    if not updates:
        return existing

    updates.append("updated_at = ?")
    params.append(task_in.updated_at or datetime.now(timezone.utc).isoformat())
    params.extend([task_id, user_id])
    sql = f"UPDATE tasks SET {', '.join(updates)} WHERE task_id = ? AND user_id = ?"

    with get_db_connection() as conn:
        cursor = conn.cursor()
        cursor.execute(sql, params)
        conn.commit()

    return get_task_by_id(task_id, user_id)

def delete_task(task_id: str, user_id: str) -> bool:
    now = datetime.now(timezone.utc).isoformat()
    with get_db_connection() as conn:
        cursor = conn.cursor()
        cursor.execute(
            "UPDATE tasks SET deleted_at = ?, updated_at = ? WHERE task_id = ? AND user_id = ? AND deleted_at IS NULL",
            (now, now, task_id, user_id),
        )
        conn.commit()
        return cursor.rowcount > 0

def toggle_complete_task(task_id: str, user_id: str) -> Optional[TaskResponse]:
    existing = get_task_by_id(task_id, user_id)
    if not existing:
        return None

    new_status = "pending" if existing.status == "completed" else "completed"
    completed_at = datetime.now(timezone.utc).isoformat() if new_status == "completed" else None
    now = datetime.now(timezone.utc).isoformat()

    with get_db_connection() as conn:
        cursor = conn.cursor()
        cursor.execute(
            "UPDATE tasks SET status = ?, completed_at = ?, updated_at = ? WHERE task_id = ? AND user_id = ?",
            (new_status, completed_at, now, task_id, user_id)
        )
        conn.commit()

    return get_task_by_id(task_id, user_id)


def update_timer_state(task_id: str, timer_in: TimerUpdate, user_id: str) -> Optional[TaskResponse]:
    """Persists timer progress and optionally completes the task."""
    existing = get_task_by_id(task_id, user_id)
    if not existing:
        return None

    updates = [
        "elapsed_seconds = ?",
        "timer_started_at = ?",
        "velocity_score = ?",
        "updated_at = ?",
    ]
    params = [timer_in.elapsed_seconds, timer_in.timer_started_at, timer_in.velocity_score, datetime.now(timezone.utc).isoformat()]

    if timer_in.complete:
        updates.append("status = ?")
        params.append("completed")
        if existing.status != "completed":
            updates.append("completed_at = ?")
            params.append(datetime.now(timezone.utc).isoformat())

    params.extend([task_id, user_id])
    sql = f"UPDATE tasks SET {', '.join(updates)} WHERE task_id = ? AND user_id = ?"

    with get_db_connection() as conn:
        cursor = conn.cursor()
        cursor.execute(sql, params)
        conn.commit()

    return get_task_by_id(task_id, user_id)


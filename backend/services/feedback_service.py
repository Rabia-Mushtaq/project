import uuid
from datetime import datetime, timezone
from typing import List

from backend.database import get_db_connection
from backend.models.feedback_schemas import FeedbackCreate, FeedbackResponse


def _row_to_response(row) -> FeedbackResponse:
    return FeedbackResponse(
        feed_id=row["feed_id"],
        rating=int(row["rating"]),
        description=row["description"] or "",
        accuracy_match=bool(row["accuracy_match"]),
        category=row["category"],
        created_at=row["created_at"],
        updated_at=row["updated_at"],
        deleted_at=row["deleted_at"] if "deleted_at" in row.keys() else None,
    )


def create_feedback(payload: FeedbackCreate, user_id: str) -> FeedbackResponse:
    now = datetime.now(timezone.utc).isoformat()
    feed_id = payload.feed_id or f"feed_{uuid.uuid4().hex[:12]}"
    created_at = payload.created_at or now
    updated_at = payload.updated_at or now
    with get_db_connection() as conn:
        cur = conn.cursor()
        cur.execute(
            """
            INSERT INTO feedbacks (feed_id, user_id, rating, description, accuracy_match, category, created_at, updated_at, deleted_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
            ON CONFLICT(feed_id) DO UPDATE SET
                rating=excluded.rating, description=excluded.description, accuracy_match=excluded.accuracy_match,
                category=excluded.category, updated_at=excluded.updated_at, deleted_at=excluded.deleted_at
            """,
            (feed_id, user_id, payload.rating, payload.description, 1 if payload.accuracy_match else 0, payload.category, created_at, updated_at, payload.deleted_at),
        )
        conn.commit()
        cur.execute("SELECT * FROM feedbacks WHERE feed_id = ? AND user_id = ?", (feed_id, user_id))
        return _row_to_response(cur.fetchone())


def list_feedback(user_id: str, since: str | None = None) -> List[FeedbackResponse]:
    with get_db_connection() as conn:
        cur = conn.cursor()
        if since:
            cur.execute("SELECT * FROM feedbacks WHERE user_id = ? AND updated_at > ? ORDER BY created_at DESC", (user_id, since))
        else:
            cur.execute("SELECT * FROM feedbacks WHERE user_id = ? AND deleted_at IS NULL ORDER BY created_at DESC", (user_id,))
        return [_row_to_response(r) for r in cur.fetchall()]

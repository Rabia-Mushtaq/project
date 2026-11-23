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
    )


def create_feedback(payload: FeedbackCreate, user_id: str) -> FeedbackResponse:
    now = datetime.now(timezone.utc).isoformat()
    feed_id = f"feed_{uuid.uuid4().hex[:12]}"
    with get_db_connection() as conn:
        cur = conn.cursor()
        cur.execute(
            """
            INSERT INTO feedbacks (feed_id, user_id, rating, description, accuracy_match, category, created_at, updated_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (feed_id, user_id, payload.rating, payload.description, 1 if payload.accuracy_match else 0, payload.category, now, now),
        )
        conn.commit()
        cur.execute("SELECT * FROM feedbacks WHERE feed_id = ? AND user_id = ?", (feed_id, user_id))
        return _row_to_response(cur.fetchone())


def list_feedback(user_id: str) -> List[FeedbackResponse]:
    with get_db_connection() as conn:
        cur = conn.cursor()
        cur.execute("SELECT * FROM feedbacks WHERE user_id = ? ORDER BY created_at DESC", (user_id,))
        return [_row_to_response(r) for r in cur.fetchall()]

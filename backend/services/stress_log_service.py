import uuid
from datetime import datetime, timezone
from typing import List, Optional

from backend.database import get_db_connection
from backend.models.stress_log_schemas import StressLogCreate, StressLogResponse


def _row_to_response(row) -> StressLogResponse:
    return StressLogResponse(
        stress_id=row["stress_id"],
        stress_label=row["stress_label"],
        confidence_score=float(row["confidence_score"]),
        recorded_at=row["recorded_at"],
        model_name=row["model_name"],
        audio_duration_seconds=row["audio_duration_seconds"],
        jitter_val=row["jitter_val"],
        shimmer_val=row["shimmer_val"],
        pitch_f0=row["pitch_f0"],
        transcript=row["transcript"],
        text_stress_label=row["text_stress_label"] if "text_stress_label" in row.keys() else None,
        text_confidence_score=(
            row["text_confidence_score"] if "text_confidence_score" in row.keys() else None
        ),
        text_model_name=row["text_model_name"] if "text_model_name" in row.keys() else None,
        pss4_score=row["pss4_score"],
        task_id=row["task_id"],
        task_title=row["task_title"],
        created_at=row["created_at"],
        updated_at=row["updated_at"],
        deleted_at=row["deleted_at"] if "deleted_at" in row.keys() else None,
    )


def create_stress_log(payload: StressLogCreate, user_id: str) -> StressLogResponse:
    now = datetime.now(timezone.utc).isoformat()
    stress_id = payload.stress_id or f"stress_{uuid.uuid4().hex[:12]}"
    recorded_at = payload.recorded_at or now
    updated_at = payload.updated_at or now
    with get_db_connection() as conn:
        cur = conn.cursor()
        cur.execute(
            """
            INSERT INTO stress_logs (
                stress_id, user_id, stress_label, confidence_score, recorded_at, model_name,
                audio_duration_seconds, jitter_val, shimmer_val, pitch_f0, transcript,
                text_stress_label, text_confidence_score, text_model_name,
                pss4_score, task_id, task_title, created_at, updated_at, deleted_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            ON CONFLICT(stress_id) DO UPDATE SET
                stress_label=excluded.stress_label, confidence_score=excluded.confidence_score,
                recorded_at=excluded.recorded_at, model_name=excluded.model_name,
                audio_duration_seconds=excluded.audio_duration_seconds, jitter_val=excluded.jitter_val,
                shimmer_val=excluded.shimmer_val, pitch_f0=excluded.pitch_f0, transcript=excluded.transcript,
                text_stress_label=excluded.text_stress_label,
                text_confidence_score=excluded.text_confidence_score,
                text_model_name=excluded.text_model_name,
                pss4_score=excluded.pss4_score, task_id=excluded.task_id, task_title=excluded.task_title,
                updated_at=excluded.updated_at, deleted_at=excluded.deleted_at
            """,
            (
                stress_id, user_id, payload.stress_label, payload.confidence_score, recorded_at,
                payload.model_name, payload.audio_duration_seconds, payload.jitter_val,
                payload.shimmer_val, payload.pitch_f0, payload.transcript,
                payload.text_stress_label, payload.text_confidence_score, payload.text_model_name,
                payload.pss4_score, payload.task_id, payload.task_title, now, updated_at, payload.deleted_at,
            ),
        )
        conn.commit()
    return get_stress_log(stress_id, user_id)


def list_stress_logs(user_id: str, since: str | None = None) -> List[StressLogResponse]:
    with get_db_connection() as conn:
        cur = conn.cursor()
        if since:
            cur.execute(
                "SELECT * FROM stress_logs WHERE user_id = ? AND updated_at > ? ORDER BY recorded_at DESC",
                (user_id, since),
            )
        else:
            cur.execute(
                "SELECT * FROM stress_logs WHERE user_id = ? AND deleted_at IS NULL ORDER BY recorded_at DESC",
                (user_id,),
            )
        return [_row_to_response(r) for r in cur.fetchall()]


def get_stress_log(stress_id: str, user_id: str) -> Optional[StressLogResponse]:
    with get_db_connection() as conn:
        cur = conn.cursor()
        cur.execute("SELECT * FROM stress_logs WHERE stress_id = ? AND user_id = ?", (stress_id, user_id))
        row = cur.fetchone()
        return _row_to_response(row) if row else None

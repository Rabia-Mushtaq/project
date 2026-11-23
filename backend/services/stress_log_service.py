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
        pss4_score=row["pss4_score"],
        task_id=row["task_id"],
        task_title=row["task_title"],
        created_at=row["created_at"],
        updated_at=row["updated_at"],
    )


def create_stress_log(payload: StressLogCreate, user_id: str) -> StressLogResponse:
    now = datetime.now(timezone.utc).isoformat()
    stress_id = f"stress_{uuid.uuid4().hex[:12]}"
    recorded_at = payload.recorded_at or now
    with get_db_connection() as conn:
        cur = conn.cursor()
        cur.execute(
            """
            INSERT INTO stress_logs (
                stress_id, user_id, stress_label, confidence_score, recorded_at, model_name,
                audio_duration_seconds, jitter_val, shimmer_val, pitch_f0, transcript,
                pss4_score, task_id, task_title, created_at, updated_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                stress_id, user_id, payload.stress_label, payload.confidence_score, recorded_at,
                payload.model_name, payload.audio_duration_seconds, payload.jitter_val,
                payload.shimmer_val, payload.pitch_f0, payload.transcript, payload.pss4_score,
                payload.task_id, payload.task_title, now, now,
            ),
        )
        conn.commit()
    return get_stress_log(stress_id, user_id)


def list_stress_logs(user_id: str) -> List[StressLogResponse]:
    with get_db_connection() as conn:
        cur = conn.cursor()
        cur.execute(
            "SELECT * FROM stress_logs WHERE user_id = ? ORDER BY recorded_at DESC",
            (user_id,),
        )
        return [_row_to_response(r) for r in cur.fetchall()]


def get_stress_log(stress_id: str, user_id: str) -> Optional[StressLogResponse]:
    with get_db_connection() as conn:
        cur = conn.cursor()
        cur.execute("SELECT * FROM stress_logs WHERE stress_id = ? AND user_id = ?", (stress_id, user_id))
        row = cur.fetchone()
        return _row_to_response(row) if row else None

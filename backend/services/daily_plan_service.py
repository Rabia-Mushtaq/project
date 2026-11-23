import json
from datetime import datetime, timezone
from typing import List, Optional

from backend.database import get_db_connection
from backend.models.daily_plan_schemas import DailyPlanResponse, DailyPlanUpsert


def _utcnow_iso() -> str:
    return datetime.now(timezone.utc).isoformat()


def _row_to_plan(row) -> DailyPlanResponse:
    return DailyPlanResponse(
        date=row["date"],
        stress_checked=bool(row["stress_checked"]),
        questionnaire_done=bool(row["questionnaire_done"]),
        plan_created=bool(row["plan_created"]),
        questionnaire_score=row["questionnaire_score"],
        stress_label=row["stress_label"],
        stress_confidence=row["stress_confidence"],
        task_ids=json.loads(row["task_ids_json"] or "[]"),
        metrics=json.loads(row["metrics_json"] or "[]"),
        updated_at=row["updated_at"],
        deleted_at=row["deleted_at"],
    )


def list_daily_plans(user_id: str, since: Optional[str] = None) -> List[DailyPlanResponse]:
    with get_db_connection() as conn:
        cur = conn.cursor()
        query = "SELECT * FROM daily_plans WHERE user_id=?"
        params = [user_id]
        if since:
            query += " AND updated_at > ?"
            params.append(since)
        query += " ORDER BY date ASC"
        cur.execute(query, params)
        return [_row_to_plan(r) for r in cur.fetchall()]


def upsert_daily_plan(user_id: str, payload: DailyPlanUpsert) -> DailyPlanResponse:
    updated_at = payload.updated_at or _utcnow_iso()
    with get_db_connection() as conn:
        cur = conn.cursor()
        cur.execute("SELECT updated_at FROM daily_plans WHERE user_id=? AND date=?", (user_id, payload.date))
        row = cur.fetchone()
        if row and row["updated_at"] and row["updated_at"] > updated_at:
            cur.execute("SELECT * FROM daily_plans WHERE user_id=? AND date=?", (user_id, payload.date))
            return _row_to_plan(cur.fetchone())
        cur.execute(
            """
            INSERT INTO daily_plans (
                user_id, date, stress_checked, questionnaire_done, plan_created,
                questionnaire_score, stress_label, stress_confidence, task_ids_json, metrics_json, updated_at, deleted_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            ON CONFLICT(user_id, date) DO UPDATE SET
                stress_checked=excluded.stress_checked,
                questionnaire_done=excluded.questionnaire_done,
                plan_created=excluded.plan_created,
                questionnaire_score=excluded.questionnaire_score,
                stress_label=excluded.stress_label,
                stress_confidence=excluded.stress_confidence,
                task_ids_json=excluded.task_ids_json,
                metrics_json=excluded.metrics_json,
                updated_at=excluded.updated_at,
                deleted_at=excluded.deleted_at
            """,
            (
                user_id,
                payload.date,
                1 if payload.stress_checked else 0,
                1 if payload.questionnaire_done else 0,
                1 if payload.plan_created else 0,
                payload.questionnaire_score,
                payload.stress_label,
                payload.stress_confidence,
                json.dumps(payload.task_ids),
                json.dumps([m.model_dump() for m in payload.metrics]),
                updated_at,
                payload.deleted_at,
            ),
        )
        conn.commit()
        cur.execute("SELECT * FROM daily_plans WHERE user_id=? AND date=?", (user_id, payload.date))
        return _row_to_plan(cur.fetchone())

from typing import List, Optional
from fastapi import APIRouter, Depends, Query

from backend.models.daily_plan_schemas import DailyPlanResponse, DailyPlanUpsert
from backend.services.auth_service import get_current_user
from backend.services.daily_plan_service import list_daily_plans, upsert_daily_plan

router = APIRouter(prefix="/daily-plans", tags=["Daily Plans"])


@router.get("", response_model=List[DailyPlanResponse])
def get_daily_plans(since: Optional[str] = Query(default=None), current_user=Depends(get_current_user)):
    return list_daily_plans(current_user.user_id, since=since)


@router.put("", response_model=DailyPlanResponse)
def put_daily_plan(payload: DailyPlanUpsert, current_user=Depends(get_current_user)):
    return upsert_daily_plan(current_user.user_id, payload)

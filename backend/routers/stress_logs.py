from typing import List

from fastapi import APIRouter, Depends, HTTPException, status

from backend.models.stress_log_schemas import StressLogCreate, StressLogResponse
from backend.models.user_schemas import UserResponse
from backend.services import auth_service, stress_log_service

router = APIRouter(prefix="/stress-logs", tags=["Stress Logs"])


@router.post("", response_model=StressLogResponse, status_code=status.HTTP_201_CREATED)
def create_stress_log(payload: StressLogCreate, current_user: UserResponse = Depends(auth_service.get_current_user)):
    try:
        return stress_log_service.create_stress_log(payload, current_user.user_id)
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to create stress log: {str(e)}")


@router.get("", response_model=List[StressLogResponse])
def list_stress_logs(since: str | None = None, current_user: UserResponse = Depends(auth_service.get_current_user)):
    return stress_log_service.list_stress_logs(current_user.user_id, since=since)

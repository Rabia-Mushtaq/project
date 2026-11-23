from fastapi import APIRouter, Depends, HTTPException
from backend.models.dashboard_schemas import DashboardResponse
from backend.models.user_schemas import UserResponse
from backend.services import auth_service
from backend.services.dashboard_service import get_dashboard_statistics

router = APIRouter(tags=["Productivity Dashboard"])

@router.get("/dashboard", response_model=DashboardResponse)
def get_dashboard(current_user: UserResponse = Depends(auth_service.get_current_user)):
    """
    Returns productivity dashboard statistics retrieved persistently from SQLite.
    The daily score uses difficulty-adjusted completion C_d and time efficiency V_d
    from productivity_formula.md. No score is returned when there are no daily entries.
    """
    try:
        return get_dashboard_statistics(current_user.user_id)
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to compute dashboard statistics: {str(e)}")


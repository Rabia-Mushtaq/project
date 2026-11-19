from fastapi import APIRouter, HTTPException
from backend.models.dashboard_schemas import DashboardResponse
from backend.services.dashboard_service import get_dashboard_statistics

router = APIRouter(tags=["Productivity Dashboard"])

@router.get("/dashboard", response_model=DashboardResponse)
def get_dashboard():
    """
    Returns productivity dashboard statistics retrieved persistently from SQLite.
    The daily score uses difficulty-adjusted completion C_d and time efficiency V_d
    from productivity_formula.md. No score is returned when there are no daily entries.
    """
    try:
        stats = get_dashboard_statistics()
        return stats
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to compute dashboard statistics: {str(e)}")


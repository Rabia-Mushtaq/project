from fastapi import APIRouter, HTTPException
from backend.models.dashboard_schemas import DashboardResponse
from backend.services.dashboard_service import get_dashboard_statistics

router = APIRouter(tags=["Productivity Dashboard"])

@router.get("/dashboard", response_model=DashboardResponse)
def get_dashboard():
    """
    Returns productivity dashboard statistics retrieved persistently from SQLite.
    Includes total tasks, completed, pending, completion percentage, and productivity label.
    """
    try:
        stats = get_dashboard_statistics()
        return stats
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to compute dashboard statistics: {str(e)}")


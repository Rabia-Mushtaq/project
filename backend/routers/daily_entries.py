from typing import List, Optional

from fastapi import APIRouter, Depends, HTTPException, Query, status

from backend.models.daily_entry_schemas import DailyTaskEntryCreate, DailyTaskEntryResponse
from backend.models.user_schemas import UserResponse
from backend.services import auth_service, daily_entry_service

router = APIRouter(prefix="/daily-entries", tags=["Daily Task Entries"])


@router.post("", response_model=DailyTaskEntryResponse, status_code=status.HTTP_201_CREATED)
def create_daily_entry(entry_in: DailyTaskEntryCreate, current_user: UserResponse = Depends(auth_service.get_current_user)):
    try:
        return daily_entry_service.create_entry(entry_in, current_user.user_id)
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to create daily entry: {str(e)}")


@router.get("", response_model=List[DailyTaskEntryResponse])
def get_daily_entries(
    entry_date: Optional[str] = Query(None, pattern=r"^\d{4}-\d{2}-\d{2}$", description="Filter by local date YYYY-MM-DD"),
    current_user: UserResponse = Depends(auth_service.get_current_user),
):
    try:
        return daily_entry_service.list_entries(current_user.user_id, entry_date)
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to fetch daily entries: {str(e)}")


@router.post("/sync", response_model=List[DailyTaskEntryResponse])
def sync_daily_entries(
    entry_date: Optional[str] = Query(None, pattern=r"^\d{4}-\d{2}-\d{2}$", description="Local date YYYY-MM-DD, defaults to today"),
    current_user: UserResponse = Depends(auth_service.get_current_user),
):
    try:
        return daily_entry_service.sync_entries_from_tasks(current_user.user_id, entry_date)
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to sync daily entries: {str(e)}")


@router.delete("/{entry_id}", status_code=status.HTTP_200_OK)
def delete_daily_entry(entry_id: str, current_user: UserResponse = Depends(auth_service.get_current_user)):
    if not daily_entry_service.delete_entry(entry_id, current_user.user_id):
        raise HTTPException(status_code=404, detail=f"Daily entry '{entry_id}' not found.")
    return {"message": "Daily entry successfully deleted", "entry_id": entry_id}

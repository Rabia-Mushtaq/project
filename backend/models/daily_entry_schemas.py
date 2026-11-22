from typing import Optional, Union

from pydantic import BaseModel, Field


class DailyTaskEntryCreate(BaseModel):
    task_id: Optional[str] = Field(default=None, description="Source task ID, when the entry comes from a task")
    entry_date: str = Field(..., pattern=r"^\d{4}-\d{2}-\d{2}$", description="Local date in YYYY-MM-DD format")
    expected_minutes: float = Field(..., gt=0, description="Allocated expected time E_i in minutes")
    actual_minutes: float = Field(default=0, ge=0, description="Actual time A_i spent in minutes")
    completion_percentage: float = Field(default=0, ge=0, le=100, description="Completion percentage 0-100, converted to p_i before calculation")
    difficulty: Union[int, str] = Field(default="Medium", description="Low/Medium/High or 1/3/5, normalized to 1/3/5")
    parent_task_id: Optional[str] = Field(default=None, description="Parent task ID when this entry is a subtask or daily portion")


class DailyTaskEntryResponse(BaseModel):
    entry_id: str
    task_id: Optional[str] = None
    entry_date: str
    expected_minutes: float
    actual_minutes: float
    completion_percentage: float
    difficulty: int
    parent_task_id: Optional[str] = None
    source: str = "manual"

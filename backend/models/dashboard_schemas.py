from typing import Dict, Optional

from pydantic import BaseModel, Field


class DashboardResponse(BaseModel):
    total_tasks: int = Field(..., description="Total number of tasks")
    completed_tasks: int = Field(..., description="Completed tasks count")
    pending_tasks: int = Field(..., description="Pending tasks count")
    completion_percentage: float = Field(..., description="Percentage of tasks completed")
    productivity_label: Optional[str] = Field(
        default=None,
        description="Daily productivity label: Low or Optimal. Null when there are no valid daily entries",
    )
    productivity_score: Optional[float] = Field(
        default=None,
        description="Daily productivity score from 0 to 100. Null when there are no valid daily entries",
    )
    completion_component: Optional[float] = Field(
        default=None,
        description="Difficulty-adjusted completion C_d as a percentage",
    )
    time_efficiency: Optional[float] = Field(
        default=None,
        description="Time efficiency V_d as a percentage, capped at 100",
    )
    daily_total_entries: int = Field(default=0, description="Valid daily task entries used in the formula")
    daily_total_tasks: int = Field(default=0, description="Tasks belonging to today")
    daily_completed_tasks: int = Field(default=0, description="Tasks completed today")
    daily_total_elapsed_seconds: int = Field(default=0, description="Time spent on today's tasks in seconds")
    daily_completed_elapsed_seconds: int = Field(default=0, description="Time spent on today's completed tasks in seconds")
    status_distribution: Dict[str, int] = Field(default_factory=dict, description="Count of tasks by status")
    priority_distribution: Dict[str, int] = Field(default_factory=dict, description="Count of tasks by priority")

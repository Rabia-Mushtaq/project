from typing import Dict, Optional
from pydantic import BaseModel, Field

class DashboardResponse(BaseModel):
    total_tasks: int = Field(..., description="Total number of tasks")
    completed_tasks: int = Field(..., description="Completed tasks count")
    pending_tasks: int = Field(..., description="Pending tasks count")
    completion_percentage: float = Field(..., description="Percentage of tasks completed")
    productivity_label: str = Field(..., description="Daily productivity label: Low, Optimal, or Burnout")
    productivity_score: Optional[float] = Field(default=None, description="Daily productivity score from 0 to 100")
    time_efficiency: float = Field(default=0.0, description="Time spent on today's completed tasks as a percentage of today's total time")
    task_efficiency: float = Field(default=0.0, description="Today's completed tasks as a percentage of today's total tasks")
    daily_total_tasks: int = Field(default=0, description="Tasks belonging to today")
    daily_completed_tasks: int = Field(default=0, description="Tasks completed today")
    daily_total_elapsed_seconds: int = Field(default=0, description="Time spent on today's tasks in seconds")
    daily_completed_elapsed_seconds: int = Field(default=0, description="Time spent on today's completed tasks in seconds")
    status_distribution: Dict[str, int] = Field(default_factory=dict, description="Count of tasks by status")
    priority_distribution: Dict[str, int] = Field(default_factory=dict, description="Count of tasks by priority")

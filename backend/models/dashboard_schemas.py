from typing import Dict, Optional
from pydantic import BaseModel, Field

class DashboardResponse(BaseModel):
    total_tasks: int = Field(..., description="Total number of tasks")
    completed_tasks: int = Field(..., description="Completed tasks count")
    pending_tasks: int = Field(..., description="Pending tasks count")
    completion_percentage: float = Field(..., description="Percentage of tasks completed")
    productivity_label: str = Field(..., description="Productivity label: Formula Pending (Awaiting User Formula)")
    productivity_score: Optional[float] = Field(default=None, description="Productivity numerical score")
    status_distribution: Dict[str, int] = Field(default_factory=dict, description="Count of tasks by status")
    priority_distribution: Dict[str, int] = Field(default_factory=dict, description="Count of tasks by priority")


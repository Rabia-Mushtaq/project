from typing import Optional
from pydantic import BaseModel, Field

class TaskBase(BaseModel):
    title: str = Field(..., min_length=1, description="Task title")
    description: Optional[str] = Field(default="", description="Task description")
    priority: str = Field(default="Medium", description="Priority level: Low, Medium, High")
    due_date: Optional[str] = Field(default=None, description="ISO-8601 formatted due date and time")
    estimated_minutes: Optional[int] = Field(default=60, description="Estimated completion time in minutes")

class TaskCreate(TaskBase):
    task_id: Optional[str] = None
    status: Optional[str] = "pending"
    created_at: Optional[str] = None
    completed_at: Optional[str] = None
    elapsed_seconds: Optional[int] = 0
    difficulty_weight: Optional[int] = Field(default=2, description="Cognitive difficulty weight 1-3")
    timer_started_at: Optional[str] = None
    velocity_score: Optional[float] = 0.0
    updated_at: Optional[str] = None
    deleted_at: Optional[str] = None

class TaskUpdate(BaseModel):
    title: Optional[str] = None
    description: Optional[str] = None
    priority: Optional[str] = None
    status: Optional[str] = None
    due_date: Optional[str] = None
    elapsed_seconds: Optional[int] = None
    difficulty_weight: Optional[int] = None
    timer_started_at: Optional[str] = None
    velocity_score: Optional[float] = None
    estimated_minutes: Optional[int] = None
    completed_at: Optional[str] = None
    updated_at: Optional[str] = None
    deleted_at: Optional[str] = None


class TimerUpdate(BaseModel):
    elapsed_seconds: int = Field(default=0, ge=0, description="Accumulated time in seconds")
    timer_started_at: Optional[str] = Field(default=None, description="UTC ISO timestamp while running, null when paused")
    velocity_score: Optional[float] = Field(default=None, description="Computed task velocity")
    complete: bool = Field(default=False, description="Whether stopping the timer completes the task")


class TaskResponse(BaseModel):
    task_id: str
    title: str
    description: str
    priority: str
    status: str
    due_date: Optional[str] = None
    created_at: str
    completed_at: Optional[str] = None
    elapsed_seconds: int = 0
    difficulty_weight: int = 2
    timer_started_at: Optional[str] = None
    velocity_score: float = 0.0
    estimated_minutes: int = 60
    updated_at: Optional[str] = None
    deleted_at: Optional[str] = None


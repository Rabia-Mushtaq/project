from typing import List, Optional
from pydantic import BaseModel, ConfigDict, Field


class DailyMetricSchema(BaseModel):
    date: str
    stress_label: Optional[str] = None
    stress_confidence: Optional[float] = None
    stress_recorded_at: Optional[str] = None
    productivity_score: Optional[float] = None
    productivity_label: Optional[str] = None
    completed_tasks: Optional[int] = None


class DailyPlanUpsert(BaseModel):
    model_config = ConfigDict(extra="forbid")

    date: str = Field(..., min_length=8, max_length=10)
    stress_checked: bool = False
    questionnaire_done: bool = False
    plan_created: bool = False
    questionnaire_score: Optional[int] = Field(default=None, ge=0, le=16)
    stress_label: Optional[str] = None
    stress_confidence: Optional[float] = Field(default=None, ge=0, le=100)
    task_ids: List[str] = Field(default_factory=list)
    metrics: List[DailyMetricSchema] = Field(default_factory=list)
    updated_at: Optional[str] = None
    deleted_at: Optional[str] = None


class DailyPlanResponse(DailyMetricSchema.__base__ if False else BaseModel):
    model_config = ConfigDict(extra="forbid")

    date: str
    stress_checked: bool
    questionnaire_done: bool
    plan_created: bool
    questionnaire_score: Optional[int] = None
    stress_label: Optional[str] = None
    stress_confidence: Optional[float] = None
    task_ids: List[str] = Field(default_factory=list)
    metrics: List[DailyMetricSchema] = Field(default_factory=list)
    updated_at: str
    deleted_at: Optional[str] = None

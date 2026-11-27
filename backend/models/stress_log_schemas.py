from typing import Optional

from pydantic import BaseModel, Field


class StressLogCreate(BaseModel):
    stress_id: Optional[str] = None
    stress_label: str
    confidence_score: float = Field(ge=0, le=100)
    recorded_at: Optional[str] = None
    model_name: Optional[str] = None
    audio_duration_seconds: Optional[float] = None
    jitter_val: Optional[float] = None
    shimmer_val: Optional[float] = None
    pitch_f0: Optional[float] = None
    transcript: Optional[str] = None
    text_stress_label: Optional[str] = None
    text_confidence_score: Optional[float] = Field(default=None, ge=0, le=100)
    text_model_name: Optional[str] = None
    pss4_score: Optional[int] = None
    task_id: Optional[str] = None
    task_title: Optional[str] = None
    updated_at: Optional[str] = None
    deleted_at: Optional[str] = None


class StressLogResponse(BaseModel):
    stress_id: str
    stress_label: str
    confidence_score: float
    recorded_at: str
    model_name: Optional[str] = None
    audio_duration_seconds: Optional[float] = None
    jitter_val: Optional[float] = None
    shimmer_val: Optional[float] = None
    pitch_f0: Optional[float] = None
    transcript: Optional[str] = None
    text_stress_label: Optional[str] = None
    text_confidence_score: Optional[float] = Field(default=None, ge=0, le=100)
    text_model_name: Optional[str] = None
    pss4_score: Optional[int] = None
    task_id: Optional[str] = None
    task_title: Optional[str] = None
    created_at: str
    updated_at: str
    deleted_at: Optional[str] = None

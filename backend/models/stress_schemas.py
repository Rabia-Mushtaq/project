from typing import Dict, Optional
from pydantic import BaseModel, Field

class StressPredictionResponse(BaseModel):
    stress_label: str = Field(..., description="Predicted stress label from best_head")
    confidence_score: float = Field(..., description="Model confidence score percentage (0-100)")
    class_probabilities: Optional[Dict[str, float]] = Field(
        default=None,
        description="Per-class probability percentages for Low, Medium, and High stress",
    )
    model_name: Optional[str] = Field(default="hubert_base", description="Backbone model name")
    audio_duration_seconds: Optional[float] = Field(default=None, description="Processed audio duration")
    transcript: Optional[str] = Field(default=None, description="Whisper transcript")
    transcription_model_name: Optional[str] = Field(default=None, description="Transcription model name")
    text_stress_label: Optional[str] = Field(default=None, description="Text stress label")
    text_confidence_score: Optional[float] = Field(
        default=None, ge=0, le=100, description="Text stress confidence score percentage"
    )
    text_model_name: Optional[str] = Field(default=None, description="Text stress model name")


from typing import Optional
from pydantic import BaseModel, Field

class StressPredictionResponse(BaseModel):
    stress_label: str = Field(..., description="Predicted stress label from best_head")
    confidence_score: float = Field(..., description="Model confidence score percentage (0-100)")
    model_name: Optional[str] = Field(default="hubert_base", description="Backbone model name")
    audio_duration_seconds: Optional[float] = Field(default=None, description="Processed audio duration")


from typing import Optional

from pydantic import BaseModel, Field


class FeedbackCreate(BaseModel):
    feed_id: Optional[str] = None
    rating: int = Field(ge=1, le=5)
    description: str = Field(default="")
    accuracy_match: bool = False
    category: str = Field(default="General")
    created_at: Optional[str] = None
    updated_at: Optional[str] = None
    deleted_at: Optional[str] = None


class FeedbackResponse(BaseModel):
    feed_id: str
    rating: int
    description: str
    accuracy_match: bool
    category: str
    created_at: str
    updated_at: str
    deleted_at: Optional[str] = None

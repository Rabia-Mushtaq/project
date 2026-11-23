from typing import List

from fastapi import APIRouter, Depends, HTTPException, status

from backend.models.feedback_schemas import FeedbackCreate, FeedbackResponse
from backend.models.user_schemas import UserResponse
from backend.services import auth_service, feedback_service

router = APIRouter(prefix="/feedback", tags=["Feedback"])


@router.post("", response_model=FeedbackResponse, status_code=status.HTTP_201_CREATED)
def create_feedback(payload: FeedbackCreate, current_user: UserResponse = Depends(auth_service.get_current_user)):
    try:
        return feedback_service.create_feedback(payload, current_user.user_id)
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to create feedback: {str(e)}")


@router.get("", response_model=List[FeedbackResponse])
def list_feedback(since: str | None = None, current_user: UserResponse = Depends(auth_service.get_current_user)):
    return feedback_service.list_feedback(current_user.user_id, since=since)

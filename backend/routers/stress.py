from fastapi import APIRouter, Depends, File, HTTPException, UploadFile
from backend.models.stress_schemas import StressPredictionResponse
from backend.models.user_schemas import UserResponse
from backend.services import auth_service
from backend.services.audio_processor import process_audio_bytes
from backend.services.stress_model import get_classifier

router = APIRouter(tags=["AI Stress Prediction"])

@router.post("/predict-stress", response_model=StressPredictionResponse)
async def predict_stress(
    file: UploadFile = File(...),
    current_user: UserResponse = Depends(auth_service.get_current_user),
):
    """
    Accepts recorded audio uploaded from Flutter, processes it through
    the HuBERT-based AI stress prediction model (best_head.pt / best_head.pk),
    and returns the predicted stress label and confidence score.
    """
    if not file or not file.filename:
        raise HTTPException(status_code=400, detail="No audio file was uploaded.")

    try:
        audio_bytes = await file.read()
    except Exception as e:
        raise HTTPException(status_code=400, detail=f"Failed to read uploaded audio data: {str(e)}")

    # Preprocess and validate audio (16 kHz mono float32)
    audio_data = process_audio_bytes(audio_bytes, filename=file.filename)
    duration_seconds = round(len(audio_data) / 16000.0, 2)

    # Run inference through the HuBERT classification head
    try:
        classifier = get_classifier()
        stress_label, confidence_score = classifier.predict(audio_data, sample_rate=16000)
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"AI inference error: {str(e)}")

    return StressPredictionResponse(
        stress_label=stress_label,
        confidence_score=confidence_score,
        model_name=classifier.model_name,
        audio_duration_seconds=duration_seconds,
    )


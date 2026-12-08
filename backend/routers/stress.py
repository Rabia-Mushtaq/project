import logging

from fastapi import APIRouter, Depends, File, HTTPException, UploadFile

from backend.models.stress_schemas import StressPredictionResponse
from backend.models.user_schemas import UserResponse
from backend.services import auth_service
from backend.services.audio_processor import process_audio_bytes
from backend.services.stress_model import get_classifier
from backend.services.text_stress_service import ID_TO_LABEL, get_text_stress_analyzer, normalize_label
from backend.services.transcription_service import (
    get_transcription_model_name,
    get_transcription_service,
)

router = APIRouter(tags=["AI Stress Prediction"])
logger = logging.getLogger("cognivoice.stress")


@router.post("/predict-stress", response_model=StressPredictionResponse)
async def predict_stress(
    file: UploadFile = File(...),
    current_user: UserResponse = Depends(auth_service.get_current_user),
):
    if not file or not file.filename:
        raise HTTPException(status_code=400, detail="No audio file was uploaded.")

    try:
        audio_bytes = await file.read()
    except Exception as e:
        raise HTTPException(status_code=400, detail=f"Failed to read uploaded audio data: {str(e)}")

    audio_data = process_audio_bytes(audio_bytes, filename=file.filename)
    duration_seconds = round(len(audio_data) / 16000.0, 2)

    try:
        classifier = get_classifier()
        stress_label, confidence_score, class_probabilities = classifier.predict(
            audio_data, sample_rate=16000
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"AI inference error: {str(e)}")

    try:
        transcript = get_transcription_service().transcribe(audio_data)
    except Exception as e:
        logger.warning("Transcription skipped after failure: %s", e)
        transcript = ""

    text_stress_label = None
    text_confidence_score = None
    text_model_name = None

    if transcript:
        try:
            text_result = get_text_stress_analyzer().predict_text(transcript)
        except Exception as e:
            logger.warning("Text stress analysis skipped after failure: %s", e)
            text_result = None
        if text_result:
            text_stress_label = ID_TO_LABEL[
                normalize_label(text_result.get("overall_stress_label"))
            ]
            raw_confidence = text_result.get("confidence_score")
            if raw_confidence is not None:
                text_confidence_score = round(max(0.0, min(100.0, float(raw_confidence))), 1)
            text_model_name = text_result.get("model_name")

    return StressPredictionResponse(
        stress_label=stress_label,
        confidence_score=confidence_score,
        class_probabilities=class_probabilities,
        model_name=classifier.model_name,
        audio_duration_seconds=duration_seconds,
        transcript=transcript or None,
        transcription_model_name=get_transcription_model_name() if transcript else None,
        text_stress_label=text_stress_label,
        text_confidence_score=text_confidence_score,
        text_model_name=text_model_name,
    )

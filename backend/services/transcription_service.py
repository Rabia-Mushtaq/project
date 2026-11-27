import logging
from typing import Any, Optional

import numpy as np

from backend.config import (
    WHISPER_DEVICE,
    WHISPER_LANGUAGE,
    WHISPER_MODEL_NAME,
    WHISPER_TASK,
)

logger = logging.getLogger("cognivoice.transcription")


class TranscriptionService:
    def __init__(self):
        self.model_name = WHISPER_MODEL_NAME
        self._pipeline = None
        self._load_failed = False

    def _load_pipeline(self):
        if self._pipeline is not None:
            return self._pipeline
        if self._load_failed:
            return None
        try:
            from transformers import pipeline

            device = -1 if str(WHISPER_DEVICE).lower() == "cpu" else WHISPER_DEVICE
            self._pipeline = pipeline(
                task=WHISPER_TASK,
                model=WHISPER_MODEL_NAME,
                device=device,
            )
            return self._pipeline
        except Exception as e:
            self._load_failed = True
            logger.warning("Whisper transcription pipeline unavailable: %s", e)
            return None

    def transcribe(self, waveform: np.ndarray) -> str:
        if waveform is None or len(waveform) == 0:
            return ""
        transcriber = self._load_pipeline()
        if transcriber is None:
            return ""
        try:
            result = transcriber(
                {"array": np.asarray(waveform, dtype=np.float32), "sampling_rate": 16000},
                generate_kwargs={"language": WHISPER_LANGUAGE, "task": WHISPER_TASK},
            )
            text = self._extract_text(result)
            return " ".join(text.split()).strip()
        except Exception as e:
            logger.warning("Whisper transcription failed: %s", e)
            return ""

    @staticmethod
    def _extract_text(result: Any) -> str:
        if isinstance(result, dict):
            return str(result.get("text") or result.get("translation_text") or "")
        if isinstance(result, list) and result:
            first = result[0]
            if isinstance(first, dict):
                return str(first.get("text") or first.get("translation_text") or "")
            return str(first)
        return ""


_transcriber: Optional[TranscriptionService] = None


def get_transcription_service() -> TranscriptionService:
    global _transcriber
    if _transcriber is None:
        _transcriber = TranscriptionService()
    return _transcriber


def get_transcription_model_name() -> str:
    return WHISPER_MODEL_NAME

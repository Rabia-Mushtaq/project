import logging
from typing import Any, Optional

import numpy as np

from backend.config import (
    WHISPER_DEVICE,
    WHISPER_LANGUAGE,
    WHISPER_MODEL_NAME,
    WHISPER_PIPELINE_TASK,
    WHISPER_TASK,
)

logger = logging.getLogger("cognivoice.transcription")


class TranscriptionService:
    def __init__(self):
        self.model_name = WHISPER_MODEL_NAME
        self._pipeline = None
        self._load_failed = False

    def _build_pipeline(self):
        from transformers import pipeline

        device = -1 if str(WHISPER_DEVICE).lower() == "cpu" else WHISPER_DEVICE
        try:
            return pipeline(
                task=WHISPER_PIPELINE_TASK,
                model=WHISPER_MODEL_NAME,
                device=device,
                chunk_length_s=30,
                stride_length_s=5,
            )
        except TypeError:
            return pipeline(
                task=WHISPER_PIPELINE_TASK,
                model=WHISPER_MODEL_NAME,
                device=device,
            )

    def _load_pipeline(self):
        if self._pipeline is not None:
            return self._pipeline
        if self._load_failed:
            return None
        try:
            self._pipeline = self._build_pipeline()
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
        inputs = {
            "array": np.asarray(waveform, dtype=np.float32),
            "sampling_rate": 16000,
        }
        try:
            try:
                result = transcriber(
                    inputs,
                    generate_kwargs={
                        "language": WHISPER_LANGUAGE,
                        "task": WHISPER_TASK,
                    },
                )
            except Exception as e:
                logger.warning(
                    "Whisper generation options were rejected, retrying without them: %s",
                    e,
                )
                result = transcriber(inputs)
            text = self._extract_text(result)
            return " ".join(text.split()).strip()
        except Exception as e:
            logger.warning("Whisper transcription failed: %s", e)
            return ""

    @staticmethod
    def _extract_text(result: Any) -> str:
        if isinstance(result, dict):
            return str(
                result.get("text")
                or result.get("translation_text")
                or " ".join(
                    str(chunk.get("text") or "")
                    for chunk in result.get("chunks", [])
                    if isinstance(chunk, dict)
                )
                or ""
            )
        if isinstance(result, list):
            texts = []
            for item in result:
                if isinstance(item, dict):
                    texts.append(str(item.get("text") or item.get("translation_text") or ""))
                else:
                    texts.append(str(item))
            return " ".join(texts)
        return ""


_transcriber: Optional[TranscriptionService] = None


def get_transcription_service() -> TranscriptionService:
    global _transcriber
    if _transcriber is None:
        _transcriber = TranscriptionService()
    return _transcriber


def get_transcription_model_name() -> str:
    return WHISPER_MODEL_NAME

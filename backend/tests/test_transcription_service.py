import sys
import unittest
from types import SimpleNamespace
from unittest.mock import patch

import numpy as np

from backend.services import transcription_service
from backend.services.transcription_service import TranscriptionService


class TranscriptionServiceTests(unittest.TestCase):
    def test_pipeline_uses_asr_task_and_whisper_generation_task(self):
        calls = []

        def fake_pipeline(**kwargs):
            calls.append(kwargs)
            return lambda inputs, generate_kwargs=None: {
                "text": "  I feel calm and ready to work today.  "
            }

        fake_transformers = SimpleNamespace(pipeline=fake_pipeline)
        waveform = np.zeros(16000, dtype=np.float32)

        with patch.dict(sys.modules, {"transformers": fake_transformers}):
            with patch.object(
                transcription_service, "WHISPER_PIPELINE_TASK", "automatic-speech-recognition"
            ), patch.object(
                transcription_service, "WHISPER_TASK", "transcribe"
            ), patch.object(
                transcription_service, "WHISPER_LANGUAGE", "en"
            ), patch.object(
                transcription_service, "WHISPER_MODEL_NAME", "openai/whisper-tiny.en"
            ):
                transcript = TranscriptionService().transcribe(waveform)

        self.assertEqual(transcript, "I feel calm and ready to work today.")
        self.assertEqual(calls[0]["task"], "automatic-speech-recognition")
        self.assertEqual(calls[0]["model"], "openai/whisper-tiny.en")

    def test_transcript_concatenates_chunked_pipeline_results(self):
        chunks = [
            {"text": "I feel calm "},
            {"text": "and ready to work today."},
        ]

        def fake_pipeline(**kwargs):
            return lambda inputs, generate_kwargs=None: chunks

        fake_transformers = SimpleNamespace(pipeline=fake_pipeline)

        with patch.dict(sys.modules, {"transformers": fake_transformers}):
            transcript = TranscriptionService().transcribe(np.zeros(16000))

        self.assertEqual(transcript, "I feel calm and ready to work today.")

    def test_generation_retry_without_kwargs_returns_transcript(self):
        attempts = []

        def fake_transcriber(inputs, generate_kwargs=None):
            attempts.append(generate_kwargs)
            if generate_kwargs is not None:
                raise ValueError("unexpected generation option")
            return {"text": "I am worried about my exam."}

        fake_transformers = SimpleNamespace(pipeline=lambda **kwargs: fake_transcriber)

        with patch.dict(sys.modules, {"transformers": fake_transformers}):
            transcript = TranscriptionService().transcribe(np.zeros(16000))

        self.assertEqual(transcript, "I am worried about my exam.")
        self.assertEqual(len(attempts), 2)
        self.assertIsNotNone(attempts[0])
        self.assertIsNone(attempts[1])


if __name__ == "__main__":
    unittest.main()

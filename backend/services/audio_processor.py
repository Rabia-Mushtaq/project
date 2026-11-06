import io
import numpy as np
import soundfile as sf
from scipy import signal
from fastapi import HTTPException

TARGET_SAMPLE_RATE = 16000
MIN_AUDIO_DURATION_SECONDS = 0.5
MAX_AUDIO_BYTES = 25 * 1024 * 1024  # 25 MB max

def process_audio_bytes(audio_bytes: bytes, filename: str = "audio.wav") -> np.ndarray:
    """
    Validates and preprocesses incoming audio bytes into a 16 kHz mono float32 array.
    """
    if not audio_bytes or len(audio_bytes) == 0:
        raise HTTPException(status_code=400, detail="Uploaded audio file is empty.")

    if len(audio_bytes) > MAX_AUDIO_BYTES:
        raise HTTPException(
            status_code=400,
            detail=f"Audio file size exceeds limit of {MAX_AUDIO_BYTES // (1024 * 1024)} MB."
        )

    # Attempt decoding with soundfile (supports WAV, FLAC, OGG, etc.)
    try:
        buffer = io.BytesIO(audio_bytes)
        data, sample_rate = sf.read(buffer, dtype="float32")
    except Exception as e:
        # Fallback to scipy wavfile if soundfile fails
        try:
            from scipy.io import wavfile
            buffer.seek(0)
            sample_rate, data = wavfile.read(buffer)
            if data.dtype == np.int16:
                data = data.astype(np.float32) / 32768.0
            elif data.dtype == np.int32:
                data = data.astype(np.float32) / 2147483648.0
            elif data.dtype == np.uint8:
                data = (data.astype(np.float32) - 128.0) / 128.0
        except Exception as fallback_err:
            raise HTTPException(
                status_code=400,
                detail=f"Failed to decode audio file '{filename}'. Supported formats: WAV, FLAC, OGG. Error: {str(e)}"
            )

    # Convert multi-channel / stereo to mono
    if data.ndim > 1:
        data = np.mean(data, axis=-1)

    # Resample to 16,000 Hz if needed
    if sample_rate != TARGET_SAMPLE_RATE and len(data) > 0:
        target_num_samples = int(len(data) * TARGET_SAMPLE_RATE / sample_rate)
        if target_num_samples > 0:
            data = signal.resample(data, target_num_samples).astype(np.float32)
            sample_rate = TARGET_SAMPLE_RATE

    duration = len(data) / float(TARGET_SAMPLE_RATE)
    if duration < MIN_AUDIO_DURATION_SECONDS:
        raise HTTPException(
            status_code=400,
            detail=f"Audio duration ({duration:.2f}s) is too short. Minimum duration is {MIN_AUDIO_DURATION_SECONDS}s."
        )

    # Normalize audio signal
    max_val = np.max(np.abs(data))
    if max_val > 1.0:
        data = data / max_val

    return data


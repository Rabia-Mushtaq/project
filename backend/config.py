import os
from pathlib import Path

# Base directories
BASE_DIR = Path(__file__).resolve().parent
PROJECT_ROOT = BASE_DIR.parent

# Database configuration
DB_PATH = os.getenv("COGNIVOICE_DB_PATH", str(BASE_DIR / "cognivoice.db"))

# Model configuration
# Checks hubert_base/best_head.pt first, with an environment override.
CANDIDATE_MODEL_PATHS = [
    PROJECT_ROOT / "hubert_base" / "best_head.pt",
    PROJECT_ROOT / "hubert_base" / "best_head.pk",
]

DEFAULT_MODEL_PATH = None
for p in CANDIDATE_MODEL_PATHS:
    if p.exists():
        DEFAULT_MODEL_PATH = str(p)
        break

if not DEFAULT_MODEL_PATH:
    DEFAULT_MODEL_PATH = str(PROJECT_ROOT / "hubert_base" / "best_head.pt")

MODEL_PATH = os.getenv("COGNIVOICE_MODEL_PATH", DEFAULT_MODEL_PATH)
MODEL_NAME = os.getenv("COGNIVOICE_MODEL_NAME", "hubert_base")
HUBERT_BACKBONE_NAME = os.getenv("HUBERT_BACKBONE_NAME", "facebook/hubert-base-ls960")

WHISPER_MODEL_NAME = os.getenv("COGNIVOICE_WHISPER_MODEL_NAME", "openai/whisper-tiny.en")
WHISPER_PIPELINE_TASK = os.getenv(
    "COGNIVOICE_WHISPER_PIPELINE_TASK",
    "automatic-speech-recognition",
)
WHISPER_LANGUAGE = os.getenv("COGNIVOICE_WHISPER_LANGUAGE", "en")
WHISPER_TASK = os.getenv("COGNIVOICE_WHISPER_TASK", "transcribe")
WHISPER_DEVICE = os.getenv("COGNIVOICE_WHISPER_DEVICE", "cpu")

TEXT_STRESS_DATASET_PATH = os.getenv(
    "COGNIVOICE_TEXT_STRESS_DATASET_PATH",
    str(BASE_DIR / "data" / "text_stress_dataset.csv"),
)
TEXT_STRESS_ARTIFACT_PATH = os.getenv("COGNIVOICE_TEXT_STRESS_ARTIFACT_PATH", "")
TEXT_STRESS_LABELS = {0: "Low Stress", 1: "Medium Stress", 2: "High Stress"}
TEXT_STRESS_MODEL_NAME = "tfidf_logistic_regression"
TEXT_STRESS_FALLBACK_MODEL_NAME = "keyword_fallback"

# Server configuration
HOST = os.getenv("HOST", "0.0.0.0")
PORT = int(os.getenv("PORT", 8000))
CORS_ORIGINS = os.getenv(
    "COGNIVOICE_CORS_ORIGINS",
    "http://localhost:3000,http://localhost:8000,http://10.0.2.2:8000",
).split(",")

# Auth configuration
SECRET_KEY = os.getenv("COGNIVOICE_SECRET_KEY", "change-this-in-production-cognivoice-fyp-secret")
JWT_ALGORITHM = "HS256"
ACCESS_TOKEN_EXPIRE_MINUTES = int(os.getenv("COGNIVOICE_ACCESS_TOKEN_MINUTES", "30"))
REFRESH_TOKEN_EXPIRE_DAYS = int(os.getenv("COGNIVOICE_REFRESH_TOKEN_DAYS", "7"))


import os
from pathlib import Path

# Base directories
BASE_DIR = Path(__file__).resolve().parent
PROJECT_ROOT = BASE_DIR.parent

# Database configuration
DB_PATH = os.getenv("COGNIVOICE_DB_PATH", str(BASE_DIR / "cognivoice.db"))

# Model configuration
# Checks wavlm_base/best_head.pt, wavlm-base/best_head.pk, or environment override
CANDIDATE_MODEL_PATHS = [
    PROJECT_ROOT / "wavlm_base" / "best_head.pt",
    PROJECT_ROOT / "wavlm_base" / "best_head.pk",
    PROJECT_ROOT / "wavlm-base" / "best_head.pt",
    PROJECT_ROOT / "wavlm-base" / "best_head.pk",
]

DEFAULT_MODEL_PATH = None
for p in CANDIDATE_MODEL_PATHS:
    if p.exists():
        DEFAULT_MODEL_PATH = str(p)
        break

if not DEFAULT_MODEL_PATH:
    DEFAULT_MODEL_PATH = str(PROJECT_ROOT / "wavlm_base" / "best_head.pt")

MODEL_PATH = os.getenv("COGNIVOICE_MODEL_PATH", DEFAULT_MODEL_PATH)
WAVLM_BACKBONE_NAME = os.getenv("WAVLM_BACKBONE_NAME", "microsoft/wavlm-base")

# Server configuration
HOST = os.getenv("HOST", "0.0.0.0")
PORT = int(os.getenv("PORT", 8000))
CORS_ORIGINS = ["*"]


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

# Server configuration
HOST = os.getenv("HOST", "0.0.0.0")
PORT = int(os.getenv("PORT", 8000))
CORS_ORIGINS = ["*"]


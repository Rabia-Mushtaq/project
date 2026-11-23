import logging
from contextlib import asynccontextmanager
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from backend.config import CORS_ORIGINS
from backend.database import init_db
from backend.services.stress_model import get_classifier
from backend.routers import auth, daily_entries, daily_plans, dashboard, feedback, stress, stress_logs, tasks

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s"
)
logger = logging.getLogger("cognivoice.backend")

@asynccontextmanager
async def lifespan(app: FastAPI):
    # Startup sequence
    logger.info("Initializing CogniVoice SQLite database...")
    init_db()
    
    logger.info("Loading HuBERT AI stress prediction model (best_head)...")
    try:
        classifier = get_classifier()
        logger.info(
            "HuBERT AI model loaded successfully. Checkpoint: %s, Labels: %s",
            classifier.model_path, classifier.id_to_label
        )
    except Exception as e:
        logger.error("Failed to preload AI model on startup: %s", e)

    yield
    # Shutdown sequence
    logger.info("Shutting down CogniVoice backend.")

app = FastAPI(
    title="CogniVoice AI & Productivity Backend",
    description="FastAPI backend for CogniVoice: HuBERT AI stress prediction and SQLite task management.",
    version="1.0.0",
    lifespan=lifespan
)

# CORS configuration for Flutter (web, mobile emulator, physical device)
app.add_middleware(
    CORSMiddleware,
    allow_origins=CORS_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Register routers
app.include_router(auth.router)
app.include_router(tasks.router)
app.include_router(stress.router)
app.include_router(stress_logs.router)
app.include_router(feedback.router)
app.include_router(dashboard.router)
app.include_router(daily_entries.router)
app.include_router(daily_plans.router)

@app.get("/", tags=["Health"])
def health_check():
    """Health check endpoint to verify the status of the backend."""
    classifier = get_classifier()
    return {
        "status": "healthy",
        "service": "CogniVoice Backend API",
        "model_loaded": classifier.loaded if classifier else False,
        "model_name": classifier.model_name if classifier else None,
        "model_path": classifier.model_path if classifier else None,
        "label_mapping": classifier.id_to_label if classifier else None,
        "database": "SQLite",
    }

if __name__ == "__main__":
    import uvicorn
    from backend.config import HOST, PORT
    uvicorn.run("backend.main:app", host=HOST, port=PORT, reload=True)


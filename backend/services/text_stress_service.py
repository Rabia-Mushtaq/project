import csv
import logging
import re
from pathlib import Path
from typing import Any, Optional

from backend import config

logger = logging.getLogger("cognivoice.text_stress")

ID_TO_LABEL = {int(k): str(v) for k, v in config.TEXT_STRESS_LABELS.items()}
ID_TO_LEVEL = {0: "Low", 1: "Medium", 2: "High"}

ENJOYMENT_KEYWORDS = {
    "happy", "enjoy", "enjoying", "enjoyed", "cheerful", "joyful", "glad",
    "grateful", "pleased", "excited", "wonderful", "great", "fun", "love",
    "proud", "smiling", "beautiful",
}

HIGH_KEYWORDS = {
    "panic", "panicking", "overwhelmed", "cannot sleep", "cannot breathe",
    "shaking", "crying", "helpless", "hopeless", "exhausted", "terrified",
    "scared", "extremely", "burned out", "giving up", "chest feels tight",
    "heart is beating very fast", "very worried", "very anxious", "trapped",
}

MEDIUM_KEYWORDS = {
    "worried", "nervous", "tired", "tense", "restless", "pressure", "stressed",
    "anxious", "uneasy", "distracted", "confused", "a little", "a bit",
    "somewhat", "slightly", "heavy", "dull", "uncomfortable",
}

LOW_KEYWORDS = {
    "calm", "relaxed", "peaceful", "fresh", "fine", "good", "happy",
    "enjoying", "grateful", "cheerful", "comfortable", "clear", "steady",
}


def split_sentences(text: str) -> list:
    parts = re.findall(r"[^.!?]+[.!?]?", text or "")
    return [part.strip() for part in parts if part and part.strip()]


def normalize_label(value: Any) -> int:
    if isinstance(value, bool):
        return 1
    if isinstance(value, int):
        return value if value in ID_TO_LABEL else 1
    text = str(value).strip().lower()
    if text in ("0", "low", "low stress"):
        return 0
    if text in ("1", "medium", "medium stress"):
        return 1
    if text in ("2", "high", "high stress"):
        return 2
    try:
        number = int(text)
        return number if number in ID_TO_LABEL else 1
    except (TypeError, ValueError):
        return 1


def sentence_type_for(text: str, label: int) -> str:
    if label in (1, 2):
        return "Stressful"
    low = text.lower()
    if any(word in low for word in ENJOYMENT_KEYWORDS):
        return "Enjoyment"
    return "Normal"


class TextStressService:
    def __init__(self):
        self._model = None
        self._load_failed = False

    def _load_artifact(self):
        artifact_path = str(getattr(config, "TEXT_STRESS_ARTIFACT_PATH", "") or "").strip()
        if not artifact_path:
            return None
        path = Path(artifact_path)
        if not path.exists():
            return None
        import joblib

        candidate = joblib.load(path)
        if isinstance(candidate, dict):
            candidate = (
                candidate.get("model")
                or candidate.get("pipeline")
                or candidate.get("classifier")
            )
        if isinstance(candidate, (tuple, list)) and len(candidate) == 2:
            from sklearn.pipeline import Pipeline

            candidate = Pipeline([("tfidf", candidate[0]), ("clf", candidate[1])])
        if candidate is None or not hasattr(candidate, "predict_proba") or not hasattr(candidate, "classes_"):
            return None
        return candidate

    def _train_from_dataset(self):
        dataset_path = str(getattr(config, "TEXT_STRESS_DATASET_PATH", "") or "").strip()
        if not dataset_path:
            return None
        path = Path(dataset_path)
        if not path.exists():
            return None

        from sklearn.feature_extraction.text import TfidfVectorizer
        from sklearn.linear_model import LogisticRegression
        from sklearn.pipeline import Pipeline

        texts = []
        labels = []
        with path.open(newline="", encoding="utf-8") as f:
            for row in csv.DictReader(f):
                text = str(row.get("text") or "").strip()
                raw_label = row.get("label")
                if not text or raw_label is None:
                    continue
                texts.append(text)
                labels.append(normalize_label(raw_label))
        if not texts or len(set(labels)) < 2:
            return None

        model = Pipeline(
            [
                ("tfidf", TfidfVectorizer(lowercase=True, ngram_range=(1, 2))),
                ("clf", LogisticRegression(max_iter=1000, class_weight="balanced")),
            ]
        )
        model.fit(texts, labels)
        return model

    def _load_model(self):
        if self._model is not None:
            return self._model
        if self._load_failed:
            return None
        try:
            model = self._load_artifact()
            if model is None:
                model = self._train_from_dataset()
            if model is None:
                self._load_failed = True
                return None
            self._model = model
            logger.info("Text stress model ready with %s.", self.model_name)
        except Exception as e:
            self._load_failed = True
            logger.warning("Text stress model unavailable, keyword fallback will be used: %s", e)
            return None
        return self._model

    @property
    def model_name(self) -> str:
        if self._model is not None:
            return config.TEXT_STRESS_MODEL_NAME
        return config.TEXT_STRESS_FALLBACK_MODEL_NAME

    def _fallback_probabilities(self, text: str) -> dict:
        low = text.lower()
        scores = {0: 1.0, 1: 1.0, 2: 1.0}
        for word in LOW_KEYWORDS:
            if word in low:
                scores[0] += 2.0
        for word in MEDIUM_KEYWORDS:
            if word in low:
                scores[1] += 2.0
        for word in HIGH_KEYWORDS:
            if word in low:
                scores[2] += 3.0
        total = sum(scores.values())
        return {label: scores[label] / total for label in scores}

    def _probabilities_from_model(self, model, text: str) -> dict:
        probabilities = {0: 0.0, 1: 0.0, 2: 0.0}
        values = model.predict_proba([text])[0]
        for cls, value in zip(model.classes_, values):
            probabilities[normalize_label(cls)] = float(value)
        total = sum(probabilities.values())
        if total <= 0:
            return {0: 1.0 / 3.0, 1: 1.0 / 3.0, 2: 1.0 / 3.0}
        return {label: probabilities[label] / total for label in probabilities}

    def _predict_sentence(self, text: str) -> dict:
        model = self._load_model()
        if model is not None:
            probabilities = self._probabilities_from_model(model, text)
        else:
            probabilities = self._fallback_probabilities(text)

        label = max(probabilities, key=probabilities.get)
        confidence = round(probabilities[label] * 100.0, 1)
        return {
            "text": text,
            "label": int(label),
            "stress_label": ID_TO_LABEL[int(label)],
            "stress_level": ID_TO_LEVEL[int(label)],
            "sentence_type": sentence_type_for(text, int(label)),
            "confidence_score": confidence,
            "probabilities": {
                ID_TO_LEVEL[int(k)]: round(float(v) * 100.0, 1)
                for k, v in sorted(probabilities.items())
            },
        }

    def predict_text(self, text: Optional[str]) -> Optional[dict]:
        if not text or not text.strip():
            return None

        sentences = split_sentences(text)
        if not sentences:
            return None

        sentence_results = [self._predict_sentence(sentence) for sentence in sentences]

        average_probabilities = {0: 0.0, 1: 0.0, 2: 0.0}
        for result in sentence_results:
            for level, label in (("Low", 0), ("Medium", 1), ("High", 2)):
                average_probabilities[label] += result["probabilities"][level]
        for label in average_probabilities:
            average_probabilities[label] /= len(sentence_results)

        overall_label = max(average_probabilities, key=average_probabilities.get)
        if overall_label in (1, 2):
            overall_type = "Stressful"
        else:
            enjoyment_count = sum(
                1 for result in sentence_results if result["sentence_type"] == "Enjoyment"
            )
            overall_type = "Enjoyment" if enjoyment_count * 2 >= len(sentence_results) else "Normal"

        confidence = max(0.0, min(100.0, average_probabilities[overall_label]))
        return {
            "overall_label": int(overall_label),
            "overall_stress_label": ID_TO_LABEL[int(overall_label)],
            "overall_stress_level": ID_TO_LEVEL[int(overall_label)],
            "overall_sentence_type": overall_type,
            "confidence_score": round(confidence, 1),
            "model_name": self.model_name,
            "sentences": sentence_results,
        }


_analyzer: Optional[TextStressService] = None


def get_text_stress_analyzer() -> TextStressService:
    global _analyzer
    if _analyzer is None:
        _analyzer = TextStressService()
    return _analyzer

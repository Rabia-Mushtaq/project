import csv
import logging
import re
from pathlib import Path
from typing import Optional

logger = logging.getLogger("cognivoice.text_stress")

# Text stress service.
# It reads the Whisper transcript and predicts stress from the words.
# Model: TF-IDF plus Logistic Regression, trained from the English CSV dataset.
# The model is trained lazily on first use. If scikit-learn is not installed,
# a small keyword fallback is used so the app still shows a text result.
# Voice tone stress from WavLM is separate and is not changed by this service.

DATASET_PATH = Path(__file__).resolve().parents[1] / "data" / "text_stress_dataset.csv"
ID_TO_LABEL = {0: "Low Stress", 1: "Medium Stress", 2: "High Stress"}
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

    def _load_model(self):
        if self._model is not None:
            return self._model
        if self._load_failed:
            return None
        try:
            from sklearn.feature_extraction.text import TfidfVectorizer
            from sklearn.linear_model import LogisticRegression
            from sklearn.pipeline import Pipeline

            texts = []
            labels = []
            with DATASET_PATH.open(newline="", encoding="utf-8") as f:
                for row in csv.DictReader(f):
                    texts.append(row["text"])
                    labels.append(int(row["label"]))

            model = Pipeline(
                [
                    ("tfidf", TfidfVectorizer(lowercase=True, ngram_range=(1, 2))),
                    ("clf", LogisticRegression(max_iter=1000, class_weight="balanced")),
                ]
            )
            model.fit(texts, labels)
            self._model = model
            logger.info("Text stress model trained from %s rows.", len(texts))
        except Exception as e:
            self._load_failed = True
            logger.warning("Text stress model unavailable, keyword fallback will be used: %s", e)
            return None
        return self._model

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

    def _predict_sentence(self, text: str) -> dict:
        model = self._load_model()
        if model is not None:
            probs = model.predict_proba([text])[0]
            probabilities = {
                int(cls): float(prob) for cls, prob in zip(model.classes_, probs)
            }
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

        return {
            "overall_label": int(overall_label),
            "overall_stress_label": ID_TO_LABEL[int(overall_label)],
            "overall_stress_level": ID_TO_LEVEL[int(overall_label)],
            "overall_sentence_type": overall_type,
            "confidence_score": round(float(average_probabilities[overall_label]), 1),
            "model_name": "tfidf_logistic_regression",
            "sentences": sentence_results,
        }


_analyzer: Optional[TextStressService] = None


def get_text_stress_analyzer() -> TextStressService:
    global _analyzer
    if _analyzer is None:
        _analyzer = TextStressService()
    return _analyzer

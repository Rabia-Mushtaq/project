import importlib.util
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from backend import config
from backend.services.text_stress_service import TextStressService, split_sentences


class TextStressServiceTests(unittest.TestCase):
    def test_split_sentences(self):
        self.assertEqual(
            split_sentences("I am calm. I am worried! Are you ready?"),
            ["I am calm.", "I am worried!", "Are you ready?"],
        )

    def test_keyword_fallback_normalizes_labels_and_confidence(self):
        with tempfile.TemporaryDirectory() as temp_dir:
            missing_dataset = Path(temp_dir) / "missing.csv"
            with patch.object(config, "TEXT_STRESS_DATASET_PATH", str(missing_dataset)), patch.object(
                config, "TEXT_STRESS_ARTIFACT_PATH", ""
            ):
                result = TextStressService().predict_text("I am extremely worried and cannot sleep.")

        self.assertIsNotNone(result)
        self.assertEqual(result["overall_stress_label"], "High Stress")
        self.assertEqual(result["model_name"], "keyword_fallback")
        self.assertGreater(result["confidence_score"], 0.0)
        self.assertLessEqual(result["confidence_score"], 100.0)
        self.assertEqual(result["sentences"][0]["stress_label"], "High Stress")
        probability_sum = sum(result["sentences"][0]["probabilities"].values())
        self.assertAlmostEqual(probability_sum, 100.0, delta=0.2)

    def test_missing_dataset_uses_keyword_fallback(self):
        with tempfile.TemporaryDirectory() as temp_dir:
            missing_dataset = Path(temp_dir) / "missing.csv"
            with patch.object(config, "TEXT_STRESS_DATASET_PATH", str(missing_dataset)), patch.object(
                config, "TEXT_STRESS_ARTIFACT_PATH", ""
            ):
                result = TextStressService().predict_text("I feel calm and ready to work today.")

        self.assertIsNotNone(result)
        self.assertEqual(result["overall_stress_label"], "Low Stress")
        self.assertEqual(result["model_name"], "keyword_fallback")
        self.assertEqual(result["confidence_score"], 60.0)

    @unittest.skipUnless(importlib.util.find_spec("sklearn") is not None, "sklearn is not installed")
    def test_dataset_training_path_uses_tfidf_logistic_regression(self):
        rows = [
            "text,label",
            "I feel calm and relaxed,0",
            "I am happy and grateful,0",
            "I am worried and nervous,1",
            "I feel tired and tense,1",
            "I am in a panic and cannot sleep,2",
            "I feel overwhelmed and helpless,2",
        ]
        with tempfile.TemporaryDirectory() as temp_dir:
            dataset_path = Path(temp_dir) / "dataset.csv"
            dataset_path.write_text("\n".join(rows), encoding="utf-8")
            with patch.object(config, "TEXT_STRESS_DATASET_PATH", str(dataset_path)), patch.object(
                config, "TEXT_STRESS_ARTIFACT_PATH", ""
            ):
                result = TextStressService().predict_text("I feel calm and relaxed.")

        self.assertIsNotNone(result)
        self.assertEqual(result["model_name"], "tfidf_logistic_regression")
        self.assertEqual(result["overall_stress_label"], "Low Stress")
        self.assertGreaterEqual(result["confidence_score"], 0.0)
        self.assertLessEqual(result["confidence_score"], 100.0)

    @unittest.skipUnless(
        importlib.util.find_spec("sklearn") is not None
        and importlib.util.find_spec("joblib") is not None,
        "sklearn or joblib is not installed",
    )
    def test_artifact_path_is_preferred_over_dataset(self):
        import joblib
        from sklearn.feature_extraction.text import TfidfVectorizer
        from sklearn.linear_model import LogisticRegression
        from sklearn.pipeline import Pipeline

        texts = [
            "I feel calm and relaxed",
            "I am happy and grateful",
            "I am worried and nervous",
            "I feel tired and tense",
            "I am in a panic and cannot sleep",
            "I feel overwhelmed and helpless",
        ]
        labels = [0, 0, 1, 1, 2, 2]
        model = Pipeline(
            [
                ("tfidf", TfidfVectorizer(lowercase=True, ngram_range=(1, 2))),
                ("clf", LogisticRegression(max_iter=1000, class_weight="balanced")),
            ]
        )
        model.fit(texts, labels)

        with tempfile.TemporaryDirectory() as temp_dir:
            artifact_path = Path(temp_dir) / "text_stress.joblib"
            missing_dataset = Path(temp_dir) / "missing.csv"
            joblib.dump({"model": model}, artifact_path)
            with patch.object(config, "TEXT_STRESS_DATASET_PATH", str(missing_dataset)), patch.object(
                config, "TEXT_STRESS_ARTIFACT_PATH", str(artifact_path)
            ):
                result = TextStressService().predict_text("I am in a panic and cannot sleep.")

        self.assertIsNotNone(result)
        self.assertEqual(result["model_name"], "tfidf_logistic_regression")
        self.assertEqual(result["overall_stress_label"], "High Stress")


if __name__ == "__main__":
    unittest.main()

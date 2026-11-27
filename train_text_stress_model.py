import json
from pathlib import Path

import pandas as pd
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import accuracy_score, classification_report, confusion_matrix, f1_score
from sklearn.model_selection import StratifiedKFold, cross_val_predict, train_test_split
from sklearn.pipeline import Pipeline

BASE_DIR = Path(__file__).resolve().parents[1]
DATASET_PATH = BASE_DIR / "data" / "text_stress_dataset.csv"
RESULTS_JSON = Path(__file__).resolve().parent / "text_stress_metrics.json"
RESULTS_MD = Path(__file__).resolve().parent / "text_stress_metrics.md"
LABELS = {0: "Low", 1: "Medium", 2: "High"}


def make_model():
    return Pipeline(
        [
            ("tfidf", TfidfVectorizer(lowercase=True, ngram_range=(1, 2))),
            ("clf", LogisticRegression(max_iter=1000, class_weight="balanced")),
        ]
    )


def main():
    df = pd.read_csv(DATASET_PATH)
    X = df["text"].astype(str)
    y = df["label"].astype(int)

    cv = StratifiedKFold(n_splits=5, shuffle=True, random_state=42)
    cv_pred = cross_val_predict(make_model(), X, y, cv=cv)
    cv_accuracy = float(accuracy_score(y, cv_pred))
    cv_macro_f1 = float(f1_score(y, cv_pred, average="macro"))
    cv_confusion = confusion_matrix(y, cv_pred, labels=[0, 1, 2]).tolist()
    cv_report = classification_report(
        y, cv_pred, labels=[0, 1, 2], target_names=["Low", "Medium", "High"], digits=3
    )

    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.2, random_state=42, stratify=y
    )
    holdout_model = make_model()
    holdout_model.fit(X_train, y_train)
    holdout_pred = holdout_model.predict(X_test)
    holdout_accuracy = float(accuracy_score(y_test, holdout_pred))
    holdout_macro_f1 = float(f1_score(y_test, holdout_pred, average="macro"))

    full_model = make_model()
    full_model.fit(X, y)
    examples = [
        "I am very worried and I cannot sleep.",
        "I am happy and enjoying my day.",
        "I am going to university tomorrow.",
        "I feel a little tired and nervous about my exam.",
        "I feel calm and ready to work today.",
        "I am in a panic and my heart is beating very fast.",
    ]
    example_results = []
    for text in examples:
        pred = int(full_model.predict([text])[0])
        probs = full_model.predict_proba([text])[0]
        example_results.append(
            {
                "text": text,
                "predicted_label": pred,
                "predicted_stress": LABELS[pred],
                "probabilities": {
                    LABELS[int(cls)]: round(float(p), 3)
                    for cls, p in zip(full_model.classes_, probs)
                },
            }
        )

    label_counts = {str(k): int(v) for k, v in df["label"].value_counts().sort_index().items()}
    type_counts = {str(k): int(v) for k, v in df["sentence_type"].value_counts().items()}
    results = {
        "dataset": "backend/data/text_stress_dataset.csv",
        "dataset_note": "Custom English short sentence dataset for app like speech. Starter rows plus expanded rows. Dreaddit is not included in this app model dataset because Dreaddit posts are long Reddit texts, not short spoken sentences.",
        "rows": int(len(df)),
        "label_counts": label_counts,
        "sentence_type_counts": type_counts,
        "model": "TF-IDF (1-2 grams) + Logistic Regression",
        "cross_validation_5fold": {
            "accuracy": round(cv_accuracy, 3),
            "macro_f1": round(cv_macro_f1, 3),
            "confusion_matrix_labels_0_1_2": cv_confusion,
        },
        "holdout_80_20": {
            "train_rows": int(len(X_train)),
            "test_rows": int(len(X_test)),
            "accuracy": round(holdout_accuracy, 3),
            "macro_f1": round(holdout_macro_f1, 3),
        },
        "examples": example_results,
    }
    RESULTS_JSON.write_text(json.dumps(results, indent=2), encoding="utf-8")

    md = f"""# Text Stress Model Metrics

Dataset: backend/data/text_stress_dataset.csv
Rows: {len(df)}
Label counts: {label_counts}
Sentence type counts: {type_counts}
Model: TF-IDF (1-2 grams) + Logistic Regression

Dataset note: Custom English short sentence dataset for app like speech. Starter rows plus expanded rows. Dreaddit is not included in this app model dataset because Dreaddit posts are long Reddit texts, not short spoken sentences.

## 5 fold cross validation
- Accuracy: {cv_accuracy:.3f}
- Macro F1: {cv_macro_f1:.3f}
- Confusion matrix, rows true Low Medium High and columns predicted Low Medium High: {cv_confusion}

```text
{cv_report}
```

## Holdout 80/20 split
- Train rows: {len(X_train)}
- Test rows: {len(X_test)}
- Accuracy: {holdout_accuracy:.3f}
- Macro F1: {holdout_macro_f1:.3f}

## Example predictions
"""
    for item in example_results:
        md += f"- \"{item['text']}\" -> {item['predicted_stress']} {item['probabilities']}\n"
    RESULTS_MD.write_text(md, encoding="utf-8")
    print(json.dumps(results, indent=2))


if __name__ == "__main__":
    main()

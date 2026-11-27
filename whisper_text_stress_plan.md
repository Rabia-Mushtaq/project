# Whisper Transcript and Text Stress Result Implementation Plan

## Objective

The voice recording screen sends the recorded audio to the backend for voice-based stress analysis. This change uses that same uploaded audio to generate a Whisper transcript, displays the transcript on the voice recording screen, and also runs TF-IDF plus logistic regression on the transcript to show a separate text stress result.

This document was updated after a project audit. No application code was changed.

## Confirmed Decisions

- Use Whisper `tiny.en` on the backend with the same uploaded audio bytes already used for HuBERT stress prediction.
- Display the transcript on `VoiceRecordingView`.
- Also run TF-IDF plus logistic regression on the transcript and display a separate text stress result.
- If Whisper fails or detects no speech, keep the voice stress result and show a fallback message.
- Persist text result fields on the same `stress_logs` row.
- Daily dashboard stress remains driven only by the voice result.
- Use local installs only and do not change global settings.
- Do not store raw audio.

## Current Project Audit

### TF-IDF and logistic regression already present as standalone prototype files

| Path | Evidence |
|---|---|
| `train_text_stress_model.py:4-9` | Imports `pandas`, `TfidfVectorizer`, `LogisticRegression`, sklearn metrics, model selection, and `Pipeline`. |
| `train_text_stress_model.py:18-24` | Defines `Pipeline([('tfidf', TfidfVectorizer(...)), ('clf', LogisticRegression(...))])`. |
| `train_text_stress_model.py:32-51` | Runs 5-fold cross validation, an 80/20 holdout, and a full model fit. |
| `train_text_stress_model.py:98,129` | Writes metrics only. It does not save a trained vectorizer or classifier artifact. |
| `text_stress_service.py:9-14` | Describes a text stress service that reads a Whisper transcript and uses TF-IDF plus logistic regression with a keyword fallback. |
| `text_stress_service.py:16-18` | Defines dataset path and label mapping `0: Low Stress`, `1: Medium Stress`, `2: High Stress`. |
| `text_stress_service.py:70-87` | Lazily imports sklearn and trains the TF-IDF plus logistic regression pipeline from CSV rows. |
| `text_stress_service.py:96-109` | Provides keyword fallback probabilities when sklearn or the dataset is unavailable. |
| `text_stress_service.py:111-170` | Provides sentence-level and overall text stress prediction. |
| `text_stress_metrics.md:3-7` | Reports dataset of 360 rows and model `TF-IDF (1-2 grams) + Logistic Regression`. |
| `text_stress_metrics.md:11-33` | Reports 5-fold accuracy `0.886`, macro F1 `0.887`, holdout accuracy `0.889`, and holdout macro F1 `0.891`. |

These files are standalone prototype files at project root. They are not part of the active application.

### Active backend and Flutter do not use the prototype

- `backend/routers/stress.py:10-44` only accepts audio and returns HuBERT voice stress prediction.
- `backend/models/stress_schemas.py:4-8` has no transcript, text label, text confidence, or text model fields.
- `backend/database.py:116-134` has a generic `transcript` column but no text result columns.
- `backend/services/stress_log_service.py` has no text result mapping.
- `lib/data/services/api_service.dart:324-356` only uploads audio to `/predict-stress`.
- `lib/features/stress_assessment/controllers/stress_assessment_controller.dart:185-226` parses only voice label and confidence, then writes a static transcript placeholder.
- `lib/features/stress_assessment/views/voice_recording_view.dart:678-855` shows only the voice result card.
- No backend test or Flutter test covers TF-IDF, logistic regression, or text stress output.

### Dataset and artifacts are missing inside the workspace

- No `text_stress_dataset.csv` exists inside the project.
- Both prototype scripts point outside the project root for the dataset:
  - `train_text_stress_model.py:11-12` resolves `BASE_DIR / "data" / "text_stress_dataset.csv"` from the parent of the project root.
  - `text_stress_service.py:16` resolves `parents[1] / "data" / "text_stress_dataset.csv"`.
- `text_stress_metrics.md` says the intended dataset location is `backend/data/text_stress_dataset.csv`, but that file is absent.
- No saved `.pkl`, `.pickle`, `.joblib`, vectorizer, or classifier artifact exists.
- No model persistence call such as `joblib.dump` or `pickle.dump` exists.

### Whisper is not implemented

- `backend/config.py:27-29` configures HuBERT only.
- `backend/services/stress_model.py` uses HuBERT feature extraction and classification only.
- There is no `backend/services/transcription_service.py`.
- There is no `openai-whisper`, `faster-whisper`, `openai/whisper-*`, or Whisper pipeline reference in active code.
- The only Whisper references are in this plan document and in comments inside `text_stress_service.py`.

### Dependencies are incomplete

`backend/requirements.txt:1-11` declares FastAPI, Uvicorn, multipart, Pydantic, transformers, soundfile, scipy, numpy, JWT, argon2, and email validator.

Missing declarations:

- `scikit-learn`
- `pandas` for the existing training script
- `joblib` if a saved model artifact is used
- explicit `torch`, even though current HuBERT inference imports it at runtime
- no local virtual environment exists inside the project

### Audit conclusion

TF-IDF and logistic regression exist as usable prototype logic, but they are not integrated into the application. Whisper transcription is not present at all. The remaining work is to promote the prototype into the backend, fix dataset or artifact handling, add Whisper, expose the new fields through the API and database, then wire Flutter state, UI, tests, and docs.

## Input Needed Before Implementation

The prototype already defines the model and label mapping. The missing inputs are dataset or artifact placement and dependency decisions.

Provide one of the following:

- a labelled dataset placed at `backend/data/text_stress_dataset.csv`, with `text` and `label` columns, plus `sentence_type` if the training script keeps using it; or
- a trained TF-IDF vectorizer and logistic regression artifact, preferably `joblib`, plus label mapping.

Confirm whether the keyword fallback in `text_stress_service.py:96-109` should remain active when sklearn or the dataset is unavailable. If it remains, the UI should mark the text result as fallback or estimated.

No application code should be changed until the dataset or artifact is available inside the project.

## Backend Changes

### `backend/config.py`

- Add `WHISPER_MODEL_NAME` defaulting to `openai/whisper-tiny.en`.
- Add Whisper language, task, and CPU device settings.
- Add text dataset path, text artifact paths, and text label mapping configuration.
- Keep HuBERT configuration unchanged.

### `backend/requirements.txt`

- Add `scikit-learn` because the prototype imports sklearn.
- Add `pandas` if `train_text_stress_model.py` remains the training path.
- Add `joblib` if a saved vectorizer or classifier artifact is used.
- Add explicit `torch`, since Whisper and current HuBERT inference rely on it.
- Do not add `openai-whisper`, `faster-whisper`, `ffmpeg`, or `torchaudio`.

### New `backend/services/transcription_service.py`

- Lazy-load one `transformers` speech recognition pipeline for Whisper tiny English.
- Accept the already decoded 16 kHz mono waveform.
- Return cleaned transcript text.
- Catch failures and return an empty transcript without breaking stress prediction.

### New `backend/services/text_stress_service.py`

- Move and adapt the existing root `text_stress_service.py` into the backend service folder instead of writing unrelated logic from scratch.
- Fix `DATASET_PATH` to point inside the project, preferably `backend/data/text_stress_dataset.csv`.
- Remove stale WavLM wording and align it with the current HuBERT voice model.
- Prefer loading a saved TF-IDF plus logistic regression artifact. If no artifact exists, keep lazy training only when the dataset is present.
- Keep the keyword fallback only if confirmed as acceptable.
- Return confidence already scaled from `0` to `100`, matching the prototype.
- Normalize labels to `Low Stress`, `Medium Stress`, and `High Stress`.

### Training script and artifact handling

- Keep `train_text_stress_model.py` as the source of the prototype pipeline or move it into a backend scripts folder.
- Fix its dataset path to the project-local dataset location.
- Add model persistence when the artifact approach is selected. Current code writes only `text_stress_metrics.json` and `text_stress_metrics.md`.
- Preserve the existing metrics report and make sure generated metrics match the deployed artifact.

### `backend/models/stress_schemas.py`

Add optional response fields:

- `transcript`
- `transcription_model_name`
- `text_stress_label`
- `text_confidence_score`
- `text_model_name`

### `backend/routers/stress.py`

- Read audio bytes once and decode once with `process_audio_bytes()`.
- Run HuBERT prediction as currently implemented.
- Run Whisper on the same waveform.
- Run text stress analysis only when transcript text is non-empty.
- Map the prototype `overall_stress_label` and `confidence_score` into the new response fields.
- Return all existing and new response fields.

### `backend/database.py`

- Bump `SCHEMA_VERSION` to `2`.
- Add `text_stress_label`, `text_confidence_score`, and `text_model_name` to `stress_logs`.
- Add a guarded `migrate_v1_to_v2` using `PRAGMA table_info` and `ALTER TABLE`, preserving existing rows.

### `backend/models/stress_log_schemas.py`

Add the three new text result fields to create and response schemas.

### `backend/services/stress_log_service.py`

- Insert, select, and map the three new fields.

## Flutter Changes

### `lib/data/models/stress_log_model.dart`

- Add `textStressLabel`, `textConfidenceScore`, and `textModelName`.
- Update `copyWith`, `toJson`, and `fromJson` with camelCase and snake_case keys.
- Store text confidence as `0.0` to `1.0`, matching current voice confidence storage.

### `lib/data/services/local_db_service.dart`

- Bump local DB version from `2` to `3`.
- Add the three columns to `stress_logs` in `_create`.
- Extend `_upgrade` with a guarded `oldVersion < 3` `ALTER TABLE` migration.

### `lib/data/repositories/stress_repository.dart`

- Include new fields in `_toRow`, `_toApi`, and `_fromRow`.
- Multiply text confidence by `100` for backend API payloads.

### `lib/features/stress_assessment/controllers/stress_assessment_controller.dart`

- Add getters for `transcript`, `textStressLabel`, `textConfidenceScore`, and `textModelName`.
- Parse the new `/predict-stress` response fields.
- Replace the placeholder transcript with the real Whisper transcript or fallback text.
- Pass text result fields into `StressLogModel` during `finalizeAssessment()`.
- Clear all new fields in `reset()`.
- Keep `markStressChecked()` using only voice label and voice confidence.

### `lib/features/stress_assessment/views/voice_recording_view.dart`

- Insert a responsive transcript card after the voice result card and before acoustic metrics.
- Show `Transcribed Text` with `SelectableText`.
- Show `No speech detected or transcript unavailable.` when transcript is missing.
- Add a separate `Text Stress Result` card showing text label, confidence, and `---` when unavailable.
- Show a fallback indicator when the backend reports keyword fallback instead of TF-IDF plus logistic regression.
- Use `Expanded`, `Flexible`, and `Wrap` to avoid 320px overflow.

### `lib/features/stress_assessment/views/assessment_result_view.dart`

- Add transcript and text result rows to the saved voice result summary.
- Do not create a new route.

## Tests

### Backend

- Add service tests with a fake Whisper pipeline, avoiding heavy model downloads.
- Adapt the root prototype logic into a testable backend service and test sentence splitting, label normalization, sentence aggregation, and confidence scaling.
- Test dataset missing, artifact missing, sklearn missing, and keyword fallback behavior.
- Test successful transcript, empty transcript, Whisper failure, text prediction, and missing probability.
- Add DB migration test from version `1` to `2` with existing `stress_logs` rows preserved.

### Flutter

- Update fake prediction responses in `test/daily_plan_controller_test.dart` with transcript and text result fields.
- Assert controller state and saved `StressLogModel` contain the new values.
- Add a widget test that verifies transcript and text result cards render after a mocked submission.
- Extend `test/responsive_audit_test.dart` for the new cards at `320x700`.

## Verification Commands

- `python -m compileall -q backend`
- `python -m unittest discover -s backend/tests -v`
- `flutter analyze`
- `flutter test`
- Manual backend smoke test with one WAV file through `POST /predict-stress`.

## Documentation

- Update `README.md` voice analysis section with Whisper transcript, text stress result, new response fields, DB columns, and privacy behavior.
- Document whether the text result uses a trained artifact, lazy training, or keyword fallback.
- Preserve `text_stress_metrics.md` as the model evaluation record and keep it consistent with the deployed model.
- Update `database.md` if present with new backend and Flutter local `stress_logs` columns.
- Add `AGENTS.md` progress entry after implementation and verification.

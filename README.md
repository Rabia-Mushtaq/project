# CogniVoice: AI-Based Cognitive Stress and Productivity Prediction System

Final Year Project (FYP) Mobile Application in Flutter with Python FastAPI Backend & HuBERT AI Model.

## Project Overview

- **Project Title**: CogniVoice: An AI-Based Cognitive Stress and Productivity Prediction System
- **Year**: 2026

CogniVoice is an AI-powered system that measures cognitive stress and tracks productivity by analyzing paralinguistic vocal biomarkers using HuBERT Base and a custom classification head (`best_head.pt`). It integrates validated PSS-4 psychometric surveys, SQLite persistent task management, and Yerkes-Dodson Law productivity curves.

Database tables, schemas, queries, and persistence behavior are documented in [database.md](database.md).

Software process model, system design, entity relationship diagrams, and UML diagrams are documented in [design.md](design.md).

Development strategy, tools, coding structure, user interface, and deployment notes are documented in [devnimplement.md](devnimplement.md).

Proposed system scope, stakeholder understanding, needs, functional requirements, non-functional requirements, baseline, and need to feature mapping are documented in [req_eng.md](req_eng.md).

---

## System Architecture

The project consists of two clean, decoupled components:

1. **Flutter Mobile Frontend (`lib/`)**:
   - Modern Material 3 UI with light as the default theme and optional dark mode.
   - Clean, professional Splash Screen auto-navigating to Onboarding.
   - Step-by-step Onboarding flow with Next, Back, and Skip navigation, introducing voice stress analysis, psychometric questionnaires, and task productivity.
   - Welcome Screen with a single local entry action that opens CogniVoice. Mock login, registration, and OTP flows have been removed; [auth.md](auth.md) now documents future authentication as a design-only reference.
   - Pre-recording Voice Stress Analysis Disclaimer & Protocol Gate ensuring quiet environment, alert state (10+ min post-wake), and non-clinical guidance.
   - Real-time audio recording with microphone permission handling, duration timer, waveform, and action controls.
   - Audio upload to backend for Stress Predictor results with confidence and cognitive feedback, plus a Whisper transcript and a separate text stress result.
   - Full task / to-do management with status tabs (All, Pending, Completed), priority filters (Low, Medium, High), and due dates.
   - Automatic Task Time Allocation based on difficulty (Easy: 30m, Medium: 60m, Hard: 120m) with manual fine-tuning (+/- 15m).
    - PSS-4 psychometric survey with question-specific option scores: questions 1 and 4 use Never 0 to Very Often 4, questions 2 and 3 use Never 4 to Very Often 0. A highlighted percentage updates in real time.
   - Privacy Policy and Terms & Conditions legal placeholder views accessible from settings.
   - Task Focus Timer to start, pause, and stop tracking task duration.
   - Comprehensive Navigation Drawer with 8 core application sections and quick-access hamburger buttons across all primary views.
   - Productivity Dashboard displaying task completion rates plus a daily productivity score and label (Low, Optimal).
   - Daily status card showing Stress Label, AI Confidence, Productivity, and Today Score, with `---` when data is unavailable.
   - Three-step daily setup flow with local daily plan persistence and a horizontally scrollable card row.
   - Stress and productivity trend graphs plus monthly day-by-day graphs on the Analytics tab, backed by a rolling 31-day local metric history. The Yerkes-Dodson graph and cognitive distribution module are not shown on this screen.
   - Longitudinal History shows day-wise stress labels with their record time, plus day-wise productivity score, label, and completed task count.

2. **Python FastAPI Backend (`backend/`)**:
   - Modular architecture (`backend/routers/`, `backend/services/`, `backend/models/`).
   - SQLite persistent database (`backend/cognivoice.db`) storing all task CRUD records with `estimated_minutes` time allocation and timer tracking.
   - Preloaded HuBERT classification head (`hubert_base/best_head.pt`).
   - CPU-compatible PyTorch inference with NumPy high-performance execution.
   - Whisper `tiny.en` transcription of the same uploaded audio used for voice stress prediction.
   - TF-IDF plus logistic regression text stress analysis, with dataset or artifact loading and a keyword fallback when the trained model is unavailable.
   - Audio preprocessing pipeline converting uploads to 16 kHz mono float32.
   - Daily productivity formula combining difficulty-adjusted completion and time efficiency.
   - Daily task entries with explicit or task-derived expected time, actual time, completion, and difficulty.

---

## AI Model Integration (`hubert_base/best_head.pt`)

The trained classification head checkpoint is located at `hubert_base/best_head.pt`:

- **Backbone**: HuBERT-Base (`facebook/hubert-base-ls960`, hidden dimension = 768)
- **Head Architecture**:
  - `LayerNorm(768)`
  - `Linear(768, 128)`
  - `ReLU()`
  - `Dropout(p=0.1)` (evaluated as identity)
  - `Linear(128, 3)`
- **Label Mapping**:
  - `0`: Low Stress
  - `1`: Medium Stress
  - `2`: High Stress
- **Best Validation Macro F1**: 0.7747 (Epoch 20)
- **HuBERT-Base model accuracy**: (0.8542)

## Whisper and Text Stress Integration

`POST /predict-stress` reuses the same decoded 16 kHz mono waveform for three steps:

1. HuBERT voice stress prediction returns `stress_label`, `confidence_score`, and per-class `class_probabilities` percentages for Low, Medium, and High stress.
2. Whisper `tiny.en` transcribes the waveform and returns `transcript` plus `transcription_model_name`.
3. The transcript is analyzed for text stress and returns `text_stress_label`, `text_confidence_score`, and `text_model_name`.

The voice recording screen shows the Low, Medium, and High class probabilities as percentage bars instead of raw acoustic biomarkers.

The Whisper model is loaded lazily on first transcription through Transformers. The first successful transcription requires access to `openai/whisper-tiny.en` unless that model is already cached. If Whisper cannot load or produces no text, voice prediction still works and the app shows `The audio is empty.`

The text analyzer prefers a saved model artifact from `COGNIVOICE_TEXT_STRESS_ARTIFACT_PATH`. If no artifact exists, it trains from `backend/data/text_stress_dataset.csv` when that file exists. If neither is available, it uses a keyword fallback and reports `text_model_name = keyword_fallback`. Raw audio is never stored.

New `stress_logs` columns persist `text_stress_label`, `text_confidence_score`, and `text_model_name` beside the existing voice label and confidence. Daily dashboard stress continues to use only the voice result.

---

## Running the Python Backend

### 1. Install Backend Dependencies

```bash
pip install -r backend/requirements.txt
```

Required packages:
`fastapi`, `uvicorn`, `python-multipart`, `pydantic`, `torch`, `transformers`, `soundfile`, `scipy`, `numpy`, `scikit-learn`, `pandas`, `joblib`.

### 2. Start the FastAPI Server

From the root project directory (`D:\cognivoice`):

```bash
uvicorn backend.main:app --host 0.0.0.0 --port 8000 --reload
```

Interactive API documentation (Swagger UI):
[http://localhost:8000/docs](http://localhost:8000/docs)

Health Check:
[http://localhost:8000/](http://localhost:8000/)

---

## Running the Flutter Application

### 1. Fetch Flutter Packages

```bash
flutter pub get
```

### 2. Run the App

CogniVoice targets Android and iOS only. For a connected device or emulator:

```bash
flutter run
```

Select a specific target when both are available:

```bash
flutter run -d <android-device-id>
flutter run -d <ios-device-id>
```

The backend URL is selected automatically in `lib/core/constants/api_constants.dart`:
- Android emulator: `http://10.0.2.2:8000`
- iOS simulator: `http://localhost:8000`

For a physical Android or iOS device, set `ApiConstants.baseUrl` to the PC LAN IP
(for example `http://192.168.1.20:8000`) and ensure the backend is started with
`--host 0.0.0.0`.

### 3. Run Analysis & Tests

```bash
flutter analyze
flutter test
```

---

## How to Test Features

### 1. Navigation
- Open the hamburger menu on any main screen to switch between Dashboard, Voice Analysis, Questionnaire, Tasks, Analytics, Breathing, Profile, and Settings.
- There is no bottom navigation bar. The dashboard has no manual refresh button; data refreshes automatically when screens load or after actions complete.
- The Android back button returns from any section to the Dashboard. Pressing it again on the Dashboard exits the app.

### 2. Splash Screen
- Launch the application.
- The branded CogniVoice logo with pulsating glow appears immediately.
- After ~2.2 seconds, it automatically transitions to onboarding, then the welcome screen, and then the main app dashboard.

### 3. Audio Recording & AI Stress Prediction
- Open the drawer and select **Voice Analysis**, or use **Check stress** on the dashboard. Both open the **Stress Predictor** screen directly.
- The assessment protocol dialog appears first. Accept it to continue, or choose **Cancel** to review the guidelines later.
- There is no scripted reading prompt. The screen only asks: "How are you feeling today?"
- Tap **Start Recording** (or the microphone button) and speak naturally for 3-8 seconds.
- Tap **Stop Recording**, then **Submit Audio**.
- The voice result is saved immediately and opens **Voice Analysis Result** with the AI label, confidence, and coping guidance. PSS-4 is separate and does not create a stress log.
- The voice recording screen also shows **Transcribed Text** from Whisper and a separate **Text Stress Result** card with its own label and confidence. If Whisper finds no speech, the screen shows `The audio is empty.`
- The frontend never fabricates or synthesizes audio. If the microphone capture produces no audio bytes, submission is blocked with `The audio is empty. Please record again.` and nothing is sent to the backend. Backend errors that report empty or too-short audio show the same message instead of a raw prediction failure.
- **Online required**: audio is sent to `POST /predict-stress` on the Python backend, which returns voice label and confidence plus transcript and text stress fields. Text stress uses TF-IDF plus logistic regression when the dataset or artifact is available, otherwise it uses a keyword fallback and labels the result accordingly.
- **Offline**: if backend/internet is unavailable, the app shows a clear message that voice prediction requires connection; all other features (tasks, PSS-4, daily plan, dashboard local data, feedback, history) remain usable offline.

### 4. Task Management System
- Open the drawer and select **Task Manager**, or use the **Task Manager** card on the dashboard.
- Tasks are stored in local SQLite first and synced to backend when available. Offline creates/edits/deletes/toggles/timers are queued in sync outbox.
- Tap **New Task** or `+`, fill details, and save. Works offline.
- Use status tabs (`All`, `Pending`, `Completed`) and priority chips to filter.
- Tap a task card to open timer; Start/Pause/Stop persist locally and resume after restart.
- When stopping, choose completed or pending. Session popup shows recorded time and status.

### 5. Productivity Dashboard
- The **Today at a Glance** card shows Stress Label, AI Confidence, Productivity, and Today Score.
- Values show `---` until the matching assessment or task data is available.

### 6. Daily Plan and Weekly History
- Complete the three setup cards: **Check stress**, **Fill questionnaire**, and **Create today plan**.
- Tapping **Create today plan** opens a new screen that lists pending tasks from previous dates and today; future, undated, and completed tasks are hidden. There is no add-task form on this screen.
- If no tasks exist for today or previous pending dates, the screen shows a **Go to Task Manager** button and the **Save today plan** button is disabled (gray).
- After all three steps are complete, the cards are replaced by **Today's Plan**, with checkboxes, progress, and an edit action.
- Directly below Today's Plan, a **Task Manager** shortcut opens the Task Manager tab before the Weekly History section.
- The **Weekly History** section then shows two graphs: **Stress Trend** for AI stress predictions and **Productivity Trend** for daily productivity scores across the current 7 calendar days.
- Graphs use shared date ranges from `DailyPlanController`. Missing days stay as visible gaps, and the latest check for a day replaces earlier checks on that day.
- Stress and productivity are shown as separate timelines. The dashboard does not claim a stress-productivity correlation.

### 7. Analytics and Longitudinal History
- The Analytics tab first shows Stress Trend and Productivity Trend cards for the current 7 calendar days.
- The **Monthly Graphs** section adds **Monthly Stress Graph** and **Monthly Productivity Graph** cards for the current calendar month up to today. Sparse day-number labels keep a full month readable on small screens.
- Open **View Longitudinal History Timeline** or the history icon to see two day-wise tabs.
- **Stress by Day** lists each day's stress label, record time, and AI confidence.
- **Productivity by Day** lists each day's productivity score, label, and completed task count with a progress bar.
- Stress recording time and completed task count are persisted with the daily metrics; older metric records remain readable with fallback values.

---

## Daily Productivity Formula

The implemented formula follows `productivity_formula.md` exactly. It uses only the current day's entries from the `daily_task_entries` table. Entries can be created explicitly through `POST /daily-entries`, or derived from today's tasks through `POST /daily-entries/sync` and `GET /dashboard` using each task's estimated minutes, elapsed time, completion state, and difficulty.

```text
d_i = 1 (Low), 3 (Medium), 5 (High)
p_i = completion_percentage / 100
C_d = sum(E_i * d_i * p_i) / sum(E_i * d_i)
V_d = min(1, sum(E_i * p_i) / sum(A_i)), or 0 when actual time is zero
PS_d = 100 * (0.60 * C_d + 0.40 * V_d)
```

Labels:

- `Optimal`: productivity score from 50 to 100.
- `Low`: productivity score from 0 to 49.99.
- `null`: returned for both score and label when there are no valid daily entries.

`Burnout` is never a productivity label. Stress classification remains a separate voice-based module. The 60:40 weights and the 50-point threshold are named constants at the top of `backend/services/dashboard_service.py`. `lib/core/utils/productivity_formula.dart` mirrors the same calculation for the Flutter offline fallback, and `DashboardController` shows `---` whenever no score is available.

---

## How to Build the Release App

Android APK:

```bash
flutter build apk --release
```

The APK will be generated at:
`build/app/outputs/flutter-apk/app-release.apk`

iOS (requires macOS with Xcode):

```bash
flutter build ios --release
```

The iOS project uses Flutter Swift Package Manager, so no CocoaPods `Podfile` is
required. iOS microphone access and local HTTP backend access are configured in
`ios/Runner/Info.plist`.

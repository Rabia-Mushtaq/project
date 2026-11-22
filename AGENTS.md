# AGENTS Memory & Project Log

## Project Scope
- Final Year Project (FYP) Mobile Application in Flutter with Python FastAPI Backend & HuBERT AI Model.
- Project Title: CogniVoice: An AI-Based Cognitive Stress and Productivity Prediction System
- Authors: Unabia Sahar (Cosc232101011) & Rabia Mushtaq (Cosc232101037)
- Supervisor: Mam Humaira Anwer (KFUEIT)
- Documentation Directory: `project-docs/`

## Agent Rules Reference
All 11 project rules documented in `.agents/rules/project-rules.md` are actively enforced:
1. Stay in the project directory.
2. Memory file: Track progress and decisions in this file (`AGENTS.md`).
3. Follow rules at all times.
4. Local installs only.
5. Official CLI commands only.
6. Stop all processes before stopping.
7. No em dashes anywhere.
8. Maintain README.md.
9. Never create artifacts: Save plans and reports as regular project files.
10. Do not change global settings.
11. Commit regularly, never push.

## Progress & Status
- **Phase 1 Ingestion**: Completed. Deep requirements extracted from `project-docs/CogniVoice_FYP_Documentation.docx`.
- **Phase 2 Flutter Frontend Implementation**: Completed. Generated 30+ files under `lib/`.
- **Phase 3 Verification**: Completed. `flutter analyze` 0 issues, `flutter test` passed.
- **Phase 4 Features Implementation (Completed)**:
  - **Feature 1: Splash Screen**: Modern professional splash screen with glowing pulsating logo emblem, typography, linear progress indicator, and automatic navigation to the main dashboard after 2.4 seconds.
  - **Feature 2: Python Backend**: Modular FastAPI backend in `backend/` with routers, services, Pydantic schemas, and CORS configured.
  - **Feature 3: WavLM AI Stress Model Integration**:
    - Inspected `wavlm_base/best_head.pt` (mirrored to `wavlm-base/best_head.pk`).
    - Verified PyTorch checkpoint architecture: `LayerNorm(768) -> Linear(768, 128) -> ReLU -> Linear(128, 3)`.
    - Exact label mapping extracted: `0: Low Stress`, `1: Medium Stress`, `2: High Stress`.
    - Added required exact comment `# AI Model here` in `backend/services/stress_model.py`.
    - Preloads model once on FastAPI startup with CPU-compatible PyTorch and high-performance NumPy inference.
    - REST endpoint `POST /predict-stress` accepts uploaded audio and returns real label and confidence score.
  - **Feature 4: Flutter Audio Recording**:
    - Integrated audio recording in `voice_recording_view.dart` using the `record` package.
    - Added Start Recording, Stop Recording, and Submit Audio buttons.
    - Handled mic permissions, duration timer, and audio upload to `POST /predict-stress`.
    - Displays predicted stress label and confidence score with error handling.
  - **Feature 5: Persistent Task Management**:
    - SQLite database (`backend/cognivoice.db`) with `tasks` table storing title, description, priority (Low, Medium, High), status (pending, completed), due date/time, and timestamps.
    - Endpoints: `POST /tasks`, `GET /tasks`, `GET /tasks/{id}`, `PUT /tasks/{id}`, `DELETE /tasks/{id}`, `PATCH /tasks/{id}/complete`.
    - Frontend `tasks_view.dart` and `create_task_sheet.dart` with tabs (All, Pending, Completed), priority chips, due date picker, and edit/delete actions.
  - **Feature 6: Productivity Dashboard**:
    - Added exact comment `# Productivity formula logic code goes here` and separate function in `backend/services/dashboard_service.py`.
    - Endpoint `GET /dashboard` computes overall totals plus a daily productivity score and label (`Low`, `Optimal`, `Burnout`) from time efficiency and task efficiency.
    - Daily scope: tasks with `created_at`, `due_date`, or `completed_at` on today's local date.
    - Frontend dashboard displays the score, label, efficiency percentages, task metrics, progress bar, and backend connection indicator.
- **Verification Status**:
  - `flutter analyze`: 0 issues found.
  - `flutter test`: All tests passed.
  - Python backend end-to-end API tests: All endpoints verified (200 OK / 201 Created).
- **Phase 5 Release APK Build (Completed)**:
  - Resolved Kotlin cross-drive incremental compilation issue by setting `kotlin.incremental=false` in `android/gradle.properties`.
  - Accepted Android SDK licenses via `flutter doctor --android-licenses`.
  - Successfully executed `flutter build apk --release`.
  - Release APK binary generated at `build/app/outputs/flutter-apk/app-release.apk` (53.0 MB).
- **Phase 6 Android + iOS Platform Trim (Completed)**:
  - Removed `web/`, `windows/`, `linux/`, and `macos/` scaffolding and their `.metadata` migration entries.
  - Simplified `lib/core/constants/api_constants.dart` to Android and iOS only (Android emulator `10.0.2.2`, iOS simulator `localhost`).
  - Android: app label set to `CogniVoice`, `MainActivity` locked to portrait.
  - iOS: added `NSMicrophoneUsageDescription`, `NSAllowsLocalNetworking`, `ITSAppUsesNonExemptEncryption=false`, `CogniVoice` display name, and portrait-only orientations.
  - iOS uses Flutter Swift Package Manager, so no `ios/Podfile` is needed; adding one would conflict with SPM integration.
  - Updated `README.md` for Android/iOS run, build, LAN backend, and iOS configuration.
  - Kept package/bundle ID `com.example.cognivoice` and blanket Android cleartext HTTP for local backend development.
- **Phase 7 Task Timer (Completed)**:
  - Added `timer_started_at` and `velocity_score` columns to the `tasks` table with a guarded `PRAGMA table_info` migration in `backend/database.py`.
  - Added `POST /tasks/{task_id}/timer` (`TimerUpdate`) to persist start, pause, and stop state and optionally complete the task.
  - Fixed `update_task` so editing a completed task no longer resets `completed_at`.
  - New `TaskDetailView` (`task_detail_view.dart`) opened by tapping any task card; shows live elapsed time and Start/Pause/Stop controls with a Complete/Keep Pending prompt.
  - Timer state in `TaskController` is timestamp-based, supports restart/background resume, accumulates across runs, and disposes its periodic timer.
  - `TaskRepository.getTasks` now treats a reachable backend as the source of truth even when the list is empty, so real tasks are timed instead of mock tasks.
  - Duration formatting now supports `h:mm:ss` for sessions over an hour.
  - Verification: `flutter analyze` 0 issues, `flutter test` passed, backend timer smoke test passed.
- **Phase 8 Daily Productivity Score (Completed)**:
  - Implemented the user-provided formula in `backend/services/dashboard_service.py`:
    - `time_efficiency = time on today's completed tasks / total time on today's tasks`
    - `task_efficiency = today's completed tasks / today's total tasks`
    - `score = 100 * (0.5 * time_efficiency + 0.5 * task_efficiency)`
  - Labels: `Burnout` when 6h or more tracked and under half of today's tasks are completed; `Optimal` at score 60 or above; otherwise `Low`.
  - Added daily metrics and efficiency fields to `DashboardResponse`: `time_efficiency`, `task_efficiency`, `daily_total_tasks`, `daily_completed_tasks`, `daily_total_elapsed_seconds`, `daily_completed_elapsed_seconds`.
  - Added `completedAt` parsing to `TaskModel`.
  - `DashboardController` parses the new fields and mirrors the formula as an offline fallback.
  - Dashboard card now shows the daily score out of 100, label badge, today's completion count, and time/task efficiency bars.
  - Updated `README.md` with the formula, thresholds, and tuning constants.
  - Verification: `flutter analyze` 0 issues; backend formula unit checks and a seeded SQLite dashboard test passed.
- **Phase 9 Mouse Tracker & State Scheduler Fix (Completed)**:
  - Diagnosed `Assertion failed: !_debugDuringDeviceUpdate is not true` in `mouse_tracker.dart`.
  - Root cause: Synchronous state notifications (`notifyListeners()` / `setState()`) triggered during `SchedulerPhase.persistentCallbacks` or `SchedulerPhase.postFrameCallbacks` (such as `RendererBinding.mouseTrackerUpdate`) mutated widget/mouse annotation states, re-entering `_deviceUpdatePhase` while `_debugDuringDeviceUpdate` was active.
  - Created `SafeNotifier` mixin (`lib/core/utils/safe_notifier.dart`) which checks `WidgetsBinding.instance.schedulerPhase` and defers notifications to `Future.microtask` when called during frame build or post-frame callbacks.
  - Applied `SafeNotifier` mixin across all 6 controllers (`TaskController`, `DashboardController`, `StressAssessmentController`, `AnalyticsController`, `AuthController`, `ProfileController`).
  - Updated post-frame initializations in `TaskDetailView` and `FeedbackView` to use `Future.microtask`.
  - Added `mounted` guards to periodic timers in `ForgotPasswordView` and `BreathingExerciseView`.
  - Verification: `flutter analyze` 0 issues, `flutter test` passed.
- **Phase 10 WavLM Stress Lab Layout Fix (Completed)**:
  - Fixed "RenderBox was not laid out" crash when opening `VoiceRecordingView`.
  - Root cause: global `ElevatedButtonTheme` uses `minimumSize: Size(double.infinity, ...)`, and the three action buttons sat in a `Row`; `Row` lays out non-flex children with unbounded max width, so the buttons demanded infinite width and layout aborted.
  - Replaced the button `Row` with a `Wrap` and set finite `minimumSize: Size(0, 40)`, shrink-wrap tap targets, and compact padding on each button.
  - Verification: `flutter analyze` 0 issues, `flutter test` passed.
- **Phase 11 Responsive UI Hardening (Completed)**:
  - Added `test/responsive_audit_test.dart`, which renders 14 screens at `320x700` with mock repositories and asserts no `RenderFlex` overflow.
  - Fixed overflow sources with local `Expanded`/`Flexible`, ellipsis, `Wrap`, and `FittedBox` where needed; the global button theme was left unchanged.
  - Key screens: dashboard productivity header/score, analytics Yerkes header and zone labels, history log rows and metric pairs, tasks due/badge rows, profile feedback stars/dropdown, PSS-4 header, recommendations, breathing phases, voice recording, and acoustic metrics.
  - `StatusBadge` labels now truncate with ellipsis and are `Flexible` in space-constrained rows.
  - Verification: `flutter analyze` 0 issues, `flutter test` all 15 tests passed, including all 14 responsive screen checks.
- **Phase 12 Daily Dashboard Status, Onboarding Cards, and Trend Graphs (Completed)**:
  - Added local daily state persistence with `DailyPlanModel`, `DailyPlanRepository`, and `DailyPlanController` using the existing `path_provider` dependency. No new package was added.
  - `DailyPlanState` stores today's stress check, PSS-4 completion, plan creation, selected task IDs, and a rolling 30-day metric history in `cognivoice_daily_plan.json`.
  - `DashboardStatusCard` now shows Stress Label, AI Confidence, Productivity, and Today Score with `---` when data is unavailable, plus a link that opens the Analytics tab.
  - Added three horizontally scrollable setup cards: Check stress, Fill questionnaire, and Create today plan. Once all three are complete, they are replaced by `DailyPlanCard`.
  - `DailyPlanSheet` allows selecting pending tasks, creating a new task due today, and saving the selected IDs as the daily plan.
  - `TaskController.addTask` now returns the created `TaskModel` so newly created tasks can be selected immediately in the daily plan.
  - `StressAssessmentController.finalizeAssessment` records AI stress label and confidence; `Pss4SurveyView` records questionnaire completion; `DashboardController.refresh` records the daily productivity snapshot.
  - `AnalyticsView` now includes `StressTrendCard` and `ProductivityTrendCard` backed by the local metric history, while keeping the existing Yerkes-Dodson curve.
  - Added `test/daily_plan_controller_test.dart` and updated smoke/responsive tests with the new providers.
  - Verification: `flutter analyze` 0 issues, `flutter test` all 16 tests passed.
- **Phase 13 Comprehensive UI Polish, Onboarding & Disclaimer, Task Time Allocation, Navigation Drawer (Completed)**:
  - **Clean Splash Screen**: Refactored `splash_view.dart` to strictly display only the CogniVoice glowing emblem logo and project title "CogniVoice" with a professional gradient background, navigating automatically to Onboarding after 2.2 seconds. Removed all buttons, descriptions, and loading bars.
  - **Step-by-step Onboarding**: Built `onboarding_view.dart` with 3 clean slides covering Voice Stress Analysis, Questionnaires, and Task & Productivity Tracking. Included Next, Back, and Skip navigation, page indicator dots, and "Get Started" navigating to Welcome.
  - **Welcome & Authentication Screen**: Implemented `welcome_view.dart` (`/welcome`) offering Sign In, Create Account (Register), and Continue as Guest without creating dummy database credentials or breaking backend auth.
  - **Voice Stress Analysis Disclaimer Gate**: Added pre-recording safety and reliability protocol in `voice_recording_view.dart`. Explains quiet room requirement, fully awake/alert state, 10-minute post-wake delay, drowsiness voice impact, and non-clinical AI estimate. Only allows recording after user acknowledges via "I Understand & Continue"; provides a graceful "Postpone" option with a friendly banner and view guidelines action.
  - **Voice Recording UI Polish**: Clean layout with glowing stateful microphone, Start Recording, Stop Recording, and Submit Audio buttons, duration/status pills, and AI stress prediction card with color-coded stress level, confidence score, and cognitive recommendation feedback.
  - **Automatic Task Time Allocation**: Added `TaskTimeConfig` (`task_time_config.dart`) setting Easy (30m), Medium (60m), Hard (120m) defaults. Integrated automatic allocation in `CreateTaskSheet`, allowing manual +/- 15m editing and custom inputs. Added `estimated_minutes` column with SQLite migration in `backend/database.py`, Pydantic models, task service, and Flutter `TaskModel`, displaying time badges on task cards and task detail timers.
  - **Comprehensive Navigation Drawer**: Built `AppDrawer` (`app_drawer.dart`) featuring 8 core sections: Dashboard, Voice Analysis, Questionnaire (PSS-4), Task Manager, Analytics & Yerkes Curve, Breathing & Coping, Profile, and Settings & Privacy. Added hamburger menu leading icon buttons to all main shell views (`DashboardView`, `StressHubView`, `TasksView`, `AnalyticsView`, `ProfileView`).
  - **Verification**: `flutter analyze` 0 issues, 23/23 tests passed (`flutter test`), Python backend SQLite task service verified.

- **Phase 14 Refinements & User Feedback Implementation (Completed)**:
  - **Reverse Questionnaire Scoring**: Inverted PSS-4 scoring sequence from 0..4 to 4..0 using reverse scoring formula `reverse_score = 4 - original_score`. Updated option strings and scoring logic without affecting interpretation categories.
  - **Questionnaire Result Percentage**: Added dynamic percentage readout under PSS-4 total score and status badge.
  - **Calculate Terminology**: Replaced Multi-Modal references in survey view and result triangulation headers with "Calculate".
  - **Dashboard Header Alignment**: Positioned application emblem logo and "CogniVoice" title above greeting with refined vertical hierarchy and zero horizontal overflow.
  - **Voice Recording Disclaimer & Prompt**: Updated guideline label to "Postpone if sleepy", action button to "Cancel", and reading prompt to natural voice recording instructions.
  - **Task Manager & Analytics Refinements**: Centered circular focus timer to prevent clipping, removed duplicate plus action icon in AppBar, and removed the two coordinate summary boxes from Analytics.
  - **Profile Avatar**: Standardized researcher profile avatar with a clean person icon.
  - **Section Removals & Renaming**: Removed Coping Strategies Library from profile, renamed Prediction Accuracy Feedback to "Feedback", and removed biometric privacy callouts from Hub and Settings.
  - **Settings & Legal Placeholders**: Styled "Immediate Raw Audio Purge" with bold typography, and added clickable settings tiles for "Privacy Policy" and "Terms & Conditions" navigating to new dedicated views.
  - **Academic Attribution**: Cleaned up Academic FYP Attribution by removing methodology references while preserving student authors and supervisor credit.
  - **Verification**: `flutter analyze` 0 issues, 23/23 tests passed (`flutter test`), 0 em dashes detected.

- **Phase 14 Daily Productivity Formula Specification Implemented (Completed)**:
  - Replaced the old 0.5/0.5 time/task efficiency formula with the exact `productivity_formula.md` model in `backend/services/dashboard_service.py`, keeping the required `# Productivity formula logic code goes here` marker.
  - Difficulty now normalizes Low=1, Medium=3, High=5, including legacy 1/2/3 `difficulty_weight` values.
  - Added `C_d = sum(E_i * d_i * p_i) / sum(E_i * d_i)`, `V_d = min(1, sum(E_i * p_i) / sum(A_i))` with zero-time fallback, and `PS_d = 100 * (0.60 * C_d + 0.40 * V_d)`, clamped and rounded to one decimal.
  - Labels are now only `Low` (0-49.99) and `Optimal` (50-100). The `Burnout` label and the 6-hour rule were removed so productivity stays independent from stress detection.
  - No valid daily entries now return `null` score and label instead of `0.0`/`Low`.
  - Added a `daily_task_entries` SQLite table plus `DailyTaskEntryCreate`/`DailyTaskEntryResponse` schemas, `daily_entry_service.py` (normalization, create, list, delete, and task sync), and `POST/GET/DELETE /daily-entries` plus `POST /daily-entries/sync` routes.
  - Manual entries take precedence over task-derived entries, and entries whose parent task is already represented are excluded to prevent double counting.
  - `DashboardResponse` now exposes `completion_component`, `time_efficiency`, `daily_total_entries`, and nullable score/label. The old `task_efficiency` field was replaced by `completion_component`.
  - Added `lib/core/utils/productivity_formula.dart` mirroring the exact formula for the Flutter offline fallback. `DashboardController` now exposes `hasProductivityData` and `completionComponent`, and `DashboardView` shows `---` with no entries, relabeled efficiency bars to C_d and V_d, and removed the Burnout badge color.
  - Updated `README.md` with the new formula, endpoints, labels, and null behavior.
  - Verification: `flutter analyze` 0 issues, `flutter test` 30/30 passed, `python -m unittest discover -s backend/tests` 6/6 passed, backend end-to-end dashboard smoke checks passed.
- **Phase 15 Dashboard Weekly History Graphs (Completed)**:
  - Removed every correlation-oriented card below Today's Plan on the dashboard: Cognitive Status, Productivity & Task Metrics, metric tiles, Active Alert, Mini Yerkes-Dodson preview, and Recent Biometric Checks carousel.
  - Dashboard now ends with a **Weekly History** section that filters `DailyPlanController.metrics` to the last 7 calendar days and renders `StressTrendCard` and `ProductivityTrendCard` from the analytics module as separate graphs.
  - Stress and productivity are presented as independent timelines. No stress-productivity correlation is implied on the dashboard.
  - Updated the productivity trend subtitle to describe completed work and time used instead of the removed task-efficiency wording.
  - Updated `README.md` dashboard and daily-plan sections to describe the new layout.
  - Verification: `flutter analyze` 0 issues, `flutter test` 30/30 passed including the 320x700 DashboardView overflow audit.
- **Phase 16 Dashboard Refresh and Navigation Cleanup (Completed)**:
  - Removed the dashboard refresh `IconButton` (`Icons.refresh_rounded`, tooltip `Refresh Dashboard`) from `dashboard_view.dart`; pull-to-refresh and automatic refreshes remain.
  - Removed the bottom navigation bar from `main_shell_view.dart`; section switching now uses the existing `AppDrawer`.
  - Wrapped the shell in `PopScope<Object?>` so the Android back button from any non-dashboard section switches to the Dashboard tab, while back on the Dashboard exits normally.
  - Added `test/navigation_shell_test.dart` with a transparent PNG HTTP mock to verify the missing refresh button, missing bottom navigation, and back-to-dashboard behavior.
  - Updated `README.md` navigation/test-feature instructions to describe drawer-only navigation and back behavior.
  - Verification: `flutter analyze` 0 issues, `flutter test` 32/32 passed.
- **Phase 17 Dashboard Cleanup, Task Shortcut, and Light Default Theme (Completed)**:
  - Removed the leftover `Backend Live` / `Local Mock` indicator container from `dashboard_view.dart`.
  - Cleared all seed entries from `lib/data/mock/mock_tasks.dart`, so `TaskRepository` starts with an empty local list and relies on backend data or newly created tasks.
  - Added a tappable **Manage Your Tasks** card directly before `StressTrendCard`; it switches the shell to the Task Manager tab (index 2) or pushes `AppRoutes.tasks` when used outside the shell.
  - Changed `ProfileController` default `themeMode` from `ThemeMode.dark` to `ThemeMode.light` while keeping the settings toggle and dark theme available.
  - Extended `test/navigation_shell_test.dart` to cover hidden backend status, task shortcut navigation, empty mock tasks, and light default theme.
  - Updated `README.md` for the shortcut card, empty task list, and light default theme.
  - Verification: `flutter analyze` 0 issues, `flutter test` 35/35 passed.
- **Phase 18 Voice Flow Simplification (Completed)**:
  - Renamed the dashboard shortcut card to `Task Manager` and moved it above the `Weekly History` heading; it now switches to shell tab index 1.
  - Removed `stress_hub_view.dart`, its `/stress-hub` route, and the `stressAssessmentHub` route constant.
  - Shell tabs are now Dashboard (0), Tasks (1), Analytics (2), and Profile (3); the drawer Voice Analysis item resets assessment state and pushes `AppRoutes.voiceRecording` directly.
  - Dashboard **Check stress** setup card now resets assessment state and opens `AppRoutes.voiceRecording` directly.
  - Verified the existing pre-recording disclaimer still appears and gates recording from both entry points; tests cover Cancel, acceptance controls, and back navigation.
  - Replaced user-facing `WavLM` wording with `Stress Predictor` on the voice screen, drawer footer, result transcript, and task hint. The backend implementation was WavLM-based until Phase 19.
  - Simplified the spoken prompt to `I feel calm and ready to work today.`
  - Updated `README.md` and `test/responsive_audit_test.dart` for the removed Stress Hub screen.
  - Verification: `flutter analyze` 0 issues, `flutter test` 35/35 passed.
- **Phase 19 HuBERT Base Model Migration (Completed)**:
  - Replaced the WavLM stress backbone with HuBERT Base. The active checkpoint is now `hubert_base/best_head.pt`.
  - Inspected checkpoint metadata: `input_dim=768`, `model_name=hubert_base`, labels `0: Low Stress`, `1: Medium Stress`, `2: High Stress`, `best_epoch=20`, `best_validation_macro_f1=0.7746691038620171`.
  - Updated `backend/config.py` with `hubert_base` candidate paths, `MODEL_NAME=hubert_base`, and `HUBERT_BACKBONE_NAME=facebook/hubert-base-ls960` with environment overrides.
  - Refactored `backend/services/stress_model.py` to load HuBERT weights and the cached HuBERT backbone while preserving the exact `# AI Model here` marker and the NumPy fallback path.
  - Updated `/predict-stress` metadata, Pydantic schema default, FastAPI startup logs, and health response to report `hubert_base`.
  - Updated `README.md` model integration section and test fixture wording.
  - Verification: HuBERT checkpoint smoke test passed with `hubert_base/best_head.pt` and a valid prediction; `python -m compileall -q backend` passed; `python -m unittest discover -s backend/tests -v` 6/6 passed; `flutter analyze` 0 issues; `flutter test` 35/35 passed.
- **Phase 20 Session Popup Simplification (Completed)**:
  - Simplified the `Session Recorded` popup in `task_detail_view.dart` so it shows only `Time recorded` and task `Status` as `Completed` or `Pending`.
  - Removed task velocity, predicted state, and extra status guidance from the popup while keeping productivity logging and dashboard refresh behavior unchanged.
  - Status now comes from the saved task so an already completed task is not shown as pending.
  - Updated `README.md` task timer section.
  - Verification: `flutter analyze` 0 issues; `flutter test` 35/35 passed.


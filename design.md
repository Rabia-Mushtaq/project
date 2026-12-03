# Chapter 4: Software Process Model and System Design

## 4.1 Software Process Model

CogniVoice follows an **Agile-Scrum process model** adapted to a two student Final Year Project team. The original project documentation selected Agile-Scrum because the system combines user facing mobile development, backend API development, database design, and experimental AI components. These areas require frequent inspection, early risk detection, and repeated refinement.

The project history in `AGENTS.md` shows the model in practice. Work was delivered as 35 numbered phases, from requirements ingestion and Flutter frontend generation through backend integration, HuBERT Base migration, Whisper transcription, offline mode, database cleanup, dashboard refinements, and verification. Each phase produced an observable increment and was followed by checks such as `flutter analyze`, `flutter test`, Python unit tests, API smoke tests, responsive layout audits, and release APK builds.

The adapted Scrum flow used for CogniVoice is:

1. **Requirement and backlog identification:** The documentation and supervisor guidance were converted into functional and non functional requirements, then grouped into deliverable features.
2. **Iteration planning:** Each increment selected a focused set of features or fixes, such as task timer persistence, responsive UI hardening, or HuBERT Base migration.
3. **Design and implementation:** The Flutter frontend, FastAPI backend, SQLite schemas, AI services, and UI workflows were developed in small, reviewable changes.
4. **Verification:** Automated analysis, widget tests, backend unit tests, smoke tests, and manual feature checks validated each increment.
5. **Review and refinement:** Feedback and observed defects were folded into the next increment, for example the scheduler state fix, WavLM to HuBERT migration, daily productivity formula replacement, and Whisper transcription correction.

This process is iterative because the design is revisited after every verification cycle, and incremental because each phase adds or improves a working part of the system.

### 4.1.1 Benefits of Selected Model

- **Supports changing AI requirements.** The model allowed the stress prediction component to move from WavLM to HuBERT Base and later to include Whisper transcription and a separate text stress analyzer without restarting the whole design.
- **Encourages early risk detection.** Risks such as audio layout failure, scheduler re-entry, responsive overflow, model loading problems, and database migration issues were found and corrected in focused phases.
- **Improves requirement traceability.** Each phase records what changed and how it was verified, which makes it easier to map requirements to implementation evidence.
- **Fits a small FYP team.** Short, focused increments are manageable for two students and allow parallel progress on Flutter and backend areas.
- **Supports user centered refinement.** The onboarding flow, disclaimer gate, navigation drawer, questionnaire scoring, dashboard layout, and task shortcuts were refined through repeated usability decisions.
- **Maintains a working baseline.** Verification after each increment kept the application analyzable and testable throughout development.
- **Handles modular integration.** Separate routers, services, repositories, controllers, and views could evolve independently while preserving the overall system architecture.
- **Reduces final delivery risk.** Release APK building, backend tests, and responsive audits were performed before final submission rather than being left as final phase activities.

### 4.1.2 Limitations of Selected Model

- **Documentation can lag behind implementation.** Rapid refinement created stale references in older documents, including WavLM, TensorFlow Lite, combined stress scoring, and removed dashboard modules.
- **Scope creep is likely.** The number of refinements increased from core stress and task features to onboarding, offline sync, monthly graphs, text stress, and legal views, which can stretch academic timelines.
- **Formal Scrum artifacts are limited.** The project keeps a phase log rather than complete product backlogs, sprint backlogs, burn down charts, and velocity reports.
- **Feedback dependency remains.** Some design decisions rely on timely supervisor or tester feedback, so delayed feedback can slow the next refinement cycle.
- **Repeated integration changes add cost.** Model migration, schema version changes, and navigation changes require updates across frontend, backend, tests, and documentation.
- **Small team review depth is constrained.** With two student developers, peer review is less formal than in a professional Scrum team.
- **Offline and authentication contradictions need discipline.** The current code supports account based protected routes and restore session offline behavior, while older documentation describes guest only local mode. Agile refinement helps correct this, but only if documentation is updated with each change.

## 4.2 Design

### 4.2.1 Methodology of the Proposed System

The proposed system is designed as a layered, modular, local first mobile application supported by a Python FastAPI backend. The design separates user interaction, application state, data access, AI inference, and persistence so that each layer can be tested and changed independently.

The methodology follows these stages:

1. **Input acquisition:** The user records natural speech after accepting the voice analysis disclaimer, or completes the PSS-4 questionnaire, or creates and tracks tasks.
2. **Input preparation:** Uploaded audio is decoded to 16 kHz mono float32. Questionnaire responses are scored using question specific values. Task inputs are normalized into estimated minutes, actual minutes, completion percentage, and difficulty.
3. **Analysis and inference:** HuBERT Base with the custom classification head produces the voice stress label and confidence. Whisper `tiny.en` produces a transcript. The text stress analyzer produces a separate text result. PSS-4 produces its own questionnaire result. Productivity is computed from daily task entries only.
4. **Persistence and synchronization:** Backend SQLite stores canonical records. Flutter local SQLite stores offline first records and a sync outbox. Connectivity triggers outbox push and remote pull.
5. **Presentation and feedback:** The dashboard, today plan, analytics, and history views present stress and productivity as independent timelines with clear empty states and responsive layouts.

The core design layers are:

| Layer | Main Responsibility | Key Implementation |
|---|---|---|
| Presentation | Screens, widgets, navigation drawer, responsive layout, Material 3 theme | `lib/features/`, `lib/core/widgets/`, `lib/core/theme/` |
| Application state | UI state, workflow coordination, safe notification, offline fallback | Controllers such as `TaskController`, `DashboardController`, `StressAssessmentController`, `DailyPlanController` |
| Domain and model | Data shapes, scoring helpers, productivity formula mirror, formatting | `lib/data/models/`, `lib/core/utils/` |
| Repository | Local first reads, API calls, outbox writes, remote pull | `lib/data/repositories/` |
| Service | HTTP client, secure storage, local SQLite, sync orchestration | `lib/data/services/` |
| API | REST endpoints, request validation, authentication dependency, response schemas | `backend/routers/`, `backend/models/` |
| Backend services | Task CRUD, dashboard calculation, daily entry sync, stress logs, feedback | `backend/services/` |
| AI inference | HuBERT voice stress, Whisper transcription, text stress classification | `backend/services/stress_model.py`, `transcription_service.py`, `text_stress_service.py` |
| Persistence | Backend SQLite and mobile local SQLite | `backend/database.py`, `lib/data/services/local_db_service.dart` |

Important design decisions:

- **Drawer based navigation:** Main section switching uses the navigation drawer. The Android back button returns to Dashboard from other shell sections.
- **Local first data access:** Tasks, stress logs, feedback, and daily plans are read from local SQLite first. Background synchronization avoids blocking the user when the backend is unreachable.
- **Voice prediction is online only:** Audio is uploaded to `POST /predict-stress`. Other features remain usable offline. Raw audio is not stored.
- **Separated stress results:** Voice stress finalization saves a stress log with `pss4_score = null`. PSS-4 calculation marks questionnaire completion and opens a questionnaire result. It never creates a stress log.
- **Independent productivity formula:** Productivity uses `daily_task_entries` with difficulty adjusted completion and time efficiency. Stress is not an input to productivity.
- **Daily metric history:** Daily plans store a rolling metrics history used by weekly and monthly graphs and by day wise history views.
- **Safe state notification:** Controllers use `SafeNotifier` to defer notifications during constrained scheduler phases.
- **Responsive validation:** Screens are checked at 320x700 to prevent `RenderFlex` overflow on small devices.

The productivity calculation used by the backend and mirrored for offline fallback is:

```text
d_i = 1 for Low, 3 for Medium, 5 for High
p_i = completion_percentage / 100
C_d = sum(E_i * d_i * p_i) / sum(E_i * d_i)
V_d = min(1, sum(E_i * p_i) / sum(A_i)), or 0 when actual time is zero
PS_d = 100 * (0.60 * C_d + 0.40 * V_d)
```

The resulting label is `Optimal` for scores from 50 to 100 and `Low` for scores from 0 to 49.99. If no valid daily entries exist, both score and label are null and the UI shows `---`.

### 4.2.2 Entity Relationship Diagram

CogniVoice uses two SQLite databases. The backend database is canonical and synchronized with the mobile client. The Flutter local database enables offline access and queues pending writes.

#### Backend Entity Relationship Diagram

```mermaid
erDiagram
    USERS ||--o{ REFRESH_TOKENS : has
    USERS ||..o{ TASKS : owns
    USERS ||..o{ DAILY_TASK_ENTRIES : owns
    USERS ||..o{ DAILY_PLANS : owns
    USERS ||..o{ STRESS_LOGS : owns
    USERS ||..o{ FEEDBACKS : owns
    TASKS ||..o{ DAILY_TASK_ENTRIES : derives
    DAILY_PLANS ||..o{ TASKS : references_task_ids
    TASKS ||..o{ STRESS_LOGS : optionally_relates

    USERS {
        string user_id PK
        string email UK
        string full_name
        string password_hash
        string role
        int is_active
        string created_at
        string updated_at
    }

    REFRESH_TOKENS {
        string token_id PK
        string user_id FK
        string token_hash
        string expires_at
        string revoked_at
        string created_at
    }

    TASKS {
        string task_id PK
        string user_id
        string title
        string description
        string priority
        string status
        string due_date
        string created_at
        string completed_at
        int elapsed_seconds
        int difficulty_weight
        string timer_started_at
        real velocity_score
        int estimated_minutes
        string updated_at
        string deleted_at
    }

    DAILY_TASK_ENTRIES {
        string entry_id PK
        string user_id
        string task_id
        string entry_date
        real expected_minutes
        real actual_minutes
        real completion_percentage
        int difficulty
        string parent_task_id
        string source
        string created_at
    }

    DAILY_PLANS {
        string user_id PK
        string date PK
        int stress_checked
        int questionnaire_done
        int plan_created
        int questionnaire_score
        string stress_label
        real stress_confidence
        string task_ids_json
        string metrics_json
        string updated_at
        string deleted_at
    }

    STRESS_LOGS {
        string stress_id PK
        string user_id
        string stress_label
        real confidence_score
        string recorded_at
        string model_name
        real audio_duration_seconds
        real jitter_val
        real shimmer_val
        real pitch_f0
        string transcript
        string text_stress_label
        real text_confidence_score
        string text_model_name
        int pss4_score
        string task_id
        string task_title
        string created_at
        string updated_at
        string deleted_at
    }

    FEEDBACKS {
        string feed_id PK
        string user_id
        int rating
        string description
        int accuracy_match
        string category
        string created_at
        string updated_at
        string deleted_at
    }
```

Backend entity notes:

- `users` stores account identity, hashed password, role, and activation state.
- `refresh_tokens` is the only table with an explicit foreign key constraint, linking a refresh token to a user.
- `tasks` stores task content, priority, status, due date, timer state, elapsed time, estimated minutes, and soft deletion.
- `daily_task_entries` stores the authoritative inputs for the productivity formula. Entries may be manual or derived from tasks.
- `daily_plans` stores daily setup flags, selected task IDs, and metric snapshots as JSON text.
- `stress_logs` stores the voice stress result and the separate text stress result in the same record. `pss4_score` is null for voice only records.
- `feedbacks` stores user ratings, description, accuracy match, and category.

#### Mobile Local Entity Relationship Diagram

```mermaid
erDiagram
    TASKS_LOCAL ||..o{ SYNC_OUTBOX : queued_as
    STRESS_LOGS_LOCAL ||..o{ SYNC_OUTBOX : queued_as
    FEEDBACKS_LOCAL ||..o{ SYNC_OUTBOX : queued_as
    DAILY_PLANS_LOCAL ||..o{ SYNC_OUTBOX : queued_as
    SYNC_STATE ||..o{ SYNC_OUTBOX : tracks

    TASKS_LOCAL {
        string task_id PK
        string user_id
        string title
        string description
        string priority
        string status
        string due_date
        string created_at
        string completed_at
        int elapsed_seconds
        int difficulty_weight
        string timer_started_at
        real velocity_score
        int estimated_minutes
        string updated_at
        string deleted_at
        string sync_status
    }

    STRESS_LOGS_LOCAL {
        string stress_id PK
        string user_id
        string stress_label
        real confidence_score
        string recorded_at
        string model_name
        real audio_duration_seconds
        real jitter_val
        real shimmer_val
        real pitch_f0
        string transcript
        int pss4_score
        string task_id
        string task_title
        string text_stress_label
        real text_confidence_score
        string text_model_name
        string created_at
        string updated_at
        string deleted_at
        string sync_status
    }

    FEEDBACKS_LOCAL {
        string feed_id PK
        string user_id
        int rating
        string description
        int accuracy_match
        string category
        string created_at
        string updated_at
        string deleted_at
        string sync_status
    }

    DAILY_PLANS_LOCAL {
        string user_id PK
        string date PK
        int stress_checked
        int questionnaire_done
        int plan_created
        int questionnaire_score
        string stress_label
        real stress_confidence
        string task_ids_json
        string metrics_json
        string updated_at
        string deleted_at
        string sync_status
    }

    SYNC_OUTBOX {
        int id PK
        string user_id
        string entity_type
        string entity_id
        string operation
        string payload_json
        string created_at
        int attempt_count
        string last_attempt_at
        string last_error
        string synced_at
    }

    SYNC_STATE {
        string entity_type PK
        string user_id PK
        string last_pulled_at
        string last_pushed_at
    }
```

Mobile entity notes:

- The local database is version 3 and the file is `cognivoice_local.db`.
- `sync_status` marks local records that still need to be pushed.
- `sync_outbox` stores queued create, update, and delete operations as JSON payloads.
- `sync_state` stores the last pull and push timestamps for each entity type and user.
- Local tables mirror backend record IDs so that remote pull can replace local rows safely.

### 4.2.3 UML Diagrams

#### 4.2.3.1 Use Case Diagram of the System

```mermaid
flowchart TB
    Visitor[Unauthenticated Visitor]
    User[Authenticated User]
    Backend[FastAPI Backend Actor]
    AI[AI Service Actor]

    subgraph System[CogniVoice System]
        UC1([Onboard and enter app])
        UC2([Sign in or register])
        UC3([Restore session offline])
        UC4([Record voice sample])
        UC5([View voice and text stress results])
        UC6([Complete PSS-4 survey])
        UC7([Manage tasks])
        UC8([Start pause and stop focus timer])
        UC9([Create today plan])
        UC10([View dashboard])
        UC11([View analytics and history])
        UC12([Submit feedback])
        UC13([Manage settings and legal views])
        UC14([Accept disclaimer gate])
        UC15([Synchronize local data])
        UC16([Predict voice stress])
        UC17([Transcribe speech])
        UC18([Analyze text stress])
    end

    Visitor --> UC1
    Visitor --> UC2
    Visitor --> UC13
    User --> UC3
    User --> UC4
    User --> UC5
    User --> UC6
    User --> UC7
    User --> UC8
    User --> UC9
    User --> UC10
    User --> UC11
    User --> UC12
    User --> UC13

    UC4 -. include .-> UC14
    UC4 -. include .-> UC16
    UC16 -. include .-> UC17
    UC17 -. include .-> UC18
    UC9 -. include .-> UC7
    UC11 -. include .-> UC10
    UC15 -. include .-> UC3

    Backend --> UC2
    Backend --> UC7
    Backend --> UC10
    Backend --> UC15
    AI --> UC16
    AI --> UC17
    AI --> UC18
```

Use case notes:

- The voice flow and questionnaire flow are separate. Voice prediction saves a stress log. PSS-4 produces a questionnaire result only.
- Voice prediction requires backend connectivity. Local tasks, daily plan, feedback, history, and dashboard snapshots remain available offline.
- The disclaimer gate must be accepted before recording starts.

#### 4.2.3.2 Class Diagram of the System

```mermaid
classDiagram
direction LR

class AppRouter {
    +onGenerateRoute(settings)
    +isPublicRoute(name)
    +guardAuthenticatedRoute()
}

class AuthController {
    -AuthRepository authRepository
    +login(email, password)
    +register(email, password, fullName)
    +restoreSession()
    +logout()
    +bindUser(userId)
}

class TaskController {
    -TaskRepository taskRepository
    -DailyPlanController dailyPlanController
    +addTask(task)
    +updateTask(task)
    +deleteTask(taskId)
    +toggleComplete(task)
    +startTimer(task)
    +pauseTimer(task)
    +stopTimer(task, complete)
    +todayPendingTasks()
    +previousAndTodayPendingTasks()
}

class StressAssessmentController {
    -ApiService apiService
    -StressRepository stressRepository
    -DailyPlanController dailyPlanController
    +startRecording()
    +stopRecording()
    +submitAudioToBackend()
    +calculatePss4()
    +finalizeAssessment()
}

class DailyPlanController {
    -DailyPlanRepository dailyPlanRepository
    +markStressChecked(label, confidence, recordedAt)
    +markQuestionnaireDone(score)
    +savePlan(taskIds)
    +recordProductivity(score, label, completedTasks)
    +weeklyMetrics()
    +monthlyMetrics()
}

class DashboardController {
    -ApiService apiService
    -DailyPlanController dailyPlanController
    +refresh()
    +recordDailySnapshot()
    +offlineProductivityFallback()
}

class AnalyticsController {
    -DailyPlanController dailyPlanController
    +loadMetrics()
}

class ProfileController {
    -FeedbackRepository feedbackRepository
    +toggleTheme()
    +submitFeedback(rating, description, category)
}

class ApiService {
    +setAuthToken(token)
    +predictStress(filePath)
    +getTasks(since)
    +createTask(task)
    +getDashboard()
    +upsertDailyPlan(plan)
    +createStressLog(log)
    +createFeedback(feedback)
    +refreshTokenIfNeeded()
}

class LocalDbService {
    +init()
    +enqueueOutbox(entityType, entityId, operation, payload)
    +pendingOutbox()
    +markOutboxSynced(id)
    +markOutboxFailed(id, error)
}

class SyncService {
    +start()
    +syncAll()
    +pushOutbox()
    +pullRemote()
}

class TokenStorage {
    +saveTokens(access, refresh)
    +readAccessToken()
    +readRefreshToken()
    +cacheUser(user)
    +clearTokens()
}

class TaskRepository {
    +getTasks()
    +saveTask(task)
    +deleteTask(taskId)
    +saveTimerState(task)
    +sync()
}

class StressRepository {
    +getLogs()
    +saveLog(log)
    +sync()
}

class FeedbackRepository {
    +getFeedback()
    +saveFeedback(feedback)
    +sync()
}

class DailyPlanRepository {
    +getPlans()
    +upsertPlan(plan)
    +sync()
}

class TaskModel {
    +String taskId
    +String title
    +String priority
    +String status
    +int elapsedSeconds
    +int estimatedMinutes
    +String timerStartedAt
    +bool isDueOn(date)
}

class StressLogModel {
    +String stressId
    +String stressLabel
    +double confidenceScore
    +String transcript
    +String textStressLabel
    +int pss4Score
}

class SurveyModel {
    +scoreAnswer(index, value)
    +totalScore(answers)
    +percentage(total)
    +interpretation(total)
}

class DailyMetric {
    +String date
    +String stressLabel
    +double confidence
    +double productivityScore
    +String productivityLabel
    +String stressRecordedAt
    +int completedTasks
}

class FastAPIApp {
    +startup()
    +registerRouters()
    +health()
}

class AuthService {
    +hashPassword(password)
    +verifyPassword(password, hash)
    +createAccessToken(user)
    +createRefreshToken(user)
    +getCurrentUser(token)
}

class TaskService {
    +createTask(task)
    +listTasks(filters)
    +updateTask(taskId, payload)
    +deleteTask(taskId)
    +toggleComplete(taskId)
    +saveTimerState(taskId, payload)
}

class DashboardService {
    +getDashboardStatistics(userId)
    +computeProductivityFormula(entries)
    +normalizeDifficulty(value)
}

class DailyEntryService {
    +createEntry(entry)
    +listEntries(filters)
    +syncEntriesFromTasks(userId, date)
    +deleteEntry(entryId)
}

class BestHeadClassifier {
    +predict(waveform)
    +extractFeatures(waveform)
    +loadCheckpoint(path)
}

class TranscriptionService {
    +transcribe(waveform)
    +extractText(result)
    +loadPipeline()
}

class TextStressService {
    +predictText(transcript)
    +loadArtifact()
    +trainFromDataset()
    +keywordFallback(text)
}

class BackendDatabase {
    +initialize()
    +migrate()
    +connect()
}

AppRouter --> AuthController
AppRouter --> TaskController
AppRouter --> StressAssessmentController
AppRouter --> DashboardController
AppRouter --> AnalyticsController
AppRouter --> ProfileController

AuthController --> AuthRepository
TaskController --> TaskRepository
TaskController --> DailyPlanController
StressAssessmentController --> ApiService
StressAssessmentController --> StressRepository
StressAssessmentController --> DailyPlanController
DashboardController --> ApiService
DashboardController --> DailyPlanController
AnalyticsController --> DailyPlanController
ProfileController --> FeedbackRepository

TaskRepository --> ApiService
TaskRepository --> LocalDbService
StressRepository --> ApiService
StressRepository --> LocalDbService
FeedbackRepository --> ApiService
FeedbackRepository --> LocalDbService
DailyPlanRepository --> ApiService
DailyPlanRepository --> LocalDbService
AuthRepository --> ApiService
AuthRepository --> TokenStorage
SyncService --> TaskRepository
SyncService --> StressRepository
SyncService --> FeedbackRepository
SyncService --> DailyPlanRepository
SyncService --> LocalDbService

TaskController --> TaskModel
StressAssessmentController --> StressLogModel
StressAssessmentController --> SurveyModel
DailyPlanController --> DailyMetric

FastAPIApp --> AuthService
FastAPIApp --> TaskService
FastAPIApp --> DashboardService
FastAPIApp --> DailyEntryService
FastAPIApp --> BackendDatabase
DashboardService --> DailyEntryService
DashboardService --> BackendDatabase
TaskService --> BackendDatabase
ApiService ..> FastAPIApp : HTTP
FastAPIApp ..> BestHeadClassifier : inference
FastAPIApp ..> TranscriptionService : inference
FastAPIApp ..> TextStressService : inference
```

Class diagram notes:

- Controllers coordinate screens and repositories using `SafeNotifier`.
- Repositories choose between local SQLite and backend API depending on connectivity and sync state.
- Backend services own business rules and database access, while routers only validate input and delegate.
- AI services are backend singletons or lazy services, not Flutter components.

#### 4.2.3.3 Activity Diagram of the System

```mermaid
flowchart TD
    Start([App launch]) --> Splash[Splash screen]
    Splash --> Onboarding[Onboarding slides]
    Onboarding --> Welcome[Welcome screen]
    Welcome --> AuthChoice{Authenticated?}
    AuthChoice -->|No| Login[Sign in or register]
    Login --> BackendAuth{Backend auth success?}
    BackendAuth -->|No| Login
    BackendAuth -->|Yes| Shell[Main shell with drawer]
    AuthChoice -->|Cached session| Restore[Restore session from secure storage]
    Restore --> Shell

    Shell --> Selection{User selects section}

    Selection -->|Voice Analysis| Gate{Disclaimer accepted?}
    Gate -->|No| Guidelines[Show guidelines and cancel]
    Guidelines --> Shell
    Gate -->|Yes| Record[Record natural speech]
    Record --> Submit[Upload audio]
    Submit --> Predict[Backend predicts voice stress transcribes text]
    Predict --> SaveVoice[Save stress log and mark daily stress]
    SaveVoice --> VoiceResult[Show voice result transcript and text result]
    VoiceResult --> Shell

    Selection -->|PSS-4| Survey[Answer four questions]
    Survey --> Score[Calculate question specific score and percentage]
    Score --> SurveyResult[Mark questionnaire done and show result]
    SurveyResult --> Shell

    Selection -->|Task Manager| TaskChoice{Task action}
    TaskChoice -->|Create or edit| SaveTask[Save task locally and queue sync]
    TaskChoice -->|Open timer| TimerChoice{Timer action}
    TimerChoice -->|Start or pause| SaveTimer[Persist timer state locally]
    TimerChoice -->|Stop| CompleteChoice{Complete task?}
    CompleteChoice -->|Yes| CompleteTask[Mark completed log time refresh dashboard]
    CompleteChoice -->|No| KeepPending[Keep pending and log time]
    SaveTask --> Shell
    SaveTimer --> Shell
    CompleteTask --> Shell
    KeepPending --> Shell

    Selection -->|Daily Plan| PlanTasks[List previous and today pending tasks]
    PlanTasks --> SavePlan[Save selected task IDs]
    SavePlan --> Shell

    Selection -->|Dashboard| RefreshData[Load status productivity and weekly history]
    RefreshData --> Shell

    Selection -->|Analytics or History| Trends[Show weekly monthly and day wise trends]
    Trends --> Shell

    Selection -->|Settings or Feedback| Support[Submit feedback or update theme and legal view]
    Support --> Shell

    Shell --> Connectivity{Backend reachable?}
    Connectivity -->|No| LocalMode[Use local SQLite and outbox]
    LocalMode --> Shell
    Connectivity -->|Yes| Sync[Push outbox then pull remote changes]
    Sync --> Shell
```

Activity diagram notes:

- Login and register require backend access. Restore session can use cached user data when the network is unavailable.
- PSS-4 never creates a stress log and never contributes to the productivity formula.
- Saving a task or timer state writes locally before any network operation.
- Voice prediction is the main activity that requires backend availability.

#### 4.2.3.4 Sequence Diagram of the System

```mermaid
sequenceDiagram
    autonumber
    actor User
    participant VoiceView as VoiceRecordingView
    participant StressController as StressAssessmentController
    participant Api as ApiService
    participant Router as FastAPI predict-stress
    participant Audio as AudioProcessor
    participant Hubert as BestHeadClassifier
    participant Whisper as TranscriptionService
    participant Text as TextStressService
    participant Local as LocalDbService
    participant Plan as DailyPlanController

    rect rgb(240, 248, 255)
    Note over User, Plan: Voice stress and text stress sequence
    User->>VoiceView: Accept disclaimer and record speech
    VoiceView->>StressController: startRecording()
    StressController->>StressController: Check permission and start timer
    User->>VoiceView: Stop recording
    VoiceView->>StressController: stopRecording()
    StressController->>Api: predictStress(filePath)
    Api->>Router: POST /predict-stress multipart upload
    Router->>Audio: process_audio_bytes(bytes)
    Audio-->>Router: 16 kHz mono waveform
    Router->>Hubert: predict(waveform)
    Hubert-->>Router: voice label and confidence
    Router->>Whisper: transcribe(waveform)
    Whisper-->>Router: transcript or empty text
    Router->>Text: predictText(transcript)
    Text-->>Router: text label confidence and model name
    Router-->>Api: StressPredictionResponse
    Api-->>StressController: Parsed prediction response
    StressController->>Local: Save stress log with transcript and text fields
    StressController->>Plan: markStressChecked(label, confidence, recordedAt)
    StressController-->>VoiceView: Voice text and result state
    VoiceView-->>User: Show voice result transcript and text result
    end

    rect rgb(245, 255, 245)
    Note over User, Local: Task timer and sync sequence
    User->>VoiceView: Open Task Manager and select task
    VoiceView->>StressController: Navigate to TaskDetailView
    User->>VoiceView: Start pause or stop timer
    VoiceView->>StressController: Update TaskController timer state
    StressController->>Local: Save task with sync_status pending
    StressController->>Local: Enqueue outbox upsert payload
    Note over Local: SyncService runs when backend is reachable
    Local->>Api: createTask(task payload)
    Api->>Router: POST /tasks
    Router-->>Api: Saved task response
    Api-->>Local: Mark outbox row synced
    Local->>Api: getTasks(since)
    Api->>Router: GET /tasks?since=timestamp
    Router-->>Api: Remote task list
    Api-->>Local: Replace local task rows and update sync_state
    end
```

Sequence diagram notes:

- Transcription and text stress failures are non blocking. Voice prediction remains the primary result.
- The active Flutter local first path pushes timer state through the task upsert endpoint. The dedicated timer endpoint also exists on the backend.
- Remote pull treats a reachable backend as the source of truth, including an empty task list.

#### 4.2.3.5 Component Diagram of the System

```mermaid
flowchart TB
    subgraph Mobile[Mobile Device Android or iOS]
        UI[Presentation Views and Widgets]
        Router[AppRouter and Navigation Drawer]
        Controllers[Controllers with SafeNotifier]
        Models[Models and Utility Formula]
        Repositories[Local First Repositories]
        Services[ApiService TokenStorage SyncService]
        LocalDB[(Flutter Local SQLite)]
        Secure[(Flutter Secure Storage)]
        Prefs[(SharedPreferences)]
    end

    subgraph Backend[Python FastAPI Backend]
        Health[GET / health endpoint]
        AuthRouter[Auth Router]
        TaskRouter[Task Router]
        StressRouter[Stress Router]
        StressLogsRouter[Stress Logs Router]
        FeedbackRouter[Feedback Router]
        DashboardRouter[Dashboard Router]
        DailyEntriesRouter[Daily Entries Router]
        DailyPlansRouter[Daily Plans Router]
        BServices[Routers Services and Pydantic Schemas]
        DB[(Backend SQLite)]
    end

    subgraph AI[AI Components]
        Hubert[(HuBERT Base Classification Head)]
        Whisper[(Whisper tiny.en)]
        TextStress[(TF-IDF Logistic Regression or Keyword Fallback)]
    end

    UI --> Router
    Router --> Controllers
    Controllers --> Models
    Controllers --> Repositories
    Repositories --> Services
    Repositories --> LocalDB
    Services --> Secure
    Services --> Prefs

    Services -->|HTTP and JWT| Health
    Services -->|HTTP and JWT| AuthRouter
    Services -->|HTTP and JWT| TaskRouter
    Services -->|HTTP and JWT| StressRouter
    Services -->|HTTP and JWT| StressLogsRouter
    Services -->|HTTP and JWT| FeedbackRouter
    Services -->|HTTP and JWT| DashboardRouter
    Services -->|HTTP and JWT| DailyPlansRouter

    AuthRouter --> BServices
    TaskRouter --> BServices
    StressRouter --> BServices
    StressLogsRouter --> BServices
    FeedbackRouter --> BServices
    DashboardRouter --> BServices
    DailyEntriesRouter --> BServices
    DailyPlansRouter --> BServices
    BServices --> DB

    StressRouter --> Hubert
    StressRouter --> Whisper
    Whisper --> TextStress
```

Component responsibilities:

| Component | Responsibility |
|---|---|
| Presentation Views and Widgets | Render onboarding, dashboard, voice analysis, PSS-4, tasks, analytics, history, profile, and settings screens |
| AppRouter and Navigation Drawer | Map routes, enforce authentication guards, and switch main shell sections |
| Controllers | Hold UI state, coordinate workflows, and emit safe notifications |
| Local First Repositories | Read local data, perform background sync, and manage queue state |
| ApiService | Manage headers, bearer tokens, refresh retry, network errors, and endpoint wrappers |
| LocalDbService | Maintain local SQLite schema and outbox helpers |
| SyncService | Trigger ordered push and pull synchronization |
| FastAPI Routers | Validate requests and expose REST endpoints |
| Backend Services | Implement authentication, task CRUD, stress logs, feedback, daily plans, daily entries, and dashboard logic |
| HuBERT Base | Produce voice stress label and confidence |
| Whisper | Produce transcript from the same waveform |
| Text Stress Service | Produce a separate text stress result or keyword fallback |
| Backend SQLite | Store canonical user scoped records |

### 4.3 Chapter Summary

This chapter defined the software process model and system design for CogniVoice. Agile-Scrum was selected as the process model because it supports iterative refinement, continuous verification, and incremental delivery of a system with mobile, backend, database, and AI components. Its benefits include early risk detection, traceable phase evidence, and flexibility for AI model changes. Its limitations include documentation drift, scope creep, limited formal Scrum artifacts, and added integration cost from repeated refinement.

The system design uses a layered architecture with a Flutter presentation layer, controllers, local first repositories and services, a FastAPI backend, backend services, and two SQLite databases. The methodology covers input acquisition, preparation, AI inference, survey scoring, productivity calculation, persistence, synchronization, and visualization. The ERD identified the backend and mobile local entities and their logical relationships. The UML diagrams described the main use cases, classes, activities, sequences, and components of the system.

The design keeps stress and productivity independent. Voice stress, text stress, and PSS-4 produce separate results. Productivity is calculated only from daily task entries using difficulty adjusted completion and time efficiency. Local SQLite and the sync outbox support offline use, while voice prediction remains online only. This design provides a traceable basis for implementation, testing, and final evaluation of CogniVoice.

# CogniVoice: Flutter Frontend Implementation Plan

## 1. Executive Summary & Document Review

- **Project Title**: CogniVoice: An AI-Based Cognitive Stress and Productivity Prediction System
- **Authors**: Unabia Sahar (Cosc232101011) & Rabia Mushtaq (Cosc232101037)
- **Institution**: Institute of Computer Science, Khwaja Fareed University of Engineering & Information Technology (KFUEIT), Rahim Yar Khan (2026)
- **Supervisor**: Mam Humaira Anwer
- **Core Domain**: Edge-AI Cognitive Health, Paralinguistic Vocal Biomarkers, and Productivity Analytics
- **Primary Objectives**:
  - Solve input fatigue and lack of physiological awareness in traditional task management tools (Todoist, Intervals, Trello).
  - Protect user biometric privacy by eliminating cloud inference (avoiding cloud APIs like Hume AI, Azure Cognitive) through local Edge-AI processing and immediate raw audio deletion.
  - Eliminate the need for expensive wearable hardware (Apple Watch, Oura Ring) by relying on mobile microphone paralinguistic voice biomarkers (Jitter, Shimmer, Pitch variability, MFCCs, micro-tremors).
  - Triangulate objective voice stress features with subjective psychometric validation (PSS-4 Perceived Stress Scale) and objective task velocity.
  - Predict cognitive productivity state mapped along the Yerkes-Dodson Law (Under-arousal / Boredom, Optimal Flow State, and Over-arousal / Distress / Burnout).
  - Provide real-time active alerts, personalized coping recommendations, and longitudinal stress history tracking.
- **Documents Analyzed**:
  - `project-docs/CogniVoice_FYP_Documentation.docx`: Full thesis documentation (809 paragraphs, Chapters 1 to 4) including 15 Functional Requirements (FR-01 to FR-15), 4 Non-Functional Requirements (NFR-01 to NFR-04), Methodology Architecture Diagram (Fig 4.1), Entity Relationship Diagram (Fig 4.2), Use Case Diagram (Fig 4.3), Class Diagram (Fig 4.4), Activity Diagram (Fig 4.5), and Sequence Diagram (Fig 4.6).

---

## 2. System Architecture & Data Flow

### Architecture Blueprint (Mermaid Diagram)

```mermaid
graph TD
    subgraph UI ["Presentation Layer (Flutter 3.x UI)"]
        A1["Splash & Onboarding Carousel"]
        A2["Auth: Login, Register, Forgot Password"]
        A3["Main Shell: Bottom Navigation Bar"]
        A4["Dashboard: Cognitive Index & Quick Actions"]
        A5["Voice Lab: Mic Waveform & Feature Extraction"]
        A6["PSS-4 Psychometric Survey Screen"]
        A7["Task Manager & Focus Timer (Velocity Tracker)"]
        A8["Analytics: Yerkes-Dodson Curve & Stress History"]
        A9["Profile, Feedback & App Settings"]
    end

    subgraph Controllers ["State Management Layer (Provider / ChangeNotifier)"]
        B1["AuthController"]
        B2["StressAssessmentController"]
        B3["TaskTimerController"]
        B4["AnalyticsController"]
        B5["ThemeFeedbackController"]
    end

    subgraph Domain ["Domain Logic & Inference Simulation"]
        C1["Acoustic Feature Extractor Engine (Jitter, Shimmer, Pitch, MFCC)"]
        C2["PSS-4 Psychometric Scoring Engine (0-16 scale)"]
        C3["Task Velocity Calculator (Difficulty vs Elapsed Time)"]
        C4["Yerkes-Dodson Heuristic Engine (Stress vs Productivity)"]
        C5["Recommendation Engine (Breathing, Micro-breaks, Alert dispatch)"]
    end

    subgraph Data ["Data & Storage Layer (In-Memory Mock Repositories)"]
        D1["MockUserRepository"]
        D2["MockTaskRepository"]
        D3["MockStressLogRepository"]
        D4["MockProductivityLogRepository"]
        D5["MockFeedbackRepository"]
    end

    UI --> Controllers
    Controllers --> Domain
    Domain --> Data
```

### Triangulation Methodology Sequence

```mermaid
sequenceDiagram
    autonumber
    actor User as Student / Knowledge Worker
    participant UI as Flutter Dashboard / Voice Lab
    participant Audio as Audio Feature Engine
    participant Task as Task Manager & Focus Timer
    participant Inference as Edge-AI & Yerkes-Dodson Engine
    participant DB as Local Database / Repository

    User->>UI: 1. Record voice sample (Mic tap)
    UI->>Audio: Capture audio stream & normalize
    Audio->>Audio: Extract Jitter, Shimmer, Pitch F0, MFCCs
    Audio-->>UI: Display real-time acoustic vector
    Audio->>Audio: Privacy purge: Delete raw audio stream
    
    User->>UI: 2. Complete PSS-4 Questionnaire (4 items)
    UI->>Inference: Forward PSS-4 score + Acoustic vector
    
    User->>Task: 3. Select task & start Focus Timer
    Task->>Task: Track active session & elapsed time
    User->>Task: 4. Complete task (Stop & Submit)
    Task->>Task: Calculate task velocity (Difficulty / Time)
    Task->>Inference: Forward Task Velocity
    
    Inference->>Inference: Correlate stress and velocity (Yerkes-Dodson)
    Inference->>Inference: Determine cognitive state: Flow State vs Burnout
    Inference->>DB: Persist StressLog & ProductivityLog
    Inference-->>UI: Render updated Dashboard, Alert Banner & Curve Marker
```

---

## 3. Comprehensive Screen-by-Screen Catalog

All 15 Functional Requirements (FR-01 to FR-15) from the FYP document are mapped directly to dedicated UI screens:

### Phase A: Authentication & Onboarding (FR-01)
- [ ] **1. Splash Screen**: Animated CogniVoice pulse logo, subtitle "Edge-AI Cognitive Stress & Productivity Guard", privacy-first badge, and automatic authentication state routing.
- [ ] **2. Onboarding Walkthrough**: 3-step illustrated swipeable carousel:
  - Slide 1: "Vocal Biomarkers" (Measure cognitive load non-intrusively via speech harmonics).
  - Slide 2: "100% Privacy-First" (All signal processing stays on device; raw audio is immediately erased).
  - Slide 3: "Yerkes-Dodson Flow State" (Balance stress and velocity to achieve peak focus without burnout).
- [ ] **3. Login Screen**: Email and password input with show/hide toggle, "Remember Me" checkbox, mock social login buttons, validation, and demo pre-fill buttons for quick testing.
- [ ] **4. Registration Screen**: Full name, university/organization email, role selector (Student, Researcher, Professional), password strength indicator, and terms agreement.
- [ ] **5. Forgot Password & OTP Verification Screen**: Email reset request with simulated 60-second OTP countdown and password reset confirmation.

### Phase B: Main Shell & Home Dashboard (FR-08, FR-09, FR-12, FR-15)
- [ ] **6. Main Navigation Shell**: Modern bottom navigation bar with active indicators, haptic feedback, and badges:
  - Tab 1: Dashboard
  - Tab 2: Voice Lab & Stress Check
  - Tab 3: Tasks & Focus Timer
  - Tab 4: Analytics & History
- [ ] **7. Home Dashboard**:
  - Top bar with user greeting, avatar, and quick live theme toggle.
  - Hero Cognitive State Card: Current state (Flow State, Optimal Zone, Mild Arousal, High Stress) with animated glowing aura.
  - Today's Metric Grid (4 interactive cards): Current Stress Level (Low/Mod/High), Task Velocity Score, Focus Minutes, Completed Tasks.
  - Active Alert & Recommendation Banner: Immediate context-sensitive guidance (e.g., "Elevated Shimmer detected: Take a 3-minute 4-7-8 breathing break").
  - Yerkes-Dodson Mini Curve Widget: Visual gauge showing where the user currently sits on the inverted-U curve.
  - Recent Stress Assessments Carousel: Horizontal preview of recent logs.
  - Today's Priority Tasks List: Quick checkbox toggle and shortcut to timer.

### Phase C: Voice Stress Check & Psychometric Lab (FR-02, FR-03, FR-04, FR-05, FR-06, FR-07, FR-08)
- [ ] **8. Stress Assessment Hub Screen**: Segmented toggle to choose between Quick Voice Check, PSS-4 Questionnaire, or Full Combined Assessment.
- [ ] **9. Voice Recording Screen (FR-02, FR-04)**:
  - Large interactive microphone button with breathing pulse animation.
  - Real-time animated audio waveform visualizer.
  - Live recording timer (recommended 5-10 seconds reading prompt).
  - Suggested reading prompt card (neutral phonetically balanced sentence).
  - Privacy indicator banner: "Raw audio stream will be deleted on-device immediately after feature extraction".
- [ ] **10. Acoustic Feature Extraction Visualizer (FR-04, FR-05, FR-06)**:
  - Simulated Edge-AI inference progress bar (<3 seconds per NFR-02).
  - Live extracted vocal parameter cards:
    - Jitter (Pitch perturbation percentage)
    - Shimmer (Amplitude perturbation percentage)
    - Fundamental Frequency F0 (Hz pitch variability)
    - MFCC Feature Vector (13 Mel-frequency cepstral coefficients)
    - Voice-to-Text Transcript Preview (FR-05 sentiment context)
- [ ] **11. PSS-4 Psychometric Questionnaire Screen (FR-03, FR-07)**:
  - Official 4-item Perceived Stress Scale questions (Likert scale 0 to 4: Never, Almost Never, Sometimes, Fairly Often, Very Often).
  - Interactive selection chips with real-time score summation (0 to 16 scale).
  - Scoring interpretation badge: Low (0-5), Moderate (6-10), High (11-16).
- [ ] **12. Assessment Result Sheet / Dialog (FR-08, FR-15)**:
  - Multi-modal predicted stress score (0-100) and category badge (Low, Moderate, High).
  - Prediction confidence level (e.g., 88.4% Confidence).
  - Acoustic vs Survey score breakdown.
  - One-tap button to save log and trigger personalized intervention.

### Phase D: Task Management & Focus Timer (FR-13, FR-14)
- [ ] **13. Task Management Screen (FR-13)**:
  - Filter chips: All, In Progress, Completed, High Priority.
  - Search bar with instant real-time filtering.
  - Task cards displaying title, description, difficulty badge (Low, Medium, High), due date, and elapsed focus time.
  - Swipe to delete with undo snackbar; checkbox to mark completed.
- [ ] **14. Create / Edit Task Modal Sheet (FR-13)**:
  - Form validation: Title, detailed description, difficulty selector (Low, Medium, High), due date picker, estimated focus minutes.
- [ ] **15. Focus Timer Screen (FR-14)**:
  - Large circular countdown / stopwatch timer with start, pause, resume, and stop controls.
  - Selected task header with difficulty level.
  - "Focus Mode Activated" immersive layout.
  - Stop & Submit action: Calculates actual task velocity (Difficulty vs Time elapsed), combines with latest stress score, and updates cognitive state.

### Phase E: Analytics, Yerkes-Dodson Curve & History (FR-10, FR-12)
- [ ] **16. Analytics & Yerkes-Dodson Screen (FR-12)**:
  - Custom Painter interactive Yerkes-Dodson Inverted-U Curve:
    - Zone 1: Under-Arousal (Low Stress, Low Velocity / Inactivity)
    - Zone 2: Optimal Arousal / Flow State (Moderate Arousal, Peak Velocity)
    - Zone 3: Over-Arousal / Distress / Burnout (High Stress, Declining Velocity)
    - Pulsing indicator pin locating user's exact current coordinate.
  - Weekly Stress vs Productivity correlation graph.
  - Cognitive State distribution pie/bar breakdown (% in Flow State, % under high stress).
- [ ] **17. Longitudinal History Screen (FR-10)**:
  - Chronological list of stress logs and productivity logs with date-picker filter.
  - Detailed card expansion showing acoustic metrics, PSS-4 score, and linked task.

### Phase F: Interventions, Feedback & Settings (FR-11, FR-15)
- [ ] **18. Guided Coping & Active Interventions Screen (FR-15)**:
  - Interactive 4-7-8 Breathing Circle with animated expanding/contracting visual and pacing prompts (Inhale 4s, Hold 7s, Exhale 8s).
  - Pomodoro Micro-break recommendation cards.
  - Cognitive reframing & mindfulness micro-tips.
- [ ] **19. User Feedback Submission Screen (FR-11)**:
  - Star rating (1 to 5 stars) for prediction accuracy.
  - Mood alignment selector (Did the prediction match how you feel?).
  - Text area for suggestions or comments.
  - Stored feedback record in local repository with confirmation toast.
- [ ] **20. User Profile & Settings Screen**:
  - User details (Name, email, student ID, avatar, join date).
  - App Preferences: Dark / Light theme toggle, mock inference latency selector, biometric privacy details, reset mock database option.
  - About Dialog: Khwaja Fareed University of Engineering & Information Technology (KFUEIT) project metadata, team members (Unabia Sahar, Rabia Mushtaq), and supervisor (Mam Humaira Anwer).

---

## 4. Data Models & Rich Mock Datasets

Following the project's Entity Relationship Diagram (Fig 4.2) and Class Diagram (Fig 4.4), full Dart 3 models with `copyWith`, `toJson`, and `fromJson` will be implemented:

| Model Name | Key Properties | Mock Count | Authentic Sample Content |
|---|---|---|---|
| `UserModel` | `userId`, `userName`, `email`, `role`, `studentId`, `avatarUrl`, `createdAt` | 3 profiles | Unabia Sahar (`Cosc232101011`), Rabia Mushtaq (`Cosc232101037`), Dr. Ahmed (Supervisor) |
| `TaskModel` | `taskId`, `title`, `description`, `difficulty` (Low/Med/High), `startTime`, `endTime`, `elapsedSeconds`, `status`, `velocityScore` | 10 tasks | "Prepare ML Model Optimization Paper", "Implement Audio Noise Filter", "Complete Chapter 4 UML" |
| `AcousticFeatureModel` | `featureId`, `jitterPercent`, `shimmerPercent`, `pitchF0Hz`, `mfccList`, `energy`, `noiseFloor` | 10 vectors | Jitter: 1.14%, Shimmer: 3.42%, F0: 178 Hz, 13 MFCC coefficients |
| `SurveyModel` | `surveyId`, `q1Score`, `q2Score`, `q3Score`, `q4Score`, `totalScore`, `interpretedLevel`, `timestamp` | 8 surveys | PSS-4 responses with total score 7/16 (Moderate Stress) |
| `StressLogModel` | `stressId`, `stressLabel` (Low, Moderate, High), `confidenceScore`, `jitterVal`, `shimmerVal`, `transcript`, `timestamp`, `taskId` | 12 logs | High Stress (89% conf) during "Final Project Presentation rehearsal" |
| `ProductivityLogModel` | `prodStateId`, `predictedState` (Flow State, Optimal, Under-arousal, Burnout), `velocityScore`, `correlationScore`, `timestamp`, `taskId`, `stressId` | 10 logs | "Flow State" with velocity 8.7 items/hr and stress index 42/100 |
| `RecommendationModel` | `recId`, `title`, `category` (Breathing, Break, Restructure, Mindfulness), `durationMinutes`, `description`, `steps` | 6 interventions | "4-7-8 Deep Breathing Exercise", "5-Minute Cognitive Reset Walk", "Task De-escalation" |
| `FeedbackModel` | `feedId`, `rating`, `description`, `accuracyMatch`, `timestamp` | 5 entries | 5-star rating: "Accurately flagged vocal strain during my mock presentation." |

---

## 5. Design System & Theming Specifications

Guided by `ui-ux-pro-max` and `mobile-design` guidelines:

### Visual Concept
**Neuro-Aesthetic & Cognitive Focus**: A sleek, high-clarity interface designed to reduce cognitive load and visual clutter while feeling like a modern biometric health application.

### Color Tokens
- **Primary / Brand**: `#4F46E5` (Electric Indigo / Neuro Purple)
- **Secondary / Flow Accent**: `#06B6D4` (Cyan Focus)
- **State Colors**:
  - **Optimal Flow / Low Stress**: `#10B981` (Emerald Green)
  - **Moderate Arousal / Warning**: `#F59E0B` (Amber Orange)
  - **Over-Arousal / High Stress**: `#EF4444` (Coral Red)
  - **Under-Arousal / Boredom**: `#64748B` (Cool Slate)
- **Neutral Palettes**:
  - **Dark Mode Background**: `#0F172A` (Slate 950)
  - **Dark Mode Surface & Card**: `#1E293B` (Slate 900 / 800)
  - **Light Mode Background**: `#F8FAFC` (Slate 50)
  - **Light Mode Surface & Card**: `#FFFFFF` (Pure White)
  - **Border Stroke**: `#334155` (Dark) / `#E2E8F0` (Light)

### Typography & Ergonomics
- **Google Fonts**: `Plus Jakarta Sans` or `Inter` with distinct hierarchy (Display, Headline, Title, Body, Label).
- **Touch Targets**: Minimum 48x48dp for all buttons, mic toggles, and chips (thumb zone reachable).
- **Cards & Radiuses**: 16px smooth rounded borders with subtle glassmorphic elevation and 1px borders.
- **Motion**: Micro-animations (150ms-300ms) with smooth ease-in-out curves for recording pulse, timer tick, and tab switching.

---

## 6. Architecture & State Management Strategy

- **Pattern**: Feature-first Clean Architecture with `ChangeNotifier` and `ListenableBuilder` / `Provider`.
- **Modular Repositories**: In-memory repositories with realistic asynchronous delays (`300ms - 500ms`) simulating Edge-AI inference and local SQLite operations.
- **Zero Backend Dependency**: Fully functional offline and in-memory, enabling seamless live demonstration during FYP presentations.

---

## 7. Exact File Roadmap under `lib/`

```
lib/
├── core/
│   ├── constants/
│   │   ├── app_colors.dart            # All brand, semantic, dark/light palette tokens
│   │   ├── app_dimensions.dart        # Paddings, radiuses, touch targets, elevation
│   │   ├── app_strings.dart           # UI labels, PSS-4 questions, prompts, disclosures
│   │   └── app_assets.dart            # Icon references, vectors
│   ├── theme/
│   │   ├── app_theme.dart             # ThemeData builder for Light and Dark modes
│   │   └── text_styles.dart           # Google Fonts typography tokens
│   ├── utils/
│   │   ├── formatters.dart            # Time, date, percentage, velocity formatters
│   │   └── validators.dart            # Form input regex & validation rules
│   └── widgets/
│       ├── custom_button.dart         # Primary, outlined, icon & loading buttons
│       ├── custom_text_field.dart     # Input fields with validation & password toggle
│       ├── app_card.dart              # Elevation & glassmorphic surface cards
│       ├── metric_card.dart           # Dashboard metric display tile
│       ├── status_badge.dart          # Stress/Productivity badge (Low/Mod/High/Flow)
│       ├── empty_state_view.dart      # Clean empty illustration & action
│       └── loading_shimmer.dart       # Skeleton loader widget
│
├── data/
│   ├── models/
│   │   ├── user_model.dart            # User profile data class
│   │   ├── task_model.dart            # Task with difficulty & velocity
│   │   ├── acoustic_feature_model.dart# Jitter, Shimmer, F0, MFCCs
│   │   ├── survey_model.dart          # PSS-4 questionnaire responses
│   │   ├── stress_log_model.dart      # Stress assessment log
│   │   ├── productivity_log_model.dart# Productivity & correlation state
│   │   ├── recommendation_model.dart  # Coping interventions & breathing exercises
│   │   └── feedback_model.dart        # User app & prediction rating
│   ├── mock/
│   │   ├── mock_users.dart            # FYP students and supervisor personas
│   │   ├── mock_tasks.dart            # 10 realistic domain tasks
│   │   ├── mock_stress_data.dart      # Historical stress logs & acoustic vectors
│   │   ├── mock_productivity_data.dart# Productivity logs & Yerkes-Dodson points
│   │   └── mock_recommendations.dart  # 6 verified coping exercises
│   └── repositories/
│       ├── auth_repository.dart       # In-memory authentication repository
│       ├── task_repository.dart       # Task CRUD & velocity tracking repository
│       ├── stress_repository.dart     # Voice analysis & stress logging repository
│       ├── productivity_repository.dart# Yerkes-Dodson & productivity repository
│       └── feedback_repository.dart   # User feedback repository
│
├── features/
│   ├── auth/
│   │   ├── controllers/auth_controller.dart
│   │   ├── views/splash_view.dart
│   │   ├── views/onboarding_view.dart
│   │   ├── views/login_view.dart
│   │   ├── views/register_view.dart
│   │   └── views/forgot_password_view.dart
│   ├── navigation/
│   │   └── views/main_shell_view.dart # 4-tab bottom navigation shell
│   ├── dashboard/
│   │   ├── controllers/dashboard_controller.dart
│   │   ├── views/dashboard_view.dart  # Overview, status card, quick metrics
│   │   └── widgets/cognitive_status_card.dart
│   │   └── widgets/mini_yerkes_widget.dart
│   ├── stress_assessment/
│   │   ├── controllers/stress_assessment_controller.dart
│   │   ├── views/stress_hub_view.dart # Voice Check vs PSS-4 survey selection
│   │   ├── views/voice_recording_view.dart # Mic, waveform, audio privacy notice
│   │   ├── views/pss4_survey_view.dart # 4-item Likert survey
│   │   ├── views/assessment_result_view.dart # Results, confidence, breakdown
│   │   └── widgets/audio_waveform_widget.dart
│   │   └── widgets/acoustic_metrics_grid.dart
│   ├── tasks/
│   │   ├── controllers/task_controller.dart
│   │   ├── views/tasks_view.dart       # Task list with difficulty filters & search
│   │   ├── views/create_task_sheet.dart# Add/edit task form
│   │   └── views/focus_timer_view.dart # Full-screen timer with velocity calculation
│   ├── analytics/
│   │   ├── controllers/analytics_controller.dart
│   │   ├── views/analytics_view.dart  # Deep Yerkes-Dodson curve & history
│   │   ├── views/history_view.dart    # Longitudinal stress/productivity timeline
│   │   └── widgets/yerkes_dodson_painter.dart # Custom canvas curve with user pin
│   ├── interventions/
│   │   ├── views/recommendations_view.dart # Coping library
│   │   └── views/breathing_exercise_view.dart # Animated 4-7-8 breathing circle
│   └── profile/
│       ├── controllers/profile_controller.dart
│       ├── views/profile_view.dart    # User profile & stats
│       ├── views/feedback_view.dart   # Rating & feedback submission
│       └── views/settings_view.dart   # Theme toggle, privacy disclosures, about FYP
│
├── routes/
│   ├── app_routes.dart                # Route string constants
│   └── app_router.dart                # Named routing configuration
│
├── app.dart                           # MaterialApp root with theme & providers
└── main.dart                          # App entry point initializing providers
```

---

## 8. Dependencies to Add in pubspec.yaml

- `google_fonts: ^6.2.1` (Clean typography: Plus Jakarta Sans / Inter)
- `provider: ^6.1.2` (Clean, decoupled state management)
- `intl: ^0.19.0` (Date and time formatting)
- `uuid: ^4.5.1` (Unique ID generation for tasks, logs, feedback)

---

## 9. Approval Gate

> [!IMPORTANT]
> **Please review this implementation plan.**
> If the structure, screens, and design approach match your FYP requirements, reply with **"Approve"** (or click the button below) to autonomously generate the complete Flutter frontend codebase.

# CogniVoice: Project Complete Guide and Viva Preparation Manual

Welcome to the complete project guide for **CogniVoice: An AI-Based Cognitive Stress and Productivity Prediction System**.

This document is written in very simple and easy English. It is prepared specifically for university presentations, teacher demonstrations, and viva examinations. You do not need deep programming knowledge to understand this guide. Every technical concept is explained using simple words, real-world examples, and step-by-step points.

---

## Table of Contents

1. [Project Introduction](#1-project-introduction)
2. [Technologies Used](#2-technologies-used)
3. [Complete Project Structure](#3-complete-project-structure)
4. [Screen-by-Screen Explanation](#4-screen-by-screen-explanation)
5. [Every Button and Its Function](#5-every-button-and-its-function)
6. [Complete Working Flow](#6-complete-working-flow)
7. [Backend and Data Flow](#7-backend-and-data-flow)
8. [Important Code Explanation](#8-important-code-explanation)
9. [Real-Life Usage Example](#9-real-life-usage-example)
10. [Main Features and Their Benefits](#10-main-features-and-their-benefits)
11. [Error Handling and Limitations](#11-error-handling-and-limitations)
12. [Presentation Preparation](#12-presentation-preparation)
13. [Viva Preparation (35 Questions and Answers)](#13-viva-preparation)
14. [Quick Revision Notes](#14-quick-revision-notes)

---

## 1. Project Introduction

### What is this project?
CogniVoice is a mobile application and artificial intelligence (AI) system. It listens to a short voice recording of a person (3 to 8 seconds) and tells whether the person is experiencing **Low Stress**, **Medium Stress**, or **High Stress**. At the same time, it helps the user manage daily tasks, track how fast they finish tasks (task velocity), and provides calming breathing exercises when they feel overloaded.

### What is its main purpose?
The main purpose is to help students, software developers, researchers, and office workers monitor their mental stress and keep their productivity high without burning out.

### Why was this project developed?
During exams, project deadlines, or long working hours, people get stressed without realizing it. Stress changes the muscles around our vocal cords (voice box). This causes tiny tremors and micro-pitch variations in our voice that human ears cannot easily hear, but AI can detect. CogniVoice was built as a Final Year Project (FYP) at Khwaja Fareed University of Engineering and Information Technology (KFUEIT) to detect stress early and protect mental health.

- **University:** Khwaja Fareed University of Engineering and Information Technology (KFUEIT), Rahim Yar Khan
- **Department:** Institute of Computer Science
- **Supervisor:** Mam Humaira Anwer
- **Project Researchers:** Unabia Sahar (Roll No: Cosc232101011) and Rabia Mushtaq (Roll No: Cosc232101037)

### What problem does it solve?
1. **Traditional stress tests are slow:** Old stress tests require filling out long 40-question questionnaires on paper. People rarely do this during busy work.
2. **Wearable sensors are expensive:** Smartwatches or chest bands with heart-rate sensors cost a lot of money and can feel uncomfortable.
3. **Privacy concerns:** People do not want their voice conversations uploaded to public cloud servers.
4. **Disconnection between stress and productivity:** People either track their tasks (using simple To-Do apps) or track their health, but no app connects mental stress with work speed.

### Who can use this project?
- University students preparing for exams or thesis submissions.
- Software engineers and programmers working on tight sprints.
- Remote workers who spend long hours in front of computer screens.
- University professors and researchers tracking cognitive workload.

### What are its main features?
- **AI Voice Stress Prediction:** Accurately classifies voice into Low Stress, Medium Stress, or High Stress using a trained WavLM neural network model.
- **Microphone Audio Recording:** Clean, built-in recording tool with live duration timer, waveform visualizer, and instant upload button.
- **Task Management System:** Full To-Do system backed by an SQLite database where users can add, edit, delete, prioritize (Low, Medium, High), set due dates, and mark tasks complete.
- **Productivity Dashboard:** Displays live statistics of total tasks, completed tasks, pending tasks, and completion rate percentage.
- **Inverted-U Yerkes-Dodson Analytics:** Visual curve showing whether a user is under-aroused (bored), in an optimal Flow State (productive), or over-stressed (burnout).
- **Coping Interventions:** Guided 4-7-8 breathing exercise that visually expands and contracts to calm down elevated stress.
- **100% Privacy Protection:** Raw audio buffers are processed safely and deleted immediately after feature calculation.

---

## 2. Technologies Used

In this project, several modern and professional technologies work together. Here is an easy explanation of each technology:

### 1. Flutter
- **What is it?** Flutter is an open-source user interface (UI) toolkit made by Google.
- **Why is it used?** It allows us to write code once in the Dart language and run it smoothly on Android, iOS, Windows, and the Web.
- **Where is it used?** It powers the entire mobile frontend application (all screens, buttons, animations, and dialogs).
- **Role:** It renders all visible screens, captures user touches, records audio, and communicates with the backend.

### 2. Dart (Version 3)
- **What is it?** Dart is the programming language created by Google that powers Flutter.
- **Why is it used?** It is fast, type-safe (catches errors before running), and has excellent support for asynchronous operations (like waiting for network responses).
- **Where is it used?** All files inside the `lib/` directory are written in Dart (`.dart` extension).
- **Role:** It controls app logic, state management, data models, and screen transitions.

### 3. Python (Version 3.13)
- **What is it?** Python is a high-level, human-readable programming language widely used in Artificial Intelligence and Data Science.
- **Why is it used?** All state-of-the-art machine learning libraries (such as PyTorch and Hugging Face Transformers) are built for Python.
- **Where is it used?** It runs the entire backend server in the `backend/` directory.
- **Role:** It receives recorded voice files from Flutter, cleans the audio, extracts acoustic features, runs the AI model, and manages the database.

### 4. FastAPI
- **What is it?** FastAPI is a modern, high-performance web framework for Python to build REST APIs.
- **Why is it used?** It is extremely fast, automatically validates incoming data using Pydantic, generates interactive API documentation, and handles asynchronous network requests.
- **Where is it used?** In `backend/main.py` and the `backend/routers/` folder.
- **Role:** It acts as the bridge between Flutter and Python, providing endpoints like `POST /predict-stress` and `GET /tasks`.

### 5. SQLite Database
- **What is it?** SQLite is a lightweight, serverless relational database engine.
- **Why is it used?** It stores data in a single local file (`cognivoice.db`). It does not require installing heavy database servers like MySQL or Oracle.
- **Where is it used?** In `backend/database.py` and `backend/cognivoice.db`.
- **Role:** It permanently stores all tasks, task titles, descriptions, priorities, due dates, completion statuses, and elapsed focus seconds.

### 6. PyTorch & Trained WavLM Neural Network Model
- **What is it?** PyTorch is an open-source machine learning framework created by Meta (Facebook). WavLM is a deep neural network created by Microsoft for speech understanding.
- **Why is it used?** To understand vocal acoustics and classify stress from human speech.
- **Where is it used?** In `wavlm-base/best_head.pk` and `backend/services/stress_model.py`.
- **Role:** It takes 768 acoustic voice features and passes them through a Layer Normalization and Linear neural layer to output the exact stress category (Low, Medium, or High) and confidence score.

### 7. Provider (Flutter Package)
- **What is it?** A state management package for Flutter recommended by Google.
- **Why is it used?** When data changes (for example, when a new task is added or an audio is predicted), Provider notifies the screens so they automatically update without restarting the app.
- **Where is it used?** In `lib/main.dart` and all controllers in `lib/features/*/controllers/`.
- **Role:** Manages application state and keeps UI screens synchronized with data repositories.

### 8. Record & Path Provider (Flutter Packages)
- **What is it?** Audio recording and device storage packages for Flutter.
- **Why is it used?** To capture high-quality microphone audio on physical Android devices and emulators.
- **Where is it used?** In `lib/features/stress_assessment/controllers/stress_assessment_controller.dart`.
- **Role:** Requests microphone permissions, starts recording, saves the temporary `.m4a` or `.wav` file, and tracks recording seconds.

### 9. Http (Flutter Package)
- **What is it?** A networking library for Flutter.
- **Why is it used?** To send HTTP requests (GET, POST, PUT, DELETE, PATCH) and multipart file uploads to the FastAPI backend.
- **Where is it used?** In `lib/data/services/api_service.dart`.
- **Role:** Transmits tasks data and recorded audio files from the phone to the backend and brings back results.

### 10. SciPy, Soundfile, and NumPy (Python Libraries)
- **What is it?** Scientific computing and audio processing libraries in Python.
- **Why is it used?** Incoming audio files may have different sample rates or stereo channels.
- **Where is it used?** In `backend/services/audio_processor.py`.
- **Role:** Resamples incoming audio to exactly 16,000 Hz, converts multi-channel audio to mono, validates minimum duration, and normalizes audio volume.

### 11. Android Gradle & Kotlin
- **What is it?** The native build system and programming language for Android.
- **Why is it used?** To compile Dart and Flutter code into a runnable Android `.apk` package.
- **Where is it used?** Inside the `android/` directory (`android/app/build.gradle.kts`, `android/gradle.properties`, and `android/app/src/main/kotlin/.../MainActivity.kt`).
- **Role:** Sets permissions (microphone, internet), configures compilation flags, and launches the app on Android phones.

---

## 3. Complete Project Structure

Here is how the project files and folders are organized, and what each part does:

```
cognivoice/
├── android/                         # Native Android configuration & build files
│   ├── app/
│   │   ├── build.gradle.kts         # App-level build rules & SDK versions (min 21, target 34)
│   │   └── src/main/
│   │       ├── AndroidManifest.xml  # Android permissions (RECORD_AUDIO, INTERNET)
│   │       └── kotlin/.../MainActivity.kt # Android entry point
│   └── gradle.properties            # Build properties (kotlin.incremental=false)
├── backend/                         # Python FastAPI Backend
│   ├── cognivoice.db                # SQLite database storing tasks permanently
│   ├── config.py                    # Server configuration (Host 0.0.0.0, Port 8000, model paths)
│   ├── database.py                  # SQLite connection and automatic table creation
│   ├── main.py                      # FastAPI server setup, CORS, and startup preloading
│   ├── requirements.txt             # Python package dependencies
│   ├── models/                      # Pydantic data schemas
│   │   ├── dashboard_schemas.py     # Data structure for dashboard statistics
│   │   ├── stress_schemas.py        # Data structure for stress prediction request/response
│   │   └── task_schemas.py          # Data structure for task CRUD operations
│   ├── routers/                     # REST API route endpoints
│   │   ├── dashboard.py             # GET /dashboard
│   │   ├── stress.py                # POST /predict-stress
│   │   └── tasks.py                 # POST, GET, PUT, DELETE, PATCH /tasks
│   └── services/                    # Business logic and AI services
│       ├── audio_processor.py       # Audio validation, decoding, mono conversion, 16kHz resampling
│       ├── dashboard_service.py     # SQLite stats computation and user formula placeholder
│       ├── stress_model.py          # Real WavLM best_head AI inference engine
│       └── task_service.py          # SQLite CRUD query operations
├── lib/                             # Flutter Frontend (Dart code)
│   ├── app.dart                     # MaterialApp widget, theme provider, and route configuration
│   ├── main.dart                    # App starting function main() and MultiProvider registration
│   ├── core/                        # Shared styles, constants, and reusable widgets
│   │   ├── constants/               # Colors, dimensions, strings, API URLs
│   │   ├── theme/                   # Light and Dark theme configurations
│   │   ├── utils/                   # Text formatters and input validators
│   │   └── widgets/                 # Reusable buttons, cards, text fields, badges
│   ├── data/                        # Repositories, models, and network services
│   │   ├── mock/                    # Offline sample data for zero-crash fallback
│   │   ├── models/                  # Dart models (task, stress log, user, recommendation)
│   │   ├── repositories/            # Data repositories for tasks, auth, stress, and productivity
│   │   └── services/api_service.dart # HTTP client communicating with FastAPI
│   ├── features/                    # Feature modules (Views, Controllers, Widgets)
│   │   ├── analytics/               # Yerkes-Dodson inverted-U curve and history timeline
│   │   ├── auth/                    # Splash, Onboarding, Login, Register, Forgot Password
│   │   ├── dashboard/               # Main overview, cognitive status card, productivity metrics
│   │   ├── interventions/           # 4-7-8 breathing exercise and coping recommendations
│   │   ├── navigation/              # Bottom navigation bar (MainShellView)
│   │   ├── profile/                 # Researcher profile, feedback form, settings & privacy
│   │   ├── stress_assessment/       # Voice recording, PSS-4 survey, AI results
│   │   └── tasks/                   # Task list, create/edit sheet, focus stopwatch timer
│   └── routes/                      # Route names and page transitions
│       ├── app_router.dart          # Route generator switch-case
│       └── app_routes.dart          # String route constants
├── project-docs/                    # Official documentation from University
├── wavlm-base/                      # Trained AI Model Directory
│   └── best_head.pk                 # PyTorch model checkpoint (WavLM classification head)
├── pubspec.yaml                     # Flutter package dependencies and assets list
├── README.md                        # Project documentation and quick start guide
└── AGENTS.md                        # Development memory and project progress log
```

### How the frontend and backend are connected
1. The Flutter frontend runs on the user's mobile phone or computer.
2. The Python FastAPI backend runs on `http://localhost:8000` (or `http://10.0.2.2:8000` for Android emulators).
3. Whenever a user creates a task, records voice, or loads the dashboard, the Flutter `ApiService` sends a clean HTTP REST request to FastAPI.
4. FastAPI validates the request, executes the database query or runs the PyTorch AI model, and returns a JSON response.
5. If the backend is temporarily offline, the Flutter app automatically falls back to local data so the app never freezes or crashes.

---

## 4. Screen-by-Screen Explanation

The CogniVoice application contains 21 distinct screens and modal sheets. Here is what every screen does:

### 1. Splash Screen (`SplashView`)
- **Controlling File:** `lib/features/auth/views/splash_view.dart`
- **Purpose:** Gives a professional, beautiful first impression when the application launches.
- **What is displayed:** The glowing CogniVoice acoustic emblem logo with a smooth pulsating animation, the app title, the subtitle "Acoustic Stress & Productivity Intelligence", and a linear loading progress bar.
- **User Actions:** No button clicks are required. After 2.4 seconds, it automatically transitions to the Main Navigation Shell.

### 2. Onboarding Screen (`OnboardingView`)
- **Controlling File:** `lib/features/auth/views/onboarding_view.dart`
- **Purpose:** Introduces new users to the core scientific principles of the project.
- **What is displayed:** Three interactive slides:
  1. *Slide 1:* Vocal Stress Biomarkers (pitch, shimmer, speech harmonics).
  2. *Slide 2:* 100% Privacy-First Architecture (zero cloud voice streaming).
  3. *Slide 3:* Yerkes-Dodson Flow State (balancing stress and task speed).
- **User Actions:** Swipe between slides, tap "Next" to advance, tap "Skip" to jump directly to login, or tap "Get Started" on the last slide.

### 3. Login Screen (`LoginView`)
- **Controlling File:** `lib/features/auth/views/login_view.dart`
- **Purpose:** Allows registered researchers and students to sign into their account.
- **What is displayed:** Email input field, password input field, "Remember me" checkbox, "Forgot Password?" button, "Sign In" button, and quick-fill demo profile chips for Unabia (Lead), Rabia (Co-Lead), and Supervisor Mam Humaira Anwer.
- **User Actions:** Type credentials, tap a quick-fill chip for rapid demonstration, tap "Sign In" to authenticate, tap "Forgot Password?" to reset, or tap "Register Here" to create a new profile.

### 4. Register Screen (`RegisterView`)
- **Controlling File:** `lib/features/auth/views/register_view.dart`
- **Purpose:** Registers a new researcher or student with their academic details.
- **What is displayed:** Input fields for Full Name, Student/Employee ID, Institutional Email (`@kfueit.edu.pk`), User Role dropdown, Password, and Biometric Privacy Consent checkbox.
- **User Actions:** Enter personal information, choose role (Student, Faculty, Ergonomics Researcher, Knowledge Worker), check privacy consent, and tap "Register Account".

### 5. Forgot Password Screen (`ForgotPasswordView`)
- **Controlling File:** `lib/features/auth/views/forgot_password_view.dart`
- **Purpose:** Helps users recover their account if they forget their password.
- **What is displayed:** Institutional email input field, "Send OTP" button, 60-second countdown timer, OTP code input box, and "Verify & Reset Password" button.
- **User Actions:** Enter email, tap "Send OTP", enter the verification code (demo code: `7392`), and tap "Verify" to reset credentials.

### 6. Main Navigation Shell (`MainShellView`)
- **Controlling File:** `lib/features/navigation/views/main_shell_view.dart`
- **Purpose:** The master container holding the five main sections of the app with an active bottom navigation bar.
- **What is displayed:** Five navigation items:
  1. Dashboard
  2. Voice Lab
  3. Tasks
  4. Yerkes Curve (Analytics)
  5. Profile
- **User Actions:** Tap any tab icon to switch between sections smoothly without losing screen state.

### 7. Dashboard Screen (`DashboardView`)
- **Controlling File:** `lib/features/dashboard/views/dashboard_view.dart`
- **Purpose:** The central command center showing an overall summary of stress, productivity, tasks, and system status.
- **What is displayed:**
  - Header with user avatar, name, academic role, backend live/offline indicator pill, refresh button, and settings button.
  - Hero Cognitive Status Card showing current mental state (e.g., Optimal Flow State), current stress label, and a "Check Now" button.
  - Productivity & Task Metrics Card with total tasks, completed tasks, pending tasks, completion percentage progress bar, and the official status banner showing: `Productivity Label: Formula Pending (Awaiting User Formula)`.
  - 2x2 Metric Tiles: Stress Index (0-100), Task Velocity (tasks/hr), Focus Time (minutes), and Tasks Completed.
  - Active Health Alert banner with quick intervention button ("Practice").
  - Mini Yerkes-Dodson curve preview.
  - Recent Biometric Checks carousel showing past voice assessments with Jitter, Shimmer, and confidence scores.
- **User Actions:** Tap "Check Now" to test voice, tap "All Tasks" to view task list, tap "Refresh" to pull new SQLite statistics, tap metric cards to drill down into details, or pull down to refresh.

### 8. Biometric Stress Assessment Hub (`StressHubView`)
- **Controlling File:** `lib/features/stress_assessment/views/stress_hub_view.dart`
- **Purpose:** Lets the user choose how they want to measure their stress.
- **What is displayed:** Three selectable protocol cards:
  1. *Triangulated Check (Recommended):* Combines 8-second voice paralinguistics with the PSS-4 psychometric questionnaire for 94% accuracy.
  2. *Quick Voice Check:* Fast 8-second speech analysis.
  3. *PSS-4 Psychometric Survey:* 4-question psychological evaluation.
  - Privacy and Ethics information box.
  - "Begin Assessment Protocol" button.
- **User Actions:** Tap any protocol card to select it, then tap "Begin Assessment Protocol" to proceed.

### 9. WavLM AI Voice Recording Screen (`VoiceRecordingView`)
- **Controlling File:** `lib/features/stress_assessment/views/voice_recording_view.dart`
- **Purpose:** The core AI voice laboratory where human speech is recorded and evaluated by the WavLM neural network.
- **What is displayed:**
  - Standardized reading prompt: *"The early morning sunlight filtered gently across the quiet university library desk."*
  - Live animated audio waveform visualizer.
  - Dynamic status indicator with duration timer (e.g., `Recording: 00:04 / 00:10`).
  - Giant glowing central microphone button.
  - Three explicit action buttons: "Start Recording", "Stop Recording", and "Submit Audio".
  - AI Stress Prediction Result Card (appears after submission) displaying the real predicted label (Low Stress, Medium Stress, or High Stress) and model confidence percentage.
  - Acoustic Metrics Grid showing Jitter percentage, Shimmer percentage, Pitch Fundamental (F0), and Harmonic-to-Noise Ratio (HNR).
  - "Continue" or "Finalize Report" button.
- **User Actions:** Tap "Start Recording", speak the prompt, tap "Stop Recording", tap "Submit Audio" to send to FastAPI, inspect the real AI prediction, and tap "Continue" to view the full report.

### 10. PSS-4 Psychometric Survey Screen (`Pss4SurveyView`)
- **Controlling File:** `lib/features/stress_assessment/views/pss4_survey_view.dart`
- **Purpose:** Measures psychological stress over the past 24 hours using Cohen's clinically validated 4-item Perceived Stress Scale.
- **What is displayed:** Running score indicator (e.g., `8/16 - Moderate`), and 4 question cards with 5 choice chips each (Never [0], Almost Never [1], Sometimes [2], Fairly Often [3], Very Often [4]).
- **User Actions:** Tap choice chips for each question and tap "Calculate Multi-Modal Stress Score" to combine voice and survey data.

### 11. Assessment Result Screen (`AssessmentResultView`)
- **Controlling File:** `lib/features/stress_assessment/views/assessment_result_view.dart`
- **Purpose:** Shows a comprehensive medical and scientific breakdown of the test results.
- **What is displayed:** Large glowing score circle with classification badge and confidence percentage, Data Triangulation Summary table (Jitter, Shimmer, Pitch F0, PSS-4 score), personalized coping recommendations, "Practice 4-7-8 Breathing Reset" button, and "Return to Dashboard" button.
- **User Actions:** Read the evaluation, tap "Practice 4-7-8 Breathing Reset", or tap "Return to Dashboard".

### 12. Tasks Management Screen (`TasksView`)
- **Controlling File:** `lib/features/tasks/views/tasks_view.dart`
- **Purpose:** Manages the user's workload, which directly influences cognitive load.
- **What is displayed:**
  - App bar with sync button and add task button.
  - Three status tabs: "All", "Pending", and "Completed" with item counts.
  - Real-time search bar.
  - Horizontal Priority filter chips: "All", "Low", "Medium", "High".
  - Task cards displaying completion checkbox, title, description, due date/time, priority badge, and a "Focus" stopwatch launcher button.
  - Three-dot popup menu on each card with options to Toggle Status, Edit Task, or Delete Task.
  - Floating action button ("New Task").
- **User Actions:** Search tasks, filter by priority, check/uncheck tasks to mark complete, edit or delete tasks, open the Focus stopwatch, or tap "New Task" to create one.

### 13. Create & Edit Task Modal Sheet (`CreateTaskSheet`)
- **Controlling File:** `lib/features/tasks/views/create_task_sheet.dart`
- **Purpose:** Bottom popup form to create a new task or update an existing one in the SQLite database.
- **What is displayed:** Title text field, description text field, Priority selector chips (Low, Medium, High), Due Date & Time selector tile, and "Save Task" / "Update Task" button.
- **User Actions:** Type title and notes, select priority level, pick due date and time from system pickers, and tap "Save Task".

### 14. Focus Stopwatch & Velocity Timer (`FocusTimerView`)
- **Controlling File:** `lib/features/tasks/views/focus_timer_view.dart`
- **Purpose:** Tracks how long a user focuses on a specific task and computes their task velocity.
- **What is displayed:** Active task title, difficulty weight, large glowing circular digital stopwatch (`00:00`), "Start Focus" / "Pause Timer" button, and "Stop & Submit Velocity Score" button.
- **User Actions:** Tap "Start Focus" to begin working, tap "Pause Timer" to take a break, and tap "Stop & Submit" when finished to record session speed and plot on the Yerkes-Dodson curve.

### 15. Yerkes-Dodson Analytics Screen (`AnalyticsView`)
- **Controlling File:** `lib/features/analytics/views/analytics_view.dart`
- **Purpose:** Visualizes psychological performance based on the famous Yerkes-Dodson Inverted-U Law.
- **What is displayed:** Custom painted bell-curve chart showing three zones:
  1. *Under-Arousal (0.0 to 0.35):* Boredom or disengagement.
  2. *Flow State Apex (0.35 to 0.65):* Optimal peak productivity.
  3. *Distress / Burnout (0.65 to 1.0):* High stress causing performance drop.
  - Current Arousal Coordinate (X) and Performance Coordinate (Y).
  - Cognitive State distribution progress bars (Flow State, Optimal, Burnout).
  - Button to view historical timeline.
- **User Actions:** View where current stress and speed place you on the curve, and tap "View Longitudinal History Timeline" for past logs.

### 16. Longitudinal History Screen (`HistoryView`)
- **Controlling File:** `lib/features/analytics/views/history_view.dart`
- **Purpose:** Historical log of all past assessments and completed focus sessions.
- **What is displayed:** Two tabs:
  1. *Biometric Stress Logs:* Past voice checks with date, time, spoken transcript, Jitter, Shimmer, and linked task name.
  2. *Productivity Logs:* Completed task sessions with velocity score and Yerkes performance level.
- **User Actions:** Scroll through historical data to observe stress and productivity patterns over days or weeks.

### 17. Coping Recommendations Screen (`RecommendationsView`)
- **Controlling File:** `lib/features/interventions/views/recommendations_view.dart`
- **Purpose:** Library of evidence-based psychological interventions to lower high stress levels.
- **What is displayed:** Category filter chips (All, Breathing, Micro-Breaks, Task Strategy) and recommendation cards with title, description, step-by-step protocol instructions, and action button.
- **User Actions:** Filter coping techniques and tap "Start Exercise" to launch the guided breathing tool.

### 18. Guided 4-7-8 Breathing Exercise Screen (`BreathingExerciseView`)
- **Controlling File:** `lib/features/interventions/views/breathing_exercise_view.dart`
- **Purpose:** An interactive, animated tool that calms the nervous system and lowers vocal muscle tension.
- **What is displayed:** A pulsating circular orb that expands and contracts in sync with the 4-7-8 breathing technique:
  - *Inhale:* 4 seconds (orb expands).
  - *Hold:* 7 seconds (orb glows steady).
  - *Exhale:* 8 seconds (orb contracts).
  - Cycle counter (e.g., `Cycle 2 of 4`).
  - "Return to Dashboard" button.
- **User Actions:** Follow the visual orb and text prompts to breathe in, hold, and breathe out for four full cycles.

### 19. Researcher Profile Screen (`ProfileView`)
- **Controlling File:** `lib/features/profile/views/profile_view.dart`
- **Purpose:** Shows researcher identity, academic statistics, and access to secondary settings.
- **What is displayed:** User photo, name (Unabia Sahar / Rabia Mushtaq), academic role, student ID, institutional email, total voice checks count, total focus minutes count, completed tasks count, quick dark mode toggle icon, and navigation list tiles (Feedback, Coping Library, Settings, Sign Out).
- **User Actions:** Toggle dark mode, tap menu tiles to navigate, or tap "Sign Out" to end session.

### 20. Prediction Feedback Screen (`FeedbackView`)
- **Controlling File:** `lib/features/profile/views/feedback_view.dart`
- **Purpose:** Allows users to rate whether the AI's stress prediction was accurate, supporting continuous research calibration.
- **What is displayed:** 5-star interactive rating bar, "Did the prediction match how you felt?" Yes/No switch, feedback category dropdown, comment text area, and "Submit Evaluation" button.
- **User Actions:** Rate the prediction accuracy with stars, toggle the match switch, type notes, and tap "Submit Evaluation".

### 21. System Settings & Privacy Screen (`SettingsView`)
- **Controlling File:** `lib/features/profile/views/settings_view.dart`
- **Purpose:** Manages application appearance, displays biometric privacy guarantees, and shows university project credits.
- **What is displayed:**
  - Dark Mode display switch.
  - Biometric Privacy information (Zero Cloud Voice Streaming, Immediate Raw Audio Purge).
  - Project & Authors tile (opens modal dialog with KFUEIT, Mam Humaira Anwer, Unabia Sahar, and Rabia Mushtaq details).
  - Scientific methodology references tile.
- **User Actions:** Toggle dark mode on or off, tap "Project & Authors" to view institutional credits, and inspect methodology references.

---

## 5. Every Button and Its Function

Here is an exhaustive, screen-by-screen inventory of every button, chip, switch, and clickable element in CogniVoice:

### 1. Splash Screen
*(Automatic navigation after 2.4 seconds; no manual buttons).*

### 2. Onboarding Screen
- **"Skip" (TextButton):** Located in the top-right corner. Skips the tutorial and navigates immediately to the Login Screen (`/login`).
- **"Next" / "Get Started" (CustomButton):** Located at the bottom. On slides 1 and 2, it advances the slide by calling `_pageController.nextPage()`. On the final slide, the button label changes to "Get Started" and navigates to the Login Screen (`/login`).

### 3. Login Screen
- **"Remember me" (Checkbox):** Toggles whether the app saves the login session.
- **"Forgot Password?" (TextButton):** Navigates to the Forgot Password Screen (`/forgot-password`).
- **"Sign In" (CustomButton):** Validates email and password using `_formKey.currentState.validate()`. Calls `auth.login()`. If valid, navigates to the Main Shell (`/main`).
- **"Unabia (Lead)" (ActionChip):** Quick-fill demo button. Automatically fills `unabia.sahar@kfueit.edu.pk` and demo password into the text fields.
- **"Rabia (Co-Lead)" (ActionChip):** Quick-fill demo button. Automatically fills `rabia.mushtaq@kfueit.edu.pk` into the text fields.
- **"Supervisor" (ActionChip):** Quick-fill demo button. Automatically fills `humaira.anwer@kfueit.edu.pk` into the text fields.
- **"Register Here" (TextButton):** Navigates to the Account Registration Screen (`/register`).

### 4. Register Screen
- **"Back Arrow" (IconButton in AppBar):** Returns to the Login Screen.
- **"User Role" (DropdownButtonFormField):** Lets the user select between Student, Faculty, Researcher, or Knowledge Worker.
- **"Privacy Consent" (Checkbox):** Toggles agreement to on-device audio feature extraction. Registration cannot proceed if unchecked.
- **"Register Account" (CustomButton):** Validates all fields, checks consent, calls `auth.register()`, shows a confirmation SnackBar, and navigates to the Main Shell (`/main`).
- **"Sign In" (TextButton at bottom):** Navigates back to the Login Screen.

### 5. Forgot Password Screen
- **"Send OTP" (CustomButton):** Generates a 60-second countdown timer and displays a SnackBar with the demo verification code `7392`.
- **"Verify & Reset Password" (CustomButton):** Checks if the entered code is `7392`. If correct, opens a success dialog and navigates back to Login.

### 6. Main Navigation Shell
- **"Dashboard" (NavigationDestination):** Switches active view to Tab 0 (DashboardView).
- **"Voice Lab" (NavigationDestination):** Switches active view to Tab 1 (StressHubView).
- **"Tasks" (NavigationDestination):** Switches active view to Tab 2 (TasksView).
- **"Yerkes Curve" (NavigationDestination):** Switches active view to Tab 3 (AnalyticsView).
- **"Profile" (NavigationDestination):** Switches active view to Tab 4 (ProfileView).

### 7. Dashboard Screen
- **"Backend Live / Local Mock" (Container Pill):** Visual indicator showing green if the FastAPI server is reachable, or grey if working offline.
- **"Refresh" (IconButton in AppBar):** Calls `dashboard.refresh()`, which contacts `GET /dashboard` and reloads SQLite statistics.
- **"Settings" (IconButton in AppBar):** Navigates to the Settings Screen (`/settings`).
- **"Check Now" (Button inside CognitiveStatusCard):** Jumps directly to Tab 1 (Voice Lab) to test current stress.
- **"All Tasks" (TextButton):** Jumps directly to Tab 2 (TasksView).
- **"Stress Index Tile" (MetricCard):** Opens Voice Lab tab.
- **"Task Velocity Tile" (MetricCard):** Opens Tasks tab.
- **"Focus Time Tile" (MetricCard):** Opens Tasks tab.
- **"Tasks Completed Tile" (MetricCard):** Opens Tasks tab.
- **"Practice" (TextButton in Active Alert):** Navigates directly to the 4-7-8 Breathing Exercise Screen (`/breathing-exercise`).
- **"Mini Yerkes Curve" (InkWell):** Navigates to Tab 3 (Yerkes-Dodson Analytics).
- **"View All" (TextButton near Recent Biometric Checks):** Navigates to Tab 3 to view longitudinal history.

### 8. Stress Assessment Hub Screen
- **"Triangulated Check" (_ModeSelectionCard):** Sets assessment mode to `AssessmentMode.combined`.
- **"Quick Voice Check" (_ModeSelectionCard):** Sets assessment mode to `AssessmentMode.voiceOnly`.
- **"PSS-4 Survey" (_ModeSelectionCard):** Sets assessment mode to `AssessmentMode.surveyOnly`.
- **"Begin Assessment Protocol" (CustomButton):** Resets previous data. If mode is survey-only, opens `Pss4SurveyView`; otherwise opens `VoiceRecordingView`.

### 9. Voice Recording Screen
- **"Reset" (IconButton in AppBar):** Calls `ctrl.reset()`, clearing recorded audio and resetting state to ready.
- **"Central Animated Mic Circle" (GestureDetector):** If idle, taps to start recording; if recording, taps to stop recording.
- **"Start Recording" (ElevatedButton.icon):** Requests microphone permission via `record` package, starts audio capture, and starts duration timer.
- **"Stop Recording" (ElevatedButton.icon):** Stops the microphone, stops timer, and marks audio as recorded and ready to submit.
- **"Submit Audio" (ElevatedButton.icon):** Uploads the recorded audio file to FastAPI `POST /predict-stress`. Shows loading spinner during inference. Displays real predicted stress label and confidence percentage upon receiving response.
- **"Continue to PSS-4 Questionnaire" / "Finalize Report" (CustomButton):** If in combined mode, navigates to PSS-4 survey. If voice-only, saves result and navigates to Assessment Result Screen (`/assessment-result`).

### 10. PSS-4 Survey Screen
- **Choice Chips for Questions 1 to 4 (ChoiceChip):** Taps to select 0 (Never), 1 (Almost Never), 2 (Sometimes), 3 (Fairly Often), or 4 (Very Often).
- **"Calculate Multi-Modal Stress Score" (CustomButton):** Calculates total PSS-4 score, combines with acoustic prediction, saves record to repository, and navigates to Assessment Result Screen (`/assessment-result`).

### 11. Assessment Result Screen
- **"Practice 4-7-8 Breathing Reset" (CustomButton):** Opens the Breathing Exercise Screen (`/breathing-exercise`).
- **"Return to Dashboard" (CustomButton):** Calls `dashboard.refresh()` and navigates back to Main Shell (`/main`), clearing intermediate routes.

### 12. Tasks Screen
- **"Sync with Backend" (IconButton in AppBar):** Reloads task list from FastAPI `GET /tasks`.
- **"Add Task" (IconButton in AppBar):** Opens `CreateTaskSheet` modal at bottom.
- **"Status Tabs" (TabBar):** Switches between "All", "Pending", and "Completed" task lists.
- **"Search Bar Clear" (IconButton):** Appears when searching; clears search query.
- **"Priority Filter Chips" (FilterChip):** Filters visible tasks by All, Low, Medium, or High.
- **"Task Completed Checkbox" (Checkbox on each task):** Calls `taskCtrl.toggleComplete(task.taskId)`, toggling status in SQLite between pending and completed.
- **"Three-Dot Menu" (PopupMenuButton on each task):**
  - *Mark Completed / Mark Pending:* Toggles task status.
  - *Edit Task:* Opens `CreateTaskSheet` prefilled with task data.
  - *Delete Task:* Shows confirmation dialog and deletes permanently from SQLite via `DELETE /tasks/{id}`.
- **"Focus" (ElevatedButton on each task):** Sets active task and opens Focus Stopwatch Screen (`/focus-timer`).
- **"New Task" (FloatingActionButton):** Opens `CreateTaskSheet` bottom modal.

### 13. Create & Edit Task Bottom Sheet
- **"Priority Chips" (_PriorityChip):** Taps to select "Low", "Medium", or "High" priority.
- **"Due Date & Time Box" (InkWell):** Opens native Android DatePicker and TimePicker to select deadline.
- **"Clear Due Date" (IconButton):** Clears the chosen deadline.
- **"Save Task" / "Update Task" (CustomButton):** Validates title input. Sends POST or PUT request to FastAPI. Saves into SQLite. Displays success SnackBar and closes bottom sheet.

### 14. Focus Stopwatch Screen
- **"Start Focus" / "Pause Timer" (ElevatedButton.icon):** Starts or pauses the 1-second interval timer.
- **"Stop & Submit Velocity Score" (CustomButton):** Stops timer, computes tasks per hour, records session in SQLite, updates Yerkes-Dodson curve coordinates, refreshes dashboard, and shows a completion dialog.

### 15. Yerkes-Dodson Analytics Screen
- **"History" (IconButton in AppBar):** Navigates to the History Screen (`/history`).
- **"View Longitudinal History Timeline" (ElevatedButton.icon):** Opens the History Screen.

### 16. Longitudinal History Screen
- **"Tabs" (TabBar):** Switches between "Biometric Stress Logs" and "Productivity Logs".

### 17. Coping Recommendations Screen
- **"Category Chips" (ChoiceChip):** Filters interventions by All, Breathing, Micro-Breaks, or Task Strategy.
- **"Start Guided Breathing" (ElevatedButton.icon):** Opens the 4-7-8 Breathing Exercise Screen.

### 18. Guided Breathing Exercise Screen
- **"Return to Dashboard" (CustomButton):** Appears after 4 breathing cycles complete. Navigates back to Main Shell.

### 19. Researcher Profile Screen
- **"Dark Mode Toggle" (IconButton in AppBar):** Toggles theme between Light and Dark mode.
- **"Prediction Accuracy Feedback" (ListTile):** Navigates to `/feedback`.
- **"Coping Strategies Library" (ListTile):** Navigates to `/recommendations`.
- **"System Settings & Privacy" (ListTile):** Navigates to `/settings`.
- **"Sign Out" (ListTile):** Logs out current user and returns to Login Screen.

### 20. Feedback Screen
- **"Star Rating" (5 IconButtons):** Taps 1 to 5 stars.
- **"Accuracy Match" (Switch):** Toggles Yes/No.
- **"Category" (Dropdown):** Chooses feedback category.
- **"Submit Evaluation" (CustomButton):** Saves feedback and shows confirmation SnackBar.

### 21. Settings & Privacy Screen
- **"Dark Mode Display" (SwitchListTile):** Changes app theme globally.
- **"Project & Authors" (ListTile):** Opens dialog with KFUEIT, Mam Humaira Anwer, Unabia Sahar, and Rabia Mushtaq details.
- **"Methodology References" (ListTile):** Shows methodology reference note.

---

## 6. Complete Working Flow

Here is the exact step-by-step working flow of the application from start to finish:

1. **App Launch:** The user taps the CogniVoice app icon on their phone.
2. **Splash Screen:** The animated glowing logo and title appear for 2.4 seconds while the app initializes resources.
3. **Automatic Navigation:** The app navigates to the Main Shell, displaying the Dashboard. (If not signed in, it navigates to the Login screen).
4. **Dashboard View:** The user views their live cognitive state, task statistics (total, completed, pending, completion percentage), and the backend connection status.
5. **Start Voice Stress Check:** The user taps the "Check Now" button or selects the "Voice Lab" tab at the bottom.
6. **Protocol Selection:** The user selects "Quick Voice Check" and taps "Begin Assessment Protocol".
7. **Voice Recording Screen:** The user reads the standard prompt aloud: *"The early morning sunlight filtered gently across the quiet university library desk."*
8. **Audio Capture:** The user taps "Start Recording". The duration counter counts up (`00:01`, `00:02`, `00:05`).
9. **Stop Recording:** The user taps "Stop Recording". The audio is saved as a temporary 16 kHz audio file.
10. **Submit to AI:** The user taps "Submit Audio".
11. **Backend AI Processing:**
    - The Flutter app uploads the audio to FastAPI `POST /predict-stress`.
    - FastAPI verifies audio duration (> 0.5s) and decodes it to a mono 16 kHz float32 array.
    - The preloaded WavLM `best_head.pk` neural network processes the 768-dimensional features.
    - The model computes softmax probabilities and assigns the stress class (`Low Stress`, `Medium Stress`, or `High Stress`) along with a confidence percentage (e.g., `85.6%`).
12. **Instant Result on Screen:** The AI prediction card appears on the Flutter screen displaying the real stress classification and confidence score.
13. **Finalize Report:** The user taps "Finalize & View Comprehensive Report" to see Jitter, Shimmer, and fundamental pitch F0 values.
14. **Calming Intervention (If Stressed):** If the predicted stress is High, the user taps "Practice 4-7-8 Breathing Reset" and completes guided breathing to calm their nervous system.
15. **Manage Tasks:** The user taps the "Tasks" tab. They tap "New Task", type "Prepare FYP Slides", set priority to "High", pick a due date, and tap "Save Task". The task is sent via `POST /tasks` and stored permanently in SQLite.
16. **Work with Focus Timer:** The user taps "Focus" next to the task. The digital stopwatch tracks focus time. When finished, they tap "Stop & Submit".
17. **Productivity & Yerkes Update:** Task completion is recorded, task velocity is calculated, and the user's position on the Yerkes-Dodson Inverted-U curve is updated.
18. **Dashboard Synchronized:** The user returns to the Dashboard. Total tasks, completion rate, and metrics are instantly updated.

---

## 7. Backend and Data Flow

### 1. Architecture Overview
The backend is completely separated from the frontend. It is built using **Python FastAPI** and runs independently. It provides REST API endpoints that Flutter calls over HTTP.

### 2. Database: SQLite (`cognivoice.db`)
The database contains a persistent table called `tasks` created automatically on startup:

```sql
CREATE TABLE IF NOT EXISTS tasks (
    task_id TEXT PRIMARY KEY,
    title TEXT NOT NULL,
    description TEXT,
    priority TEXT NOT NULL DEFAULT 'Medium',
    status TEXT NOT NULL DEFAULT 'pending',
    due_date TEXT,
    created_at TEXT NOT NULL,
    completed_at TEXT,
    elapsed_seconds INTEGER DEFAULT 0,
    difficulty_weight REAL DEFAULT 2.0
);
```

### 3. REST API Endpoints Summary

| Method | Endpoint | Description | Request Body | Response Body |
| :--- | :--- | :--- | :--- | :--- |
| `GET` | `/` | Health check & model status | None | `status`, `model_loaded`, `model_path`, `database` |
| `POST` | `/predict-stress` | AI speech stress inference | Multipart audio file (`file`) | `stress_label`, `confidence_score`, `model_name`, `audio_duration_seconds` |
| `GET` | `/tasks` | Retrieve tasks with optional filter | Query params: `status`, `priority` | Array of Task objects |
| `POST` | `/tasks` | Create and store a new task | JSON with `title`, `description`, `priority`, `due_date` | Created Task object (HTTP 201) |
| `GET` | `/tasks/{task_id}` | Get single task details | None | Task object |
| `PUT` | `/tasks/{task_id}` | Update title, priority, due date | JSON with update fields | Updated Task object |
| `DELETE` | `/tasks/{task_id}` | Delete task from SQLite | None | `{ "message": "Task deleted successfully" }` |
| `PATCH` | `/tasks/{task_id}/complete` | Toggle between pending and completed | None | Updated Task object with new status |
| `GET` | `/dashboard` | Task counts & productivity formula status | None | `total_tasks`, `completed_tasks`, `pending_tasks`, `completion_percentage`, `productivity_label` |

### 4. AI Model Inference Pipeline (`best_head.pk`)
1. **Model Loading:** When FastAPI starts, `lifespan` runs `get_classifier()`. It locates `best_head.pk` and extracts raw trained weights:
   - `LayerNorm`: weight (`gamma`), bias (`beta`) [Dimension: 768]
   - `Linear 1`: weight (`w1`), bias (`b1`) [Shape: 128 x 768]
   - `ReLU`: Activation function
   - `Linear 2`: weight (`w2`), bias (`b2`) [Shape: 3 x 128]
2. **Audio Preprocessing:** The uploaded audio is checked for length (> 0.5s), converted to mono, resampled to 16,000 Hz, and normalized.
3. **Feature Extraction:** A 768-dimensional feature vector is extracted.
4. **Forward Pass:** The vector is passed through LayerNorm, Linear(768 -> 128), ReLU, and Linear(128 -> 3).
5. **Softmax & Label Mapping:** Softmax converts output logits into percentages:
   - Index 0 -> `Low Stress`
   - Index 1 -> `Medium Stress`
   - Index 2 -> `High Stress`
6. The highest probability gives the predicted label and the confidence score.

### 5. Productivity Formula Placement
In `backend/services/dashboard_service.py`, there is a dedicated, clearly separated function marked with the exact required comment:

```python
# Productivity formula logic code goes here
def compute_productivity_formula(
    total_tasks: int,
    completed_tasks: int,
    pending_tasks: int,
    completion_rate: float,
    avg_difficulty: float = 2.0,
    total_elapsed_seconds: int = 0,
) -> Tuple[str, Optional[float]]:
    productivity_label = "Formula Pending (Awaiting User Formula)"
    productivity_score = None
    return productivity_label, productivity_score
```
When the user provides their exact formula, it can be pasted directly into this function.

---

## 8. Important Code Explanation

Here are the most important functions in the project explained in plain words:

### 1. `predict_stress()`
- **File:** `backend/routers/stress.py`
- **Purpose:** Handles the `POST /predict-stress` API call.
- **When it runs:** Whenever the user clicks "Submit Audio" on the Flutter voice recording screen.
- **Input:** The uploaded audio file.
- **Output:** Returns a JSON object containing `stress_label` ("Low Stress", "Medium Stress", or "High Stress") and `confidence_score` (e.g., 88.4).

### 2. `process_audio_bytes()`
- **File:** `backend/services/audio_processor.py`
- **Purpose:** Cleans and prepares raw audio bytes for the AI model.
- **When it runs:** Inside the prediction API before the model sees the audio.
- **Input:** Raw audio bytes from the HTTP request.
- **Output:** A clean NumPy array of floating-point numbers sampled at exactly 16 kHz mono.

### 3. `BestHeadClassifier.predict()`
- **File:** `backend/services/stress_model.py`
- **Purpose:** Executes mathematical matrix multiplication through the neural network layers of `best_head.pk`.
- **When it runs:** Inside `predict_stress()`.
- **Input:** 16 kHz audio array.
- **Output:** The predicted stress label and confidence score.

### 4. `get_dashboard_statistics()`
- **File:** `backend/services/dashboard_service.py`
- **Purpose:** Reads task statistics from SQLite and calculates completion percentage.
- **When it runs:** Whenever the user opens or refreshes the Dashboard.
- **Input:** Reads directly from the `tasks` SQLite table.
- **Output:** Total tasks, completed tasks, pending tasks, completion rate, and productivity label status.

### 5. `ApiService.predictStress()`
- **File:** `lib/data/services/api_service.dart`
- **Purpose:** Sends the recorded voice file from the Flutter mobile app to the Python backend over HTTP.
- **When it runs:** When the user taps "Submit Audio" in Flutter.
- **Input:** Audio file path on the phone.
- **Output:** Parses the backend JSON response into a Dart Map.

### 6. `StressAssessmentController.startRecording()` & `stopRecording()`
- **File:** `lib/features/stress_assessment/controllers/stress_assessment_controller.dart`
- **Purpose:** Controls device microphone hardware using the `record` package.
- **When it runs:** When the user taps the microphone button or the Start/Stop recording buttons.
- **Input:** Device microphone audio stream.
- **Output:** Saves an audio file to the device's temporary folder and tracks elapsed recording seconds.

### 7. `TaskController.addTask()` & `toggleComplete()`
- **File:** `lib/features/tasks/controllers/task_controller.dart`
- **Purpose:** Adds a new task or flips a task between pending and completed.
- **When it runs:** When saving from the bottom sheet or tapping the checkbox on a task card.
- **Input:** Task title, description, priority, due date.
- **Output:** Sends REST request to FastAPI, updates SQLite, and updates the UI instantly.

---

## 9. Real-Life Usage Example

Imagine a student named Unabia studying at KFUEIT:

1. **Morning (9:00 AM):** Unabia opens CogniVoice on her phone. She sees the professional splash screen and arrives at the Dashboard.
2. **Reviewing Tasks:** She taps the "Tasks" tab. She taps "New Task" and enters:
   - *Title:* "Study Chapter 4 Computer Networks"
   - *Priority:* "High"
   - *Due Date:* Today at 5:00 PM
   - She taps "Save Task". It is saved to SQLite.
3. **Checking Stress Before Studying:** Unabia wants to check her mental state. She taps "Voice Lab", selects "Quick Voice Check", and taps "Begin Assessment Protocol".
4. **Recording Speech:** She taps "Start Recording" and speaks: *"The early morning sunlight filtered gently across the quiet university library desk."* After 5 seconds, she taps "Stop Recording" and taps "Submit Audio".
5. **AI Classification:** The WavLM model evaluates her voice. In 1 second, it reports: **Low Stress (89.2% Confidence)**.
6. **Focus Session:** Knowing she is calm, she taps "Focus" on her task and starts the stopwatch. She studies for 45 minutes and taps "Stop & Submit". Her task velocity is recorded.
7. **Afternoon Deadline Pressure (4:30 PM):** After hours of intense work, Unabia feels tired and takes another voice check. This time, the AI model detects micro-tremors in pitch and reports: **High Stress (84.1% Confidence)**.
8. **Calming Intervention:** The app recommends a relaxation reset. Unabia taps "Practice 4-7-8 Breathing Reset". She breathes along with the expanding and contracting glowing orb for 4 cycles (about 2 minutes).
9. **Recovery:** Her heart rate and vocal tension decrease. She returns to the dashboard, completes her remaining task, and sees her task completion rate reach 100%.

---

## 10. Main Features and Their Benefits

1. **AI Voice Stress Detection:**
   - *Benefit:* Fast, non-invasive, objective measurement in only 5 seconds. No costly sensors or needles required.
2. **Standardized Reading Prompt:**
   - *Benefit:* Neutral sentence prevents emotional words from skewing the acoustic pitch evaluation.
3. **Persistent SQLite Task Management:**
   - *Benefit:* Keeps all assignments organized with priority levels and deadlines. Data is never lost when closing the app.
4. **Productivity Metrics Dashboard:**
   - *Benefit:* Clear visual feedback of progress motivates users to complete pending tasks.
5. **Yerkes-Dodson Curve Modeling:**
   - *Benefit:* Teaches users that zero stress is not the goal; a moderate amount of arousal (Flow State) produces the highest work output.
6. **Guided 4-7-8 Breathing Tool:**
   - *Benefit:* Scientifically proven parasympathetic nervous system exercise that immediately reduces stress symptoms.
7. **Complete Biometric Privacy:**
   - *Benefit:* Audio is processed safely and deleted immediately. Protects user dignity and academic data privacy.

---

## 11. Error Handling and Limitations

### Verified Error Handling
1. **Empty Audio File Check:** If a user submits a 0-byte or corrupted recording, FastAPI rejects it with HTTP 400: *"Uploaded audio file is empty."*
2. **Audio Duration Validation:** If a recording is shorter than 0.5 seconds, FastAPI rejects it with HTTP 400: *"Audio duration is too short."*
3. **Microphone Permission Handling:** If the user denies microphone permission, Flutter displays a clear error message explaining that audio cannot be captured without permission.
4. **Backend Offline Fallback:** If the FastAPI backend is not running, the Flutter app gracefully switches to local mock repositories. The UI never crashes with red error screens.
5. **Form Validations:** The task creation sheet prevents saving empty titles, and the registration screen validates email formats and requires biometric consent.

### Verified Current Limitations
1. **Single-Device Database:** SQLite is stored locally on the backend device. It does not sync across multiple different phones unless connected to the same network IP.
2. **Productivity Formula Status:** The mathematical formula connecting velocity to a single score is officially marked as pending until the university provides the final formula.
3. **Background Audio Noise:** In very noisy cafeterias, loud background chatter can affect vocal pitch extraction. Testing should be conducted in a normal, relatively quiet room.

---

## 12. Presentation Preparation

When presenting this project to your university supervisor or examination panel, speak clearly and confidently using these natural speaking points:

### 1. Opening Introduction (30 to 45 Seconds)
> "Respected Mam Humaira Anwer and honorable examiners, good morning. Today, my project partner Rabia Mushtaq and I, Unabia Sahar, are proud to present our Final Year Project: **CogniVoice: An AI-Based Cognitive Stress and Productivity Prediction System**.
>
> In today's high-pressure academic and professional environments, people experience cognitive overload without noticing it until burnout occurs. CogniVoice solves this by using artificial intelligence to analyze subtle acoustic biomarkers in human speech, classifying stress into Low, Medium, or High levels in under five seconds, while correlating it with task productivity."

### 2. Technologies Used (30 Seconds)
> "For the frontend, we built a cross-platform mobile application using **Flutter and Dart**. For the backend, we developed an asynchronous REST API using **Python and FastAPI**, backed by an **SQLite database** for permanent task storage. The artificial intelligence engine uses our trained **WavLM speech model head checkpoint (`best_head.pk`)**, which extracts 768 acoustic features to perform stress classification."

### 3. Step-by-Step Live Demo Script (2 Minutes)
- **Step 1:** Show the phone screen with the glowing splash screen and open the Dashboard. Show the live task metrics and point out the backend connection status pill.
- **Step 2:** Tap the "Tasks" tab. Click "New Task", type "FYP Final Defense Presentation", set priority to "High", pick a due date, and save. Show how it instantly appears and persists in SQLite.
- **Step 3:** Navigate to "Voice Lab", choose "Quick Voice Check", and press "Begin Assessment Protocol".
- **Step 4:** Read the standardized prompt aloud, click "Start Recording", speak for 5 seconds, and click "Stop Recording".
- **Step 5:** Click "Submit Audio". Show the live spinner communicating with the Python backend.
- **Step 6:** Highlight the returned result card showing the predicted label (e.g., Low Stress) and confidence score.
- **Step 7:** Open the "Yerkes Curve" tab and explain how cognitive stress and task velocity intersect to show whether a student is in the Flow State or approaching burnout.
- **Step 8:** Open the 4-7-8 Breathing Exercise to demonstrate the interactive relaxation intervention.

---

## 13. Viva Preparation (35 Questions and Answers)

Here are 35 actual questions your examiners may ask during the viva defense, along with simple and precise answers:

### Basic Project Questions

**Q1: What is CogniVoice in simple words?**  
*Answer:* CogniVoice is an AI-powered mobile app that detects mental stress from a 5-second voice recording and helps users manage their daily tasks and productivity.

**Q2: Who are the members and supervisor of this project?**  
*Answer:* The project is developed by Unabia Sahar and Rabia Mushtaq under the supervision of Mam Humaira Anwer at KFUEIT.

**Q3: What problem does your project solve?**  
*Answer:* It replaces slow paper stress surveys and expensive wearable sensors with a fast, non-invasive voice check that takes only 5 seconds.

**Q4: What are the three stress levels predicted by your model?**  
*Answer:* Low Stress, Medium Stress, and High Stress.

**Q5: Why did you use voice to detect stress instead of heart rate or facial expression?**  
*Answer:* Voice requires no special hardware other than a phone microphone. Micro-tremors in vocal cord muscles change under stress before visible physical symptoms appear.

**Q6: What is the standardized reading prompt used in the app?**  
*Answer:* "The early morning sunlight filtered gently across the quiet university library desk." It is emotionally neutral to prevent mood bias.

---

### Technical & Architecture Questions

**Q7: Which architecture did you use for the overall system?**  
*Answer:* A client-server architecture. The client is a Flutter mobile frontend, and the server is a Python FastAPI REST backend.

**Q8: Why did you choose Flutter instead of native Android (Java/Kotlin)?**  
*Answer:* Flutter allows us to write a single codebase in Dart that can compile to Android, iOS, Windows, and Web with native performance and beautiful Material 3 widgets.

**Q9: Why did you choose FastAPI instead of Django or Flask?**  
*Answer:* FastAPI is much faster, has native asynchronous support, validates data automatically using Pydantic, and generates interactive API documentation.

**Q10: What is CORS and why did you configure it in FastAPI?**  
*Answer:* CORS stands for Cross-Origin Resource Sharing. We configured it in `main.py` so the Flutter mobile application can send HTTP requests to the Python server without being blocked by browser or OS security policies.

**Q11: How does Flutter communicate with the Python backend?**  
*Answer:* Through the `http` package in `lib/data/services/api_service.dart`, sending standard REST requests (GET, POST, PUT, DELETE, PATCH) and multipart audio file uploads.

**Q12: What state management did you use in Flutter?**  
*Answer:* Provider. It uses `ChangeNotifier` to notify screens whenever tasks, recording states, or dashboard numbers change.

---

### AI Model & Speech Processing Questions

**Q13: What is the exact AI model file used in your project?**  
*Answer:* The model checkpoint file is `best_head.pk` (or `best_head.pt`) located in the `wavlm-base/` folder.

**Q14: What is the neural network architecture of `best_head.pk`?**  
*Answer:* It consists of:
1. `LayerNorm(768)`
2. `Linear(768, 128)`
3. `ReLU` activation
4. `Dropout(p=0.1)`
5. `Linear(128, 3)` for the 3 stress classes.

**Q15: What is the input dimension expected by the model?**  
*Answer:* 768 dimensions, which corresponds to the hidden state size of the WavLM-base acoustic model.

**Q16: How does the model output a confidence score?**  
*Answer:* The final 3 logits are passed through the Softmax mathematical function, which converts them into probabilities that sum to 100%. The highest probability is the confidence score.

**Q17: What audio sample rate is required by your AI model?**  
*Answer:* Exactly 16,000 Hz (16 kHz) mono audio.

**Q18: What happens if a user uploads a 44.1 kHz or 48 kHz audio recording?**  
*Answer:* In `backend/services/audio_processor.py`, we use `scipy.signal.resample` to automatically resample the audio to 16,000 Hz before passing it to the model.

**Q19: What are Jitter and Shimmer?**  
*Answer:* Jitter measures cycle-to-cycle frequency variations in voice pitch. Shimmer measures cycle-to-cycle amplitude (loudness) variations. Both increase under physiological stress.

**Q20: Does the backend reload the AI model on every audio request?**  
*Answer:* No. The model is loaded once on server startup inside the FastAPI `lifespan` function using a singleton pattern. This makes predictions fast and saves memory.

---

### Database & Task Management Questions

**Q21: Which database engine did you use?**  
*Answer:* SQLite. The database file is `backend/cognivoice.db`.

**Q22: Why did you choose SQLite?**  
*Answer:* It is serverless, lightweight, stores everything in a single portable file, and requires zero installation or configuration.

**Q23: What are the columns in your `tasks` table?**  
*Answer:* `task_id`, `title`, `description`, `priority`, `status`, `due_date`, `created_at`, `completed_at`, `elapsed_seconds`, and `difficulty_weight`.

**Q24: What task priority levels are supported?**  
*Answer:* Low, Medium, and High.

**Q25: What happens when a user deletes a task?**  
*Answer:* Flutter sends an HTTP `DELETE /tasks/{id}` request, and FastAPI executes `DELETE FROM tasks WHERE task_id = ?`, removing it permanently from SQLite.

**Q26: What API endpoint toggles task completion?**  
*Answer:* `PATCH /tasks/{id}/complete`. It flips status between 'pending' and 'completed' and sets or clears `completed_at`.

---

### Productivity & Psychological Modeling Questions

**Q27: What is the Yerkes-Dodson Law?**  
*Answer:* It is a psychological law stating that performance increases with physiological or mental arousal up to an optimal peak (Flow State), but after that peak, excessive arousal (stress) causes performance to drop drastically.

**Q28: What are the three zones on your Yerkes-Dodson curve?**  
*Answer:*
1. Under-Arousal (Low engagement / boredom)
2. Flow State Apex (Optimal peak performance)
3. Distress / Burnout (Excessive stress causing performance drop)

**Q29: How is task velocity defined in CogniVoice?**  
*Answer:* It is the rate of task completion, measured as weighted tasks completed per hour.

**Q30: Where is your productivity formula located in the code?**  
*Answer:* In `backend/services/dashboard_service.py` inside `compute_productivity_formula()`, marked with `# Productivity formula logic code goes here`. Currently, it clearly returns `Formula Pending (Awaiting User Formula)`.

---

### Privacy, Ethics, and Interventions Questions

**Q31: What is the 4-7-8 breathing technique?**  
*Answer:* A relaxation exercise where the user breathes in for 4 seconds, holds their breath for 7 seconds, and exhales slowly for 8 seconds. It stimulates the vagus nerve and lowers vocal muscle tension.

**Q32: How does CogniVoice protect user voice privacy?**  
*Answer:* Raw audio files are only used to extract acoustic features and run the inference head, after which they are purged. No audio is ever stored or shared.

**Q33: What is the PSS-4 questionnaire?**  
*Answer:* The 4-item Perceived Stress Scale, a validated psychological tool measuring how uncontrollable and overloaded a person felt over the past 24 hours.

**Q34: How did you fix the Android release APK build issue?**  
*Answer:* When building across different Windows drive roots (C: pub cache and D: workspace), Kotlin incremental compilation failed. We fixed it by setting `kotlin.incremental=false` in `android/gradle.properties`.

**Q35: Where is the compiled release APK located?**  
*Answer:* `build/app/outputs/flutter-apk/app-release.apk`.

---

## 14. Quick Revision Notes

### Project Summary in 6 Lines
1. **Title:** CogniVoice: An AI-Based Cognitive Stress and Productivity Prediction System.
2. **Authors & Supervisor:** Developed by Unabia Sahar and Rabia Mushtaq under Mam Humaira Anwer at KFUEIT.
3. **Core Concept:** Classifies human mental stress into Low, Medium, or High in 5 seconds from voice recordings.
4. **AI Engine:** Preloaded PyTorch WavLM neural network head (`best_head.pk`) analyzing 768 acoustic features.
5. **Task & Productivity System:** Full SQLite-backed task management with live dashboard metrics and Yerkes-Dodson modeling.
6. **Mental Health Intervention:** Built-in animated 4-7-8 breathing exercise to actively reduce elevated stress.

### All Important Features in One List
- Glowing pulsating animated Splash Screen.
- 3-Slide interactive Onboarding guide.
- User Authentication with demo profile quick-fills.
- Real-time Audio Recording with waveform animation and timer.
- Real WavLM AI Stress Prediction (`POST /predict-stress`).
- PSS-4 Psychometric questionnaire triangulation.
- Complete SQLite Task CRUD (Create, Read, Update, Delete, Toggle Complete).
- Task Priority filters (Low, Medium, High) and Due Date/Time picker.
- Productivity Dashboard with completion percentage and live backend pill.
- Focus Stopwatch Timer tracking task velocity.
- Custom-painted Yerkes-Dodson Inverted-U performance curve.
- Longitudinal History timeline for stress and productivity.
- Guided 4-7-8 breathing reset tool.
- Zero Cloud audio storage biometric privacy guarantee.
- Light and Dark theme modes.

### All 21 Screens in One List
1. `SplashView` (`/`)
2. `OnboardingView` (`/onboarding`)
3. `LoginView` (`/login`)
4. `RegisterView` (`/register`)
5. `ForgotPasswordView` (`/forgot-password`)
6. `MainShellView` (`/main`)
7. `DashboardView` (`/dashboard`)
8. `StressHubView` (`/stress-hub`)
9. `VoiceRecordingView` (`/voice-recording`)
10. `Pss4SurveyView` (`/pss4-survey`)
11. `AssessmentResultView` (`/assessment-result`)
12. `TasksView` (`/tasks`)
13. `CreateTaskSheet` (Modal bottom sheet)
14. `FocusTimerView` (`/focus-timer`)
15. `AnalyticsView` (`/analytics`)
16. `HistoryView` (`/history`)
17. `RecommendationsView` (`/recommendations`)
18. `BreathingExerciseView` (`/breathing-exercise`)
19. `ProfileView` (`/profile`)
20. `FeedbackView` (`/feedback`)
21. `SettingsView` (`/settings`)

### All Important Buttons and Their Functions
- **"Start Recording":** Requests mic permission and starts recording audio.
- **"Stop Recording":** Stops mic recording and saves audio file.
- **"Submit Audio":** Uploads audio to FastAPI and triggers WavLM AI prediction.
- **"Check Now":** Jumps from Dashboard directly to Voice Lab.
- **"New Task":** Opens task creation modal sheet.
- **"Save Task":** Validates form and saves new task into SQLite via `POST /tasks`.
- **"Checkbox on Task":** Flips task status between pending and completed via `PATCH /tasks/{id}/complete`.
- **"Focus":** Opens digital stopwatch to measure task focus duration.
- **"Stop & Submit":** Computes velocity score and plots point on the Yerkes-Dodson curve.
- **"Practice 4-7-8 Breathing Reset":** Launches interactive breathing orb.
- **"Dark Mode Toggle":** Switches theme between light and dark.

### Complete Working Flow in 8 Steps
1. User opens app -> Splash screen displays for 2.4s.
2. Dashboard shows live SQLite task statistics and cognitive status.
3. User opens Voice Lab, chooses Quick Voice Check, and speaks the standardized prompt.
4. User clicks "Start Recording", speaks for 5s, clicks "Stop", and clicks "Submit Audio".
5. Python backend decodes audio to 16 kHz mono and passes 768 features into `best_head.pk`.
6. AI model returns predicted stress label (Low, Medium, or High) and confidence score.
7. If stress is high, user clicks "Practice" to perform guided 4-7-8 breathing.
8. User creates tasks in SQLite, tracks work with the Focus stopwatch, and observes their Yerkes-Dodson Flow State.

### Technologies and Their Uses
| Technology | Category | Role in CogniVoice |
| :--- | :--- | :--- |
| **Flutter** | Frontend Framework | Renders all 21 mobile screens, animations, and UI widgets |
| **Dart** | Programming Language | Frontend application logic, data models, and controllers |
| **Python** | Backend Language | Runs backend server, signal processing, and AI inference |
| **FastAPI** | REST API Framework | Provides high-speed HTTP endpoints with automatic validation |
| **SQLite** | Local Database | Stores tasks permanently in `backend/cognivoice.db` |
| **PyTorch & WavLM** | Machine Learning | Neural network (`best_head.pk`) for stress classification |
| **Provider** | State Management | Keeps Flutter screens updated when data changes |
| **Record Package** | Hardware Plugin | Captures microphone audio on Android devices |
| **Http Package** | Networking | Sends HTTP requests and audio files from Flutter to FastAPI |
| **SciPy & Soundfile** | Audio Libraries | Resamples audio to 16 kHz mono and normalizes volume |
| **Gradle & Kotlin** | Android Build System | Builds native Android release APK (`app-release.apk`) |

---
*Document prepared for university presentation, defense, and viva examination for CogniVoice Final Year Project (2026).*

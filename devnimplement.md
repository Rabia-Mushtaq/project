# Chapter 6: Development and Implementation

## 6.1 Development of the Computer Program

CogniVoice was developed as a mobile-first application that combines a Flutter frontend, a Python FastAPI backend, local SQLite persistence, and a HuBERT Base stress classification model. The program was built to support cognitive stress estimation through voice analysis, PSS-4 questionnaire reflection, task time tracking, productivity scoring, and historical trend visualization.

The implementation was divided into two main components:

1. **Flutter mobile application**
   - Provides the complete user interface for Android and iOS.
   - Handles onboarding, voice recording, questionnaire input, task management, daily planning, dashboard viewing, analytics, history, feedback, and settings.
   - Uses Provider based controllers for state management.
   - Stores daily plan state, tasks, stress logs, feedback, and productivity records locally so that most features remain usable without a network connection.

2. **Python FastAPI backend**
   - Exposes REST endpoints for tasks, stress prediction, stress logs, daily entries, dashboard metrics, and feedback.
   - Loads the HuBERT classification head once during application startup.
   - Converts uploaded audio into the format required by the model and returns a stress label with a confidence score.
   - Calculates the daily productivity score from task completion and time efficiency data.
   - Maintains a backend SQLite database for persistent server-side records.

The program development followed an iterative process. Each feature was implemented, integrated with the existing app structure, and verified with static analysis, widget tests, backend checks, and manual UI inspection. Stress detection and productivity calculation were kept as independent modules so that questionnaire results or stress labels do not incorrectly influence the productivity formula.

## 6.2 Implementation Strategy

The implementation strategy focused on modular design, offline resilience, accurate model integration, and a simple user experience.

### 6.2.1 Modular Architecture

The frontend was organized by feature. Each major screen area has its own views, controllers, and related widgets. Shared constants, models, repositories, services, and reusable UI components were placed in common directories. This structure makes it possible to update a feature without affecting unrelated screens.

The backend was separated into routers, services, schemas, and database layers. Routers handle HTTP requests, services contain business logic, Pydantic models validate request and response data, and the database module owns schema creation and migrations.

### 6.2.2 Local-First Data Handling

CogniVoice uses local SQLite as the primary source for daily use. Tasks, daily plan steps, stress logs, feedback, and productivity records can be created and read locally. When the backend is available, records are synchronized in the background. This approach reduces waiting time and allows the application to remain useful offline.

Voice prediction is the main online-dependent feature. If the backend cannot be reached, the app shows a clear message and keeps the rest of the app available.

### 6.2.3 Separation of Stress and Productivity

Voice analysis produces a stress label and confidence score. The PSS-4 questionnaire produces its own score and interpretation. Productivity is calculated only from task-related inputs: expected time, actual time, completion percentage, and difficulty. These modules are connected in the interface for user convenience, but their calculations remain separate.

### 6.2.4 Incremental Verification

After every major change, the project was checked with the following methods:

- `flutter analyze` for Dart static analysis.
- `flutter test` for widget and controller tests.
- Python compilation and API smoke tests for backend validation.
- Manual review of responsive layouts at small screen sizes.
- Database inspection to confirm that records are stored in the expected tables.

### 6.2.5 User-Centered Design

The app uses short flows, clear status messages, confirmation steps, and simple navigation. Sensitive actions such as voice recording are protected by a disclaimer gate. Empty states explain what the user should do next. Graphs use calendar-based ranges so that missing days are visible instead of being compressed.

## 6.3 Tools Selection

The tools were selected based on the project needs: cross-platform mobile development, Python based AI integration, local persistence, REST communication, and academic documentation support.

### 6.3.1 Hardware

The following hardware resources were used or recommended during development and testing:

| Hardware | Purpose |
|---|---|
| Development computer | Writing code, running Flutter analysis, running the FastAPI backend, and inspecting databases |
| Android emulator or Android phone | Running and testing the Flutter application, including microphone permission behavior |
| iOS Simulator or iPhone | Testing iOS layout, safe areas, and platform settings |
| Built-in or external microphone | Capturing voice samples for stress prediction |
| Local network router or hotspot | Connecting the mobile device to the backend server during development |
| CPU processor | Running HuBERT inference on the backend |
| Optional GPU | Accelerating model experimentation or retraining, not required for deployment |

A dedicated GPU was not required for the final app because the trained classification head and HuBERT backbone can run on CPU for inference. At least 8 GB of RAM and several gigabytes of free storage are recommended for Flutter SDKs, Android SDK components, Python packages, and model files.

### 6.3.2 Software

The main software tools and libraries used in the project are listed below:

| Software | Use |
|---|---|
| Flutter SDK and Dart | Cross-platform mobile application development |
| Android Studio | Android SDK management, emulator support, and Flutter development |
| Visual Studio Code | Source editing and project navigation |
| Xcode | iOS simulator, iOS build configuration, and platform testing |
| Python | Backend implementation and model inference |
| FastAPI | REST API framework |
| Uvicorn | ASGI server for running the backend |
| Pydantic | Request and response validation |
| python-multipart | Audio file upload handling |
| Transformers | HuBERT backbone loading and feature extraction |
| PyTorch | Model tensor operations and inference support |
| NumPy and SciPy | Numerical processing and audio preparation |
| soundfile | Audio file reading and writing |
| SQLite | Local mobile database and backend database |
| Git | Version control |
| Postman or browser based API client | Backend endpoint testing |
| Flutter test framework | Widget and controller testing |
| unittest | Backend Python test execution |

The model checkpoint used by the backend is `hubert_base/best_head.pt`. The backend also uses the cached HuBERT Base backbone `facebook/hubert-base-ls960`.

## 6.4 Coding

The coding phase translated the system design into working frontend and backend modules.

### 6.4.1 Frontend Coding

The Flutter application was written with Material 3 widgets and a responsive layout approach. Controllers extend `ChangeNotifier` and use a safe notification approach to avoid state updates during unstable scheduler phases. Repositories separate data access from UI code, and models convert between JSON, local database rows, and Dart objects.

Important frontend implementation areas include:

- Audio recording with permission handling, timer display, and upload to the backend.
- A disclaimer gate before recording begins.
- Voice result screen driven by saved stress log data.
- PSS-4 survey with question-specific option scores and live percentage display.
- Task creation, editing, deletion, filtering, and timer tracking.
- Daily plan state with stress check, questionnaire, and plan creation steps.
- Dashboard cards for daily status, today plan, task shortcut, and weekly history.
- Analytics cards for weekly and monthly stress and productivity graphs.
- Day-wise history tabs for longitudinal review.
- Profile, feedback, settings, privacy policy, and terms views.
- Navigation drawer for moving between the main sections.

### 6.4.2 Backend Coding

The backend was written as a modular FastAPI service. Each router group focuses on one domain, such as tasks, stress logs, daily entries, dashboard, or feedback. Services contain reusable logic, including the productivity formula and stress model loading.

The request flow for voice prediction is:

1. The Flutter app records audio and sends it to `POST /predict-stress`.
2. The backend validates the uploaded file.
3. The audio is converted to 16 kHz mono samples.
4. The HuBERT backbone extracts features.
5. The classification head predicts one of three labels: Low Stress, Medium Stress, or High Stress.
6. The backend returns the label and confidence score.
7. The frontend saves the finalized stress log and opens the voice result screen.

The productivity calculation uses daily task entries. Each entry includes expected time, actual time, completion percentage, and difficulty. Difficulty values are normalized as Low equals 1, Medium equals 3, and High equals 5. The final score combines a completion component and a time efficiency component.

### 6.4.3 Error Handling and Validation

Input validation is performed in both layers. The frontend validates empty fields, invalid dates, disabled buttons, and missing data states. The backend validates request bodies through Pydantic schemas and returns structured error responses. Network failures are classified so that voice prediction can show a clear offline message while local features continue to work.

## 6.5 User Interface

The user interface was designed for mobile screens with clear hierarchy, compact cards, readable labels, and consistent actions. Light theme is the default theme, with dark theme available from settings. The interface uses a navigation drawer instead of a bottom navigation bar, and the Android back button returns to the dashboard from other main sections.

The main interface areas are:

- **Splash Screen**: shows the CogniVoice emblem and title, then moves to onboarding.
- **Onboarding**: introduces voice analysis, questionnaires, and task productivity tracking.
- **Welcome Screen**: provides the local entry point into the application.
- **Voice Analysis Screen**: explains the recording protocol, records audio, submits it, and displays the result.
- **PSS-4 Survey Screen**: presents four questions with visible option scores and a live result percentage.
- **Task Manager**: supports task lists, filters, due dates, time allocation, editing, deletion, and timers.
- **Today Plan Screen**: lists eligible pending tasks from previous dates and today.
- **Dashboard**: shows daily status, setup cards or today plan, a task manager shortcut, and weekly history graphs.
- **Analytics**: shows weekly and monthly stress and productivity graphs.
- **History**: shows day-wise stress and productivity records.
- **Profile and Settings**: displays researcher information, feedback, app preferences, and legal views.

Responsive checks were performed at a narrow mobile width. Lists and rows use flexible widgets, wrapping, ellipsis, and fitted text where needed to prevent horizontal overflow.

### 6.5.1 Description Program Deployment

Deployment was carried out in two parts: backend deployment and mobile application deployment.

**Backend deployment**

1. Create and activate a Python virtual environment.
2. Install packages from `backend/requirements.txt`.
3. Confirm that `hubert_base/best_head.pt` is available.
4. Run the API server with Uvicorn.
5. Confirm `/health` returns a successful response.
6. Allow the mobile device to reach the backend through the configured LAN address.
7. Confirm CORS settings allow the mobile client to call the API.

Example backend command:

```bash
uvicorn backend.main:app --host 0.0.0.0 --port 8000
```

**Android deployment**

1. Run the app in debug mode during development with `flutter run`.
2. Confirm that `ApiConstants` points to the backend LAN address.
3. Build the release package with:

```bash
flutter build apk --release
```

4. Install the generated APK on an Android device.
5. Test microphone permission, voice upload, local task storage, and offline behavior.

The release APK is generated at:

```text
build/app/outputs/flutter-apk/app-release.apk
```

**iOS deployment**

1. Open the iOS project in Xcode.
2. Confirm microphone usage description and local networking settings.
3. Run on the iOS Simulator or a physical device.
4. Use `localhost` for the simulator or the backend LAN address for a physical device.
5. Archive and build through Xcode when preparing a release.

**Database deployment**

The backend database is created automatically when the application starts. The Flutter local database is also initialized on device. No manual SQL script is required for normal use. Existing database structures are handled by the current schema version and migration scaffold.

**Deployment verification**

After deployment, the following checks were performed:

- Flutter analysis reports zero issues.
- All Flutter tests pass.
- Backend Python modules compile successfully.
- API endpoints return expected status codes.
- Voice prediction returns a valid stress label and confidence.
- Tasks and daily plan records survive application restart.
- Weekly and monthly graphs display saved metrics correctly.

## 6.6 Chapter Summary

This chapter described how CogniVoice was developed from design into a working application. The implementation used a Flutter frontend, a FastAPI backend, SQLite persistence, and a HuBERT Base classification model. The strategy emphasized modular code, local-first data handling, separation of stress and productivity logic, incremental testing, and responsive interface design.

The selected hardware and software supported cross-platform mobile development, CPU based model inference, REST communication, and persistent storage. Coding was organized into frontend and backend layers with clear responsibilities for controllers, repositories, services, routers, and models. The user interface provides guided flows for voice analysis, questionnaires, task management, daily planning, dashboard review, analytics, and history.

Deployment covers the backend service, Android APK generation, iOS build configuration, automatic database initialization, and verification steps. Together, these activities produced a complete CogniVoice system that can be demonstrated, tested, and extended for future research.

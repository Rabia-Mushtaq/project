# CogniVoice: AI-Based Cognitive Stress and Productivity Prediction System

Final Year Project (FYP) Mobile Application in Flutter (Frontend Only).

## Project Overview

- **Project Title**: CogniVoice: An AI-Based Cognitive Stress and Productivity Prediction System
- **Authors**: Unabia Sahar (Cosc232101011) & Rabia Mushtaq (Cosc232101037)
- **Institution**: Institute of Computer Science, Khwaja Fareed University of Engineering & Information Technology (KFUEIT), Rahim Yar Khan
- **Supervisor**: Mam Humaira Anwer
- **Year**: 2026

CogniVoice is an Edge-AI mobile application that measures cognitive stress and predicts productivity by analyzing paralinguistic vocal biomarkers (Jitter, Shimmer, Pitch variability, MFCCs), validated with PSS-4 psychometric surveys and task velocity. Cognitive state is mapped against the Yerkes-Dodson Law to help users maintain an optimal Flow State while avoiding burnout.

## Core Features (Mapped to FR-01 - FR-15)

1. **Privacy-First Voice Stress Check**: On-device acoustic feature extraction (Jitter, Shimmer, Pitch F0, MFCCs) with immediate deletion of raw audio data.
2. **PSS-4 Psychometric Survey**: Validated 4-item Perceived Stress Scale questionnaire.
3. **Multi-Modal Stress Prediction**: Triangulated scoring combining vocal biomarkers, sentiment context, and survey scores.
4. **Task Management & Focus Timer**: Task tracking with difficulty weights and focus stopwatch to measure task velocity.
5. **Yerkes-Dodson Productivity Visualization**: Interactive inverted-U curve correlating cognitive arousal with performance velocity.
6. **Active Interventions & Coping**: Guided 4-7-8 breathing circle, Pomodoro micro-breaks, and pacing recommendations.
7. **Longitudinal History & Feedback**: Historical session timelines and user prediction feedback.

## Running the Application

To launch CogniVoice on your connected device or emulator:

```bash
flutter pub get
flutter run
```

To run test suites and code analysis:

```bash
flutter analyze
flutter test
```

## Implementation Plan

Refer to [FRONTEND_PLAN.md](FRONTEND_PLAN.md) for the complete screen-by-screen breakdown, system architecture, data models, and file roadmap.

# AGENTS Memory & Project Log

## Project Scope
- Final Year Project (FYP) Mobile Application in Flutter (Frontend Only).
- Project Title: CogniVoice: An AI-Based Cognitive Stress and Productivity Prediction System
- Authors: Unabia Sahar (Cosc232101011) & Rabia Mushtaq (Cosc232101037)
- Supervisor: Mam Humaira Anwer (KFUEIT)
- Documentation Directory: `project-docs/`
- Automation Skill: `.agents/skills/start-fyp-flutter/` triggered by `/start-fyp-flutter`.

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
- **Phase 1 Ingestion**: Completed. Deep requirements extracted from `project-docs/CogniVoice_FYP_Documentation.docx` (Chapters 1-4, FR-01 through FR-15, NFR-01 through NFR-04, ERD, Class Diagram, Use Case, Sequence, Activity, Methodology).
- **Approval Gate**: User replied "Approve".
- **Phase 2 Implementation**: Completed. Generated 30+ files under `lib/`:
  - Design tokens, themes (Light & Dark), and UI kit in `lib/core/`.
  - Dart 3 models and in-memory mock repositories with realistic latency in `lib/data/`.
  - Auth, Dashboard, Voice Lab (Mic Waveform, Jitter, Shimmer, Pitch F0, MFCCs), PSS-4 Survey, Task Manager with difficulty weights, Focus Stopwatch with velocity calculation, Interactive Yerkes-Dodson Inverted-U curve, Longitudinal History, Coping Interventions with 4-7-8 animated breathing circle, and Profile/Settings/Feedback in `lib/features/`.
  - Routes and MultiProvider state wiring in `lib/routes/`, `lib/app.dart`, and `lib/main.dart`.
- **Phase 3 Verification**: Completed.
  - `flutter analyze`: 0 issues found.
  - `flutter test`: All tests passed.
  - Git commit completed.
- **GitHub Remote Setup**: Added remote origin `https://github.com/Rabia-Mushtaq/project.git`. Branch `main` is staged and up to date with working tree clean.



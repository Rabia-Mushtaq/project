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
- **Installed Skills Loaded**: `flutter-expert`, `senior-architect`, `ui-ux-pro-max`, `mobile-design`.
- **Phase 1 Ingestion Completed**: Analyzed `project-docs/CogniVoice_FYP_Documentation.docx` in full (809 paragraphs, Chapters 1-4). Extracted:
  - 15 Functional Requirements (FR-01 to FR-15) and 4 Non-Functional Requirements (NFR-01 to NFR-04).
  - ERD (Fig 4.2), Use Case (Fig 4.3), Class Diagram (Fig 4.4), Activity Diagram (Fig 4.5), Sequence Diagram (Fig 4.6), Methodology (Fig 4.1).
- **Implementation Plan Generated**: Authored `FRONTEND_PLAN.md` at project root covering:
  - 20 complete screens across 6 functional phases.
  - Architecture blueprint with Mermaid diagrams (Presentation, State, Domain, Mock Repositories).
  - Yerkes-Dodson Curve interactive visualization engine.
  - Multi-modal triangulation: Voice biomarkers (Jitter, Shimmer, Pitch F0, MFCCs) + PSS-4 psychometric score + Task Velocity.
  - Design system with Neuro-Aesthetic dark and light themes, responsive touch ergonomics.
  - Complete 30+ file creation roadmap under `lib/`.
- **Current State**: Phase 1 finished. Waiting at Mandatory Approval Gate for user approval before generating code in Phase 2.

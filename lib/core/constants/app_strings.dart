class AppStrings {
  static const String appName = 'CogniVoice';
  static const String appTagline = 'AI-Based Cognitive Stress & Productivity Guard';
  static const String appSubtitle = 'Privacy-first vocal biomarkers, psychometrics & Yerkes-Dodson intelligence.';

  // Auth & Onboarding
  static const String onboardingTitle1 = 'Vocal Stress Biomarkers';
  static const String onboardingDesc1 = 'Detect cognitive overload non-intrusively through micro-variations in pitch, shimmer, and vocal harmonics.';

  static const String onboardingTitle2 = '100% Privacy-First Architecture';
  static const String onboardingDesc2 = 'All audio signal processing happens locally on your device. Raw voice recordings are erased instantly.';

  static const String onboardingTitle3 = 'Yerkes-Dodson Flow State';
  static const String onboardingDesc3 = 'Balance task velocity and cognitive arousal to discover your peak productivity curve without burnout.';

  static const String getStarted = 'Get Started';
  static const String skip = 'Skip';
  static const String login = 'Sign In';
  static const String register = 'Create Account';
  static const String forgotPassword = 'Forgot Password?';

  // Dashboard & Cognitive Status
  static const String greetingMorning = 'Good morning,';
  static const String greetingAfternoon = 'Good afternoon,';
  static const String greetingEvening = 'Good evening,';
  static const String cognitiveState = 'Current Cognitive State';
  static const String flowState = 'Optimal Flow State';
  static const String moderateStress = 'Moderate Cognitive Load';
  static const String highStress = 'Elevated Stress Level';
  static const String underArousal = 'Low Cognitive Engagement';

  // Metrics
  static const String stressIndex = 'Stress Index';
  static const String taskVelocity = 'Task Velocity';
  static const String focusMinutes = 'Focus Time';
  static const String tasksDone = 'Tasks Completed';

  // Voice Assessment Prompts
<<<<<<< HEAD
  static const String neutralPrompt =
      'Please speak naturally and describe how you are feeling today, including anything that may be causing you stress. Your voice will help CogniVoice analyze your stress level.';
=======
  static const String neutralPrompt = 'I feel calm and ready to work today.';
>>>>>>> 31db54ff2e40c02c892010dd8b08fc2c4999ab8d
  static const String micTapToRecord = 'Tap microphone to speak prompt';
  static const String recordingInProgress = 'Analyzing vocal biomarkers in real-time...';
  static const String privacyNotice = 'Privacy Guarantee: Biometric features are extracted on-device. Audio clip is purged immediately.';

  // PSS-4 Questionnaire
  static const String pss4Title = 'PSS-4 Stress Questionnaire';
  static const String pss4Subtitle = 'Rate how often you felt this way during the past 24 hours:';
  static const List<String> pss4Questions = [
    'How often have you felt unable to control important things in your life?',
    'How often have you felt confident about your ability to handle personal problems?',
    'How often have you felt that things were going your way?',
    'How often have you felt difficulties were piling up so high that you could not overcome them?',
  ];
  static const List<String> pss4Options = [
    'Never (4)',
    'Almost Never (3)',
    'Sometimes (2)',
    'Fairly Often (1)',
    'Very Often (0)',
  ];

  // KFUEIT Academic Info
  static const String universityName = 'Khwaja Fareed University of Engineering & Information Technology';
  static const String departmentName = 'Institute of Computer Science, Rahim Yar Khan';
  static const String fypSupervisor = 'Mam Humaira Anwer';
  static const String fypTeam = 'Unabia Sahar (Cosc232101011) & Rabia Mushtaq (Cosc232101037)';
}

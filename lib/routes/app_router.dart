import 'package:flutter/material.dart';
import '../data/models/stress_log_model.dart';
import '../data/models/task_model.dart';
import '../features/analytics/views/analytics_view.dart';
import '../features/analytics/views/history_view.dart';
import '../features/auth/views/forgot_password_view.dart';
import '../features/auth/views/login_view.dart';
import '../features/auth/views/onboarding_view.dart';
import '../features/auth/views/register_view.dart';
import '../features/auth/views/splash_view.dart';
import '../features/auth/views/welcome_view.dart';
import '../features/dashboard/views/dashboard_view.dart';
import '../features/interventions/views/breathing_exercise_view.dart';
import '../features/interventions/views/recommendations_view.dart';
import '../features/navigation/views/main_shell_view.dart';
import '../features/profile/views/feedback_view.dart';
import '../features/profile/views/privacy_policy_view.dart';
import '../features/profile/views/profile_view.dart';
import '../features/profile/views/settings_view.dart';
import '../features/profile/views/terms_conditions_view.dart';
import '../features/stress_assessment/views/assessment_result_view.dart';
import '../features/stress_assessment/views/pss4_survey_view.dart';
import '../features/stress_assessment/views/stress_hub_view.dart';
import '../features/stress_assessment/views/voice_recording_view.dart';
import '../features/tasks/views/task_detail_view.dart';
import '../features/tasks/views/tasks_view.dart';
import 'app_routes.dart';

class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.splash:
        return MaterialPageRoute(builder: (_) => const SplashView());
      case AppRoutes.onboarding:
        return MaterialPageRoute(builder: (_) => const OnboardingView());
      case AppRoutes.welcome:
        return MaterialPageRoute(builder: (_) => const WelcomeView());
      case AppRoutes.login:
        return MaterialPageRoute(builder: (_) => const LoginView());
      case AppRoutes.register:
        return MaterialPageRoute(builder: (_) => const RegisterView());
      case AppRoutes.forgotPassword:
        return MaterialPageRoute(builder: (_) => const ForgotPasswordView());
      case AppRoutes.mainShell:
        return MaterialPageRoute(builder: (_) => const MainShellView());
      case AppRoutes.dashboard:
        return MaterialPageRoute(builder: (_) => const DashboardView());
      case AppRoutes.stressAssessmentHub:
        return MaterialPageRoute(builder: (_) => const StressHubView());
      case AppRoutes.voiceRecording:
        return MaterialPageRoute(builder: (_) => const VoiceRecordingView());
      case AppRoutes.pss4Survey:
        return MaterialPageRoute(builder: (_) => const Pss4SurveyView());
      case AppRoutes.assessmentResult:
        final log = settings.arguments as StressLogModel?;
        return MaterialPageRoute(builder: (_) => AssessmentResultView(log: log));
      case AppRoutes.tasks:
        return MaterialPageRoute(builder: (_) => const TasksView());
      case AppRoutes.taskDetail:
        final task = settings.arguments as TaskModel?;
        return MaterialPageRoute(builder: (_) => TaskDetailView(task: task));
      case AppRoutes.focusTimer:
        final task = settings.arguments as TaskModel?;
        return MaterialPageRoute(builder: (_) => TaskDetailView(task: task));
      case AppRoutes.analytics:
        return MaterialPageRoute(builder: (_) => const AnalyticsView());
      case AppRoutes.history:
        return MaterialPageRoute(builder: (_) => const HistoryView());
      case AppRoutes.recommendations:
        return MaterialPageRoute(builder: (_) => const RecommendationsView());
      case AppRoutes.breathingExercise:
        return MaterialPageRoute(builder: (_) => const BreathingExerciseView());
      case AppRoutes.profile:
        return MaterialPageRoute(builder: (_) => const ProfileView());
      case AppRoutes.feedback:
        return MaterialPageRoute(builder: (_) => const FeedbackView());
      case AppRoutes.settings:
        return MaterialPageRoute(builder: (_) => const SettingsView());
      case AppRoutes.privacyPolicy:
        return MaterialPageRoute(builder: (_) => const PrivacyPolicyView());
      case AppRoutes.termsConditions:
        return MaterialPageRoute(builder: (_) => const TermsConditionsView());
      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(child: Text('No route defined for ${settings.name}')),
          ),
        );
    }
  }
}

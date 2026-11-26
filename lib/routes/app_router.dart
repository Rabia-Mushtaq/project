import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/models/stress_log_model.dart';
import '../data/models/task_model.dart';
import '../features/analytics/views/analytics_view.dart';
import '../features/analytics/views/history_view.dart';
import '../features/auth/controllers/auth_controller.dart';
import '../features/auth/views/login_view.dart';
import '../features/auth/views/register_view.dart';
import '../features/dashboard/views/dashboard_view.dart';
import '../features/dashboard/views/today_plan_view.dart';
import '../features/interventions/views/breathing_exercise_view.dart';
import '../features/interventions/views/recommendations_view.dart';
import '../features/navigation/views/main_shell_view.dart';
import '../features/onboarding/views/onboarding_view.dart';
import '../features/onboarding/views/splash_view.dart';
import '../features/onboarding/views/welcome_view.dart';
import '../features/profile/views/feedback_view.dart';
import '../features/profile/views/privacy_policy_view.dart';
import '../features/profile/views/profile_view.dart';
import '../features/profile/views/settings_view.dart';
import '../features/profile/views/terms_conditions_view.dart';
import '../features/stress_assessment/views/assessment_result_view.dart';
import '../features/stress_assessment/views/pss4_survey_view.dart';
import '../features/stress_assessment/views/voice_recording_view.dart';
import '../features/tasks/views/task_detail_view.dart';
import '../features/tasks/views/tasks_view.dart';
import 'app_routes.dart';

class AppRouter {
  static const _publicRoutes = {
    AppRoutes.splash, AppRoutes.onboarding, AppRoutes.welcome, AppRoutes.login, AppRoutes.register,
    AppRoutes.privacyPolicy, AppRoutes.termsConditions,
  };

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    return MaterialPageRoute(builder: (context) {
      final auth = context.read<AuthController>();
      final name = settings.name ?? AppRoutes.splash;
      final isPublic = _publicRoutes.contains(name);
      if (auth.status == AuthStatus.unknown) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (!isPublic && !auth.isAuthenticated) {
        return const LoginView();
      }
      if ((name == AppRoutes.login || name == AppRoutes.register || name == AppRoutes.welcome) && auth.isAuthenticated) {
        return const MainShellView();
      }
      switch (name) {
      case AppRoutes.splash:
        return const SplashView();
      case AppRoutes.onboarding:
        return const OnboardingView();
      case AppRoutes.welcome:
        return const WelcomeView();
      case AppRoutes.login:
        return const LoginView();
      case AppRoutes.register:
        return const RegisterView();
      case AppRoutes.mainShell:
        return const MainShellView();
      case AppRoutes.dashboard:
        return const DashboardView();
      case AppRoutes.todayPlan:
        return const TodayPlanView();
      case AppRoutes.voiceRecording:
        return const VoiceRecordingView();
      case AppRoutes.pss4Survey:
        return const Pss4SurveyView();
      case AppRoutes.assessmentResult:
        final args = settings.arguments;
        if (args is AssessmentResultArgs) {
          return AssessmentResultView(
            log: args.log,
            pss4Score: args.pss4Score,
          );
        }
        if (args is StressLogModel) {
          return AssessmentResultView(log: args);
        }
        if (args is int) {
          return AssessmentResultView(pss4Score: args);
        }
        return const AssessmentResultView();
      case AppRoutes.tasks:
        return const TasksView();
      case AppRoutes.taskDetail:
      case AppRoutes.focusTimer:
        final task = settings.arguments as TaskModel?;
        return TaskDetailView(task: task);
      case AppRoutes.analytics:
        return const AnalyticsView();
      case AppRoutes.history:
        return const HistoryView();
      case AppRoutes.recommendations:
        return const RecommendationsView();
      case AppRoutes.breathingExercise:
        return const BreathingExerciseView();
      case AppRoutes.profile:
        return const ProfileView();
      case AppRoutes.feedback:
        return const FeedbackView();
      case AppRoutes.settings:
        return const SettingsView();
      case AppRoutes.privacyPolicy:
        return const PrivacyPolicyView();
      case AppRoutes.termsConditions:
        return const TermsConditionsView();
      default:
        return Scaffold(body: Center(child: Text('No route: $name')));
      }
    });
  }
}

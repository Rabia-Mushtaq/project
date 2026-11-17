import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/daily_plan_repository.dart';
import 'data/repositories/feedback_repository.dart';
import 'data/repositories/productivity_repository.dart';
import 'data/repositories/stress_repository.dart';
import 'data/repositories/task_repository.dart';
import 'data/services/api_service.dart';
import 'features/analytics/controllers/analytics_controller.dart';
import 'features/auth/controllers/auth_controller.dart';
import 'features/dashboard/controllers/daily_plan_controller.dart';
import 'features/dashboard/controllers/dashboard_controller.dart';
import 'features/profile/controllers/profile_controller.dart';
import 'features/stress_assessment/controllers/stress_assessment_controller.dart';
import 'features/tasks/controllers/task_controller.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Instantiate API service
  final apiService = ApiService();

  // Instantiate repositories with backend integration
  final authRepo = AuthRepository();
  final taskRepo = TaskRepository(apiService: apiService);
  final stressRepo = StressRepository();
  final prodRepo = ProductivityRepository();
  final feedbackRepo = FeedbackRepository();
  final dailyPlanRepo = DailyPlanRepository();

  runApp(
    MultiProvider(
      providers: [
        // Services & Repositories
        Provider<ApiService>.value(value: apiService),
        Provider<AuthRepository>.value(value: authRepo),
        Provider<TaskRepository>.value(value: taskRepo),
        Provider<StressRepository>.value(value: stressRepo),
        Provider<ProductivityRepository>.value(value: prodRepo),
        Provider<FeedbackRepository>.value(value: feedbackRepo),
        Provider<DailyPlanRepository>.value(value: dailyPlanRepo),

        // Controllers
        ChangeNotifierProvider(create: (_) => AuthController(authRepo)),
        ChangeNotifierProvider(create: (_) => TaskController(taskRepo)),
        ChangeNotifierProvider(
          create: (context) => DailyPlanController(
            dailyPlanRepo,
            context.read<TaskController>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (context) => StressAssessmentController(
            stressRepo,
            apiService: apiService,
            dailyPlanController: context.read<DailyPlanController>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (context) => DashboardController(
            stressRepo: stressRepo,
            prodRepo: prodRepo,
            taskRepo: taskRepo,
            apiService: apiService,
            dailyPlanController: context.read<DailyPlanController>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              AnalyticsController(stressRepo: stressRepo, prodRepo: prodRepo),
        ),
        ChangeNotifierProvider(create: (_) => ProfileController(feedbackRepo)),
      ],
      child: const CogniVoiceApp(),
    ),
  );
}

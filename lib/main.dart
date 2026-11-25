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
import 'data/services/local_db_service.dart';
import 'data/services/sync_service.dart';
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

  final apiService = ApiService();
  final localDb = LocalDbService.instance;
  final authRepo = AuthRepository(apiService: apiService);
  final taskRepo = TaskRepository(apiService: apiService, localDb: localDb);
  final stressRepo = StressRepository(apiService: apiService, localDb: localDb);
  final prodRepo = ProductivityRepository();
  final feedbackRepo = FeedbackRepository(apiService: apiService, localDb: localDb);
  final dailyPlanRepo = DailyPlanRepository();
  final syncService = SyncService(taskRepository: taskRepo, stressRepository: stressRepo, feedbackRepository: feedbackRepo, dailyPlanRepository: dailyPlanRepo);
  final authController = AuthController(authRepo, taskRepository: taskRepo, stressRepository: stressRepo, feedbackRepository: feedbackRepo, dailyPlanRepository: dailyPlanRepo, syncService: syncService);
  final taskController = TaskController(taskRepo);
  final dailyPlanController = DailyPlanController(dailyPlanRepo, taskController);
  final stressController = StressAssessmentController(stressRepo, apiService: apiService, dailyPlanController: dailyPlanController);
  final dashboardController = DashboardController(stressRepo: stressRepo, prodRepo: prodRepo, taskRepo: taskRepo, apiService: apiService, dailyPlanController: dailyPlanController);
  final analyticsController = AnalyticsController(stressRepo: stressRepo, prodRepo: prodRepo);
  final profileController = ProfileController(feedbackRepo);
  authController.addListener(() {
    final uid = authController.user?.userId ?? '';
    taskRepo.setUserId(uid);
    stressRepo.setUserId(uid);
    feedbackRepo.setUserId(uid);
    dailyPlanRepo.setUserId(uid);
    if (uid.isNotEmpty) {
      taskController.loadTasks();
      dailyPlanController.load();
      profileController.loadFeedbacks();
      dashboardController.refresh();
      analyticsController.loadData();
    }
  });
  await authController.restoreSession();

  runApp(
    MultiProvider(
      providers: [
        Provider<ApiService>.value(value: apiService),
        Provider<AuthRepository>.value(value: authRepo),
        Provider<TaskRepository>.value(value: taskRepo),
        Provider<StressRepository>.value(value: stressRepo),
        Provider<ProductivityRepository>.value(value: prodRepo),
        Provider<FeedbackRepository>.value(value: feedbackRepo),
        Provider<DailyPlanRepository>.value(value: dailyPlanRepo),
        Provider<SyncService>.value(value: syncService),
        ChangeNotifierProvider<AuthController>.value(value: authController),
        ChangeNotifierProvider<TaskController>.value(value: taskController),
        ChangeNotifierProvider<DailyPlanController>.value(value: dailyPlanController),
        ChangeNotifierProvider<StressAssessmentController>.value(value: stressController),
        ChangeNotifierProvider<DashboardController>.value(value: dashboardController),
        ChangeNotifierProvider<AnalyticsController>.value(value: analyticsController),
        ChangeNotifierProvider<ProfileController>.value(value: profileController),
      ],
      child: const CogniVoiceApp(),
    ),
  );
}

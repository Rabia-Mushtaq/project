import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:cognivoice/app.dart';
import 'package:cognivoice/data/repositories/auth_repository.dart';
import 'package:cognivoice/data/repositories/feedback_repository.dart';
import 'package:cognivoice/data/repositories/productivity_repository.dart';
import 'package:cognivoice/data/repositories/stress_repository.dart';
import 'package:cognivoice/data/repositories/task_repository.dart';
import 'package:cognivoice/features/analytics/controllers/analytics_controller.dart';
import 'package:cognivoice/features/auth/controllers/auth_controller.dart';
import 'package:cognivoice/features/dashboard/controllers/dashboard_controller.dart';
import 'package:cognivoice/features/profile/controllers/profile_controller.dart';
import 'package:cognivoice/features/stress_assessment/controllers/stress_assessment_controller.dart';
import 'package:cognivoice/features/tasks/controllers/task_controller.dart';

void main() {
  testWidgets('CogniVoice app smoke test', (WidgetTester tester) async {
    final authRepo = AuthRepository();
    final taskRepo = TaskRepository();
    final stressRepo = StressRepository();
    final prodRepo = ProductivityRepository();
    final feedbackRepo = FeedbackRepository();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AuthRepository>.value(value: authRepo),
          Provider<TaskRepository>.value(value: taskRepo),
          Provider<StressRepository>.value(value: stressRepo),
          Provider<ProductivityRepository>.value(value: prodRepo),
          Provider<FeedbackRepository>.value(value: feedbackRepo),
          ChangeNotifierProvider(create: (_) => AuthController(authRepo)),
          ChangeNotifierProvider(create: (_) => TaskController(taskRepo)),
          ChangeNotifierProvider(create: (_) => StressAssessmentController(stressRepo)),
          ChangeNotifierProvider(
            create: (_) => DashboardController(
              stressRepo: stressRepo,
              prodRepo: prodRepo,
              taskRepo: taskRepo,
            ),
          ),
          ChangeNotifierProvider(
            create: (_) => AnalyticsController(
              stressRepo: stressRepo,
              prodRepo: prodRepo,
            ),
          ),
          ChangeNotifierProvider(create: (_) => ProfileController(feedbackRepo)),
        ],
        child: const CogniVoiceApp(),
      ),
    );

    // Initial frame
    await tester.pump();
    expect(find.byType(CogniVoiceApp), findsOneWidget);

    // Advance past splash transition
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pump(const Duration(milliseconds: 500));
  });
}

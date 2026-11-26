import 'package:cognivoice/data/models/daily_plan_model.dart';
import 'package:cognivoice/data/models/task_model.dart';
import 'package:cognivoice/data/models/user_model.dart';
import 'package:cognivoice/data/repositories/auth_repository.dart';
import 'package:cognivoice/data/repositories/daily_plan_repository.dart';
import 'package:cognivoice/data/repositories/task_repository.dart';
import 'package:cognivoice/data/services/api_service.dart';
import 'package:cognivoice/data/services/token_storage.dart';
import 'package:cognivoice/features/analytics/views/analytics_view.dart';
import 'package:cognivoice/features/analytics/views/history_view.dart';
import 'package:cognivoice/features/analytics/widgets/stress_trend_card.dart';
import 'package:cognivoice/features/auth/controllers/auth_controller.dart';
import 'package:cognivoice/features/dashboard/controllers/daily_plan_controller.dart';
import 'package:cognivoice/features/tasks/controllers/task_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('AnalyticsView shows monthly stress and productivity graphs', (
    tester,
  ) async {
    final repo = _seededRepository();

    await tester.pumpWidget(_buildTestApp(const AnalyticsView(), repo));
    await tester.pumpAndSettle();

    expect(find.text('Monthly Graphs'), findsOneWidget);
    expect(find.text('Monthly Stress Graph'), findsOneWidget);
    expect(find.text('Monthly Productivity Graph'), findsOneWidget);
  });

  testWidgets('HistoryView shows day-wise stress and productivity details', (
    tester,
  ) async {
    final repo = _seededRepository();

    await tester.pumpWidget(_buildTestApp(const HistoryView(), repo));
    await tester.pumpAndSettle();

    expect(find.text('Stress by Day'), findsOneWidget);
    expect(find.text('Low Stress'), findsWidgets);
    expect(find.textContaining('Time:'), findsWidgets);
    expect(find.textContaining('Confidence: 90.0%'), findsOneWidget);

    await tester.tap(find.text('Productivity by Day'));
    await tester.pumpAndSettle();

    expect(find.text('Score: 72.5/100'), findsOneWidget);
    expect(find.text('Label: Optimal'), findsNWidgets(2));
    expect(find.text('Completed Tasks: 3'), findsOneWidget);
  });

  testWidgets('Trend card keeps empty date slots without overflow', (
    tester,
  ) async {
    final dates = [
      DateTime(2026, 1, 1),
      DateTime(2026, 1, 2),
      DateTime(2026, 1, 3),
    ];
    final metrics = [
      DailyMetric(
        date: dates[0],
        stressLabel: 'Low Stress',
        stressConfidence: 70.0,
      ),
      DailyMetric(
        date: dates[2],
        stressLabel: 'High Stress',
        stressConfidence: 90.0,
      ),
    ];

    await tester.binding.setSurfaceSize(const Size(320, 700));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: StressTrendCard(
              metrics: metrics,
              dates: dates,
              useDayNumbers: true,
              title: 'Gap Test',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Gap Test'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.binding.setSurfaceSize(null);
  });
}

Widget _buildTestApp(Widget child, DailyPlanRepository dailyPlanRepo) {
  final taskRepo = _FakeTaskRepository();
  final authRepo = _FakeAuthRepository();
  final authController = AuthController(authRepo)..restoreSession();
  return MultiProvider(
    providers: [
      Provider<AuthRepository>.value(value: authRepo),
      ChangeNotifierProvider<AuthController>.value(value: authController),
      ChangeNotifierProvider(create: (_) => TaskController(taskRepo)),
      ChangeNotifierProvider(
        create: (context) =>
            DailyPlanController(dailyPlanRepo, context.read<TaskController>()),
      ),
    ],
    child: MaterialApp(home: child),
  );
}

DailyPlanRepository _seededRepository() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final firstOfMonth = DateTime(now.year, now.month, 1);
  return _SeededDailyPlanRepository(
    DailyPlanState.today().copyWith(
      metrics: [
        DailyMetric(
          date: firstOfMonth,
          stressLabel: 'Medium Stress',
          stressConfidence: 70.0,
          stressRecordedAt: DateTime(now.year, now.month, 1, 10, 15),
          productivityScore: 55.0,
          productivityLabel: 'Optimal',
          completedTasks: 1,
        ),
        DailyMetric(
          date: today,
          stressLabel: 'Low Stress',
          stressConfidence: 90.0,
          stressRecordedAt: DateTime(now.year, now.month, now.day, 9, 30),
          productivityScore: 72.5,
          productivityLabel: 'Optimal',
          completedTasks: 3,
        ),
      ],
    ),
  );
}

class _SeededDailyPlanRepository extends DailyPlanRepository {
  final DailyPlanState seededState;

  _SeededDailyPlanRepository(this.seededState);

  @override
  Future<DailyPlanState> load() async => seededState;

  @override
  Future<DailyPlanState> save(DailyPlanState state) async => state;
}

class _FakeTaskRepository extends TaskRepository {
  @override
  Future<List<TaskModel>> getTasks({
    String? query,
    TaskDifficulty? difficulty,
    String? priority,
    TaskStatus? status,
  }) async => [];
}

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository() : super(apiService: ApiService(), tokenStorage: TokenStorage(memory: {'cognivoice_access_token': 'test'}));
  @override
  Future<bool> hasToken() async => true;
  @override
  Future<UserModel> me() async => UserModel(userId: '1', email: 'test@cognivoice.app', fullName: 'Test User', role: 'user', isActive: true, createdAt: '2026-01-01T00:00:00Z');
  @override
  Future<void> logout() async {}
}



import 'dart:async';
import 'dart:io';

import 'package:cognivoice/data/models/daily_plan_model.dart';
import 'package:cognivoice/data/models/task_model.dart';
import 'package:cognivoice/data/repositories/daily_plan_repository.dart';
import 'package:cognivoice/data/repositories/task_repository.dart';
import 'package:cognivoice/data/services/api_service.dart';
import 'package:cognivoice/features/dashboard/controllers/daily_plan_controller.dart';
import 'package:cognivoice/features/dashboard/views/today_plan_view.dart';
import 'package:cognivoice/routes/app_routes.dart';
import 'package:cognivoice/features/tasks/controllers/task_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  setUpAll(() {
    HttpOverrides.global = _TestHttpOverrides();
  });

  tearDownAll(() {
    HttpOverrides.global = null;
  });

  testWidgets('DailyPlanController tracks setup steps and trend metrics', (
    tester,
  ) async {
    final apiService = ApiService();
    final taskController = TaskController(
      TaskRepository(apiService: apiService),
    );
    final repo = _InMemoryDailyPlanRepository();
    final controller = DailyPlanController(repo, taskController);

    await controller.load();
    expect(controller.displayStressLabel, '---');
    expect(controller.displayStressConfidence, '---');
    expect(controller.completedStepCount, 0);
    expect(controller.setupComplete, isFalse);

    await controller.markStressChecked(label: 'Low Stress', confidence: 92.5);
    expect(controller.displayStressLabel, 'Low Stress');
    expect(controller.displayStressConfidence, '92.5%');

    await controller.markQuestionnaireDone(score: 6);
    await controller.savePlan(['task_1']);

    expect(controller.completedStepCount, 3);
    expect(controller.setupComplete, isTrue);
    expect(controller.taskIds, ['task_1']);

    await controller.recordProductivity(
      score: 75.0,
      label: 'Optimal',
      completedTasks: 4,
    );
    final metrics = controller.metrics;
    expect(metrics.length, 1);
    expect(metrics.first.stressValue, 20);
    expect(metrics.first.stressLabel, 'Low Stress');
    expect(metrics.first.stressRecordedAt, isNotNull);
    expect(metrics.first.productivityScore, 75.0);
    expect(metrics.first.productivityLabel, 'Optimal');
    expect(metrics.first.completedTasks, 4);

    final restored = DailyMetric.fromJson(metrics.first.toJson());
    expect(restored.stressRecordedAt, isNotNull);
    expect(restored.completedTasks, 4);

    controller.dispose();
    taskController.dispose();
  });

  testWidgets('TodayPlanView shows previous and today pending tasks', (
    tester,
  ) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final taskRepo = _SeededTaskRepository([
      _task('today_pending', dueDate: today.add(const Duration(hours: 9))),
      _task('previous_pending', dueDate: today.subtract(const Duration(days: 1))),
      _task('future_pending', dueDate: today.add(const Duration(days: 1))),
      _task('undated_pending'),
      _task(
        'today_completed',
        dueDate: today.add(const Duration(hours: 10)),
        status: TaskStatus.completed,
      ),
    ]);
    final taskController = TaskController(taskRepo);
    await taskController.loadTasks();
    final dailyPlanController = DailyPlanController(
      _InMemoryDailyPlanRepository(),
      taskController,
    );
    await dailyPlanController.load();

    await tester.pumpWidget(
      MaterialApp(
        routes: {
          AppRoutes.tasks: (_) => const Scaffold(body: Text('Tasks Screen')),
        },
        home: MultiProvider(
          providers: [
            ChangeNotifierProvider<TaskController>.value(value: taskController),
            ChangeNotifierProvider<DailyPlanController>.value(
              value: dailyPlanController,
            ),
          ],
          child: const TodayPlanView(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('today_pending'), findsOneWidget);
    expect(find.text('previous_pending'), findsOneWidget);
    expect(find.text('future_pending'), findsNothing);
    expect(find.text('undated_pending'), findsNothing);
    expect(find.text('today_completed'), findsNothing);
    expect(find.text('Add a new task for today'), findsNothing);

    dailyPlanController.dispose();
    taskController.dispose();
  });

  testWidgets('TodayPlanView shows empty state and disables save', (
    tester,
  ) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final taskRepo = _SeededTaskRepository([
      _task('future_pending', dueDate: today.add(const Duration(days: 1))),
    ]);
    final taskController = TaskController(taskRepo);
    await taskController.loadTasks();
    final dailyPlanController = DailyPlanController(
      _InMemoryDailyPlanRepository(),
      taskController,
    );
    await dailyPlanController.load();

    await tester.pumpWidget(
      MaterialApp(
        routes: {
          AppRoutes.tasks: (_) => const Scaffold(body: Text('Tasks Screen')),
        },
        home: MultiProvider(
          providers: [
            ChangeNotifierProvider<TaskController>.value(value: taskController),
            ChangeNotifierProvider<DailyPlanController>.value(
              value: dailyPlanController,
            ),
          ],
          child: const TodayPlanView(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Go to Task Manager'), findsOneWidget);
    expect(find.text('Add a new task for today'), findsNothing);
    final saveButton = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Save today plan'),
    );
    expect(saveButton.onPressed, isNull);

    await tester.tap(find.text('Go to Task Manager'));
    await tester.pumpAndSettle();
    expect(find.text('Tasks Screen'), findsOneWidget);

    dailyPlanController.dispose();
    taskController.dispose();
  });
}

TaskModel _task(
  String id, {
  DateTime? dueDate,
  TaskStatus status = TaskStatus.todo,
}) {
  return TaskModel(
    taskId: id,
    title: id,
    description: '',
    difficulty: TaskDifficulty.medium,
    status: status,
    dueDate: dueDate,
    createdAt: DateTime.now(),
  );
}

class _SeededTaskRepository extends TaskRepository {
  final List<TaskModel> seededTasks;

  _SeededTaskRepository(this.seededTasks);

  @override
  Future<List<TaskModel>> getTasks({
    String? query,
    TaskDifficulty? difficulty,
    String? priority,
    TaskStatus? status,
  }) async => seededTasks;
}

class _InMemoryDailyPlanRepository extends DailyPlanRepository {
  DailyPlanState _state = DailyPlanState.today();

  @override
  Future<DailyPlanState> load() async => _state;

  @override
  Future<DailyPlanState> save(DailyPlanState state) async {
    _state = state;
    return state;
  }
}

class _TestHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _MockHttpClient();
}

class _MockHttpClient extends Fake implements HttpClient {
  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _MockHttpClientRequest();
}

class _MockHttpClientRequest extends Fake implements HttpClientRequest {
  @override
  final HttpHeaders headers = _MockHttpHeaders();

  @override
  Future<HttpClientResponse> close() async => _MockHttpClientResponse();
}

class _MockHttpHeaders extends Fake implements HttpHeaders {
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}
}

class _MockHttpClientResponse extends Fake implements HttpClientResponse {
  @override
  int get statusCode => 200;

  @override
  int get contentLength => 0;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return const Stream<List<int>>.empty().listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }
}



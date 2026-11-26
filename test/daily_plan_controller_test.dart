import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:cognivoice/data/models/acoustic_feature_model.dart';
import 'package:cognivoice/data/models/daily_plan_model.dart';
import 'package:cognivoice/data/models/stress_log_model.dart';
import 'package:cognivoice/data/models/task_model.dart';
import 'package:cognivoice/data/repositories/daily_plan_repository.dart';
import 'package:cognivoice/data/repositories/stress_repository.dart';
import 'package:cognivoice/data/repositories/task_repository.dart';
import 'package:cognivoice/data/services/api_service.dart';
import 'package:cognivoice/features/dashboard/controllers/daily_plan_controller.dart';
import 'package:cognivoice/features/dashboard/views/today_plan_view.dart';
import 'package:cognivoice/features/stress_assessment/controllers/stress_assessment_controller.dart';
import 'package:cognivoice/features/stress_assessment/views/pss4_survey_view.dart';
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

  testWidgets('Graph metrics are scoped to current week and month', (
    tester,
  ) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final sixDaysAgo = today.subtract(const Duration(days: 6));
    final sevenDaysAgo = today.subtract(const Duration(days: 7));
    final previousMonth = DateTime(now.year, now.month - 1, 15);
    final tomorrow = today.add(const Duration(days: 1));
    final repo = _InMemoryDailyPlanRepository(
      DailyPlanState.today().copyWith(
        metrics: [
          _metric(sixDaysAgo, 'Low Stress', 60.0),
          _metric(today, 'Medium Stress', 70.0),
          _metric(sevenDaysAgo, 'High Stress', 80.0),
          _metric(previousMonth, 'High Stress', 90.0),
          _metric(tomorrow, 'High Stress', 95.0),
        ],
      ),
    );
    final taskController = TaskController(_SeededTaskRepository([]));
    final controller = DailyPlanController(repo, taskController);
    await controller.load();

    expect(controller.weeklyDates, hasLength(7));
    expect(controller.weeklyDates.last, today);
    expect(
      controller.weeklyMetrics.map((metric) => metric.date),
      [sixDaysAgo, today],
    );

    expect(controller.monthlyDates.last, today);
    expect(
      controller.monthlyMetrics.map((metric) => metric.date),
      contains(today),
    );
    expect(
      controller.monthlyMetrics.map((metric) => metric.date),
      isNot(contains(previousMonth)),
    );
    expect(
      controller.monthlyMetrics.map((metric) => metric.date),
      isNot(contains(tomorrow)),
    );

    await controller.markStressChecked(label: 'High Stress', confidence: 99.0);
    final todayMetrics = controller.metrics
        .where(
          (metric) =>
              metric.date.year == today.year &&
              metric.date.month == today.month &&
              metric.date.day == today.day,
        )
        .toList();
    expect(todayMetrics, hasLength(1));
    expect(todayMetrics.first.stressLabel, 'High Stress');
    expect(todayMetrics.first.stressConfidence, 99.0);

    controller.dispose();
    taskController.dispose();
  });

  testWidgets('Voice analysis saves a stress log without PSS-4 score', (
    tester,
  ) async {
    final stressRepo = _FakeStressRepository();
    final taskController = TaskController(_SeededTaskRepository([]));
    final dailyPlan = DailyPlanController(
      _InMemoryDailyPlanRepository(),
      taskController,
    );
    await dailyPlan.load();
    final controller = StressAssessmentController(
      stressRepo,
      apiService: _FakePredictionApiService(),
      dailyPlanController: dailyPlan,
    );

    await controller.submitAudioToBackend();

    expect(controller.recordingState, RecordingState.completed);
    expect(stressRepo.saved, hasLength(1));
    expect(stressRepo.saved.single.stressLabel, 'High Stress');
    expect(stressRepo.saved.single.pss4Score, isNull);
    expect(dailyPlan.displayStressLabel, 'High Stress');
    expect(dailyPlan.displayStressConfidence, '88.0%');
    expect(dailyPlan.metrics, hasLength(1));

    controller.dispose();
    dailyPlan.dispose();
    taskController.dispose();
  });

  testWidgets('PSS-4 calculation does not create a stress log', (tester) async {
    final stressRepo = _FakeStressRepository();
    final taskController = TaskController(_SeededTaskRepository([]));
    final dailyPlan = DailyPlanController(
      _InMemoryDailyPlanRepository(),
      taskController,
    );
    await dailyPlan.load();
    final controller = StressAssessmentController(
      stressRepo,
      dailyPlanController: dailyPlan,
    );
    controller.setMode(AssessmentMode.surveyOnly);

    await tester.pumpWidget(
      MaterialApp(
        routes: {
          AppRoutes.assessmentResult: (_) =>
              const Scaffold(body: Text('Result Screen')),
        },
        home: MultiProvider(
          providers: [
            ChangeNotifierProvider<StressAssessmentController>.value(
              value: controller,
            ),
            ChangeNotifierProvider<DailyPlanController>.value(value: dailyPlan),
          ],
          child: const Pss4SurveyView(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Calculate Stress Score'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Calculate Stress Score'));
    await tester.pumpAndSettle();

    expect(find.text('Result Screen'), findsOneWidget);
    expect(stressRepo.saved, isEmpty);
    expect(dailyPlan.questionnaireDone, isTrue);
    expect(dailyPlan.state.questionnaireScore, controller.pss4TotalScore);
    expect(dailyPlan.displayStressLabel, '---');

    controller.dispose();
    dailyPlan.dispose();
    taskController.dispose();
  });
}

DailyMetric _metric(
  DateTime date,
  String label,
  double confidence,
) {
  return DailyMetric(
    date: date,
    stressLabel: label,
    stressConfidence: confidence,
    stressRecordedAt: date,
  );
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
  _InMemoryDailyPlanRepository([DailyPlanState? initialState])
      : _state = initialState ?? DailyPlanState.today();

  DailyPlanState _state;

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

class _FakePredictionApiService extends ApiService {
  @override
  Future<Map<String, dynamic>> predictStress({
    String? audioFilePath,
    Uint8List? audioBytes,
    String filename = 'audio_sample.wav',
  }) async {
    return {'stress_label': 'High Stress', 'confidence_score': 88.0};
  }
}

class _FakeStressRepository extends StressRepository {
  final List<StressLogModel> saved = [];

  @override
  Future<StressLogModel> saveStressLog(StressLogModel log) async {
    saved.add(log);
    return log;
  }

  @override
  Future<AcousticFeatureModel> extractAcousticFeatures({
    required int durationSeconds,
  }) async {
    return AcousticFeatureModel(
      featureId: 'fake_features',
      jitterPercent: 1.0,
      shimmerPercent: 2.0,
      pitchF0Hz: 180.0,
      mfccList: List<double>.filled(13, 0),
      energy: 0.7,
      noiseFloor: 30.0,
      transcript: 'Fake transcription',
    );
  }
}



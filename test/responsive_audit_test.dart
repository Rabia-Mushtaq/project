import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:cognivoice/data/models/feedback_model.dart';
import 'package:cognivoice/data/models/stress_log_model.dart';
import 'package:cognivoice/data/models/user_model.dart';
import 'package:cognivoice/data/repositories/auth_repository.dart';
import 'package:cognivoice/data/repositories/daily_plan_repository.dart';
import 'package:cognivoice/data/repositories/feedback_repository.dart';
import 'package:cognivoice/data/repositories/productivity_repository.dart';
import 'package:cognivoice/data/repositories/stress_repository.dart';
import 'package:cognivoice/data/repositories/task_repository.dart';
import 'package:cognivoice/data/services/api_service.dart';
import 'package:cognivoice/data/services/token_storage.dart';
import 'package:cognivoice/features/analytics/controllers/analytics_controller.dart';
import 'package:cognivoice/features/analytics/views/analytics_view.dart';
import 'package:cognivoice/features/analytics/views/history_view.dart';
import 'package:cognivoice/features/auth/controllers/auth_controller.dart';
import 'package:cognivoice/features/dashboard/controllers/daily_plan_controller.dart';
import 'package:cognivoice/features/dashboard/controllers/dashboard_controller.dart';
import 'package:cognivoice/features/dashboard/views/dashboard_view.dart';
import 'package:cognivoice/features/interventions/views/breathing_exercise_view.dart';
import 'package:cognivoice/features/interventions/views/recommendations_view.dart';
import 'package:cognivoice/features/profile/controllers/profile_controller.dart';
import 'package:cognivoice/features/profile/views/feedback_view.dart';
import 'package:cognivoice/features/profile/views/profile_view.dart';
import 'package:cognivoice/features/profile/views/settings_view.dart';
import 'package:cognivoice/features/stress_assessment/controllers/stress_assessment_controller.dart';
import 'package:cognivoice/features/stress_assessment/views/assessment_result_view.dart';
import 'package:cognivoice/features/stress_assessment/views/pss4_survey_view.dart';
import 'package:cognivoice/features/stress_assessment/views/voice_recording_view.dart';
import 'package:cognivoice/features/tasks/controllers/task_controller.dart';
import 'package:cognivoice/features/tasks/views/task_detail_view.dart';
import 'package:cognivoice/features/tasks/views/tasks_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  setUpAll(() {
    HttpOverrides.global = _AuditHttpOverrides();
  });

  tearDownAll(() {
    HttpOverrides.global = null;
  });

  final screens = <String, Widget>{
    'DashboardView': const DashboardView(),
    'VoiceRecordingView': const VoiceRecordingView(),
    'Pss4SurveyView': const Pss4SurveyView(),
    'AssessmentResultView': AssessmentResultView(
      log: StressLogModel(
        stressId: 'audit',
        stressLabel: 'Moderate Stress',
        confidenceScore: 0.75,
        jitterVal: 1.0,
        shimmerVal: 2.0,
        pitchF0: 150,
        transcript: 'audit',
        pss4Score: 8,
        dateTime: DateTime(2026, 1, 1),
      ),
    ),
    'TasksView': const TasksView(),
    'TaskDetailView': const TaskDetailView(),
    'AnalyticsView': const AnalyticsView(),
    'HistoryView': const HistoryView(),
    'RecommendationsView': const RecommendationsView(),
    'BreathingExerciseView': const BreathingExerciseView(),
    'ProfileView': const ProfileView(),
    'FeedbackView': const FeedbackView(),
    'SettingsView': const SettingsView(),
  };

  for (final entry in screens.entries) {
    testWidgets('${entry.key} has no overflow at 320x700', (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildApp(entry.value));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 100));

      final errors = <String>[];
      Object? exception;
      while ((exception = tester.takeException()) != null) {
        errors.add(exception.toString());
      }
      final overflows = errors.where((e) => e.contains('overflowed')).toList();
      expect(overflows, isEmpty, reason: '${entry.key} overflows: $overflows');

      if (entry.key == 'AnalyticsView') {
        expect(find.text('Yerkes-Dodson Inverted-U Curve'), findsNothing);
        expect(find.text('Cognitive State Distribution'), findsNothing);
        expect(find.text('Stress and Productivity Graphs'), findsOneWidget);
        expect(find.text('Monthly Stress Graph'), findsOneWidget);
        expect(find.text('Monthly Productivity Graph'), findsOneWidget);
      }

      if (entry.key == 'HistoryView') {
        expect(find.text('Stress by Day'), findsOneWidget);
        expect(find.text('Productivity by Day'), findsOneWidget);
      }

      if (entry.key == 'Pss4SurveyView') {
        expect(find.text('Never (0)'), findsNWidgets(2));
        expect(find.text('Very Often (4)'), findsNWidgets(2));
        expect(find.text('Never (4)'), findsNWidgets(2));
        expect(find.text('Very Often (0)'), findsNWidgets(2));
      }

      if (entry.key == 'AssessmentResultView') {
        expect(find.text('Questionnaire Result'), findsOneWidget);
        expect(find.text('Breathing and Coping Mechanism'), findsOneWidget);
        expect(find.text('Data Triangulation Summary'), findsNothing);
      }

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }

  testWidgets('VoiceRecordingView text cards have no overflow at 320x700', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final stressRepo = _AuditStressRepository();
    final stressController = StressAssessmentController(
      stressRepo,
      apiService: _AuditPredictionApiService(),
    );

    await tester.pumpWidget(
      _buildApp(const VoiceRecordingView(), stressController: stressController),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('I Understand & Continue'));
    await tester.pumpAndSettle();
    await stressController.debugSubmitAudioBytes(_testAudioBytes);
    await tester.pumpAndSettle();

    final errors = <String>[];
    Object? exception;
    while ((exception = tester.takeException()) != null) {
      errors.add(exception.toString());
    }
    final overflows = errors.where((e) => e.contains('overflowed')).toList();
    expect(overflows, isEmpty, reason: 'Voice text cards overflow: $overflows');
    expect(find.text('Transcribed Text'), findsOneWidget);
    expect(find.text('Text Stress Result'), findsOneWidget);
    expect(
      find.textContaining('Keyword fallback was used'),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}

final Uint8List _testAudioBytes = Uint8List.fromList(
  List<int>.generate(256, (i) => i % 256),
);

Widget _buildApp(
  Widget screen, {
  ApiService? apiService,
  StressRepository? stressRepository,
  StressAssessmentController? stressController,
}) {
  final api = apiService ?? ApiService();
  final authRepo = _FakeAuthRepository();
  final authController = AuthController(authRepo)..restoreSession();
  final taskRepo = TaskRepository(apiService: api);
  final stressRepo = stressRepository ?? StressRepository();
  final prodRepo = ProductivityRepository();
  final feedbackRepo = _FakeFeedbackRepository();
  final dailyPlanRepo = DailyPlanRepository();

  return MultiProvider(
    providers: [
      Provider<ApiService>.value(value: api),
      Provider<AuthRepository>.value(value: authRepo),
      Provider<TaskRepository>.value(value: taskRepo),
      Provider<StressRepository>.value(value: stressRepo),
      Provider<ProductivityRepository>.value(value: prodRepo),
      Provider<FeedbackRepository>.value(value: feedbackRepo),
      Provider<DailyPlanRepository>.value(value: dailyPlanRepo),
      ChangeNotifierProvider<AuthController>.value(value: authController),
      ChangeNotifierProvider(create: (_) => TaskController(taskRepo)),
      ChangeNotifierProvider(
        create: (context) =>
            DailyPlanController(dailyPlanRepo, context.read<TaskController>()),
      ),
      ChangeNotifierProvider(
        create: (context) =>
            stressController ??
            StressAssessmentController(
              stressRepo,
              apiService: api,
              dailyPlanController: context.read<DailyPlanController>(),
            ),
      ),
      ChangeNotifierProvider(
        create: (context) => DashboardController(
          stressRepo: stressRepo,
          prodRepo: prodRepo,
          taskRepo: taskRepo,
          apiService: api,
          dailyPlanController: context.read<DailyPlanController>(),
        ),
      ),
      ChangeNotifierProvider(
        create: (_) =>
            AnalyticsController(stressRepo: stressRepo, prodRepo: prodRepo),
      ),
      ChangeNotifierProvider(create: (_) => ProfileController(feedbackRepo)),
    ],
    child: MaterialApp(home: screen),
  );
}

class _AuditHttpOverrides extends HttpOverrides {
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

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository() : super(apiService: ApiService(), tokenStorage: TokenStorage(memory: {'cognivoice_access_token': 'test'}));
  @override
  Future<bool> hasToken() async => false;
  @override
  Future<UserModel> me() async => UserModel(userId: '1', email: 'test@cognivoice.app', fullName: 'Test User', role: 'user', isActive: true, createdAt: '2026-01-01T00:00:00Z');
  @override
  Future<void> logout() async {}
}

class _FakeFeedbackRepository extends FeedbackRepository {
  @override
  Future<List<FeedbackModel>> getFeedbacks() async => [];
}

class _AuditStressRepository extends StressRepository {
  @override
  Future<List<StressLogModel>> getStressLogs() async => [];

  @override
  Future<StressLogModel> saveStressLog(StressLogModel log) async => log;
}

class _AuditPredictionApiService extends ApiService {
  @override
  Future<Map<String, dynamic>> predictStress({
    String? audioFilePath,
    Uint8List? audioBytes,
    String filename = 'audio_sample.wav',
  }) async {
    return {
      'stress_label': 'High Stress',
      'confidence_score': 90.0,
      'transcript': 'I felt a little tense while preparing a long weekly report for work.',
      'text_stress_label': 'Medium Stress',
      'text_confidence_score': 82.0,
      'text_model_name': 'keyword_fallback',
    };
  }
}



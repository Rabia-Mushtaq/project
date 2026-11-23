import 'dart:async';
import 'dart:io';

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

      final errors = <String>[];
      final originalOnError = FlutterError.onError;
      FlutterError.onError = (details) => errors.add(details.toString());
      try {
        await tester.pumpWidget(_buildApp(entry.value));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 800));
        await tester.pump(const Duration(milliseconds: 100));
      } finally {
        FlutterError.onError = originalOnError;
      }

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
}

Widget _buildApp(Widget screen) {
  final apiService = ApiService();
  final authRepo = _FakeAuthRepository();
  final authController = AuthController(authRepo)..restoreSession();
  final taskRepo = TaskRepository(apiService: apiService);
  final stressRepo = StressRepository();
  final prodRepo = ProductivityRepository();
  final feedbackRepo = FeedbackRepository();
  final dailyPlanRepo = DailyPlanRepository();

  return MultiProvider(
    providers: [
      Provider<ApiService>.value(value: apiService),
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
  Future<bool> hasToken() async => true;
  @override
  Future<UserModel> me() async => UserModel(userId: '1', email: 'test@cognivoice.app', fullName: 'Test User', role: 'user', isActive: true, createdAt: '2026-01-01T00:00:00Z');
  @override
  Future<void> logout() async {}
}



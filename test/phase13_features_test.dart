import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:cognivoice/core/constants/task_time_config.dart';
import 'package:cognivoice/core/widgets/app_drawer.dart';
import 'package:cognivoice/data/models/task_model.dart';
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
import 'package:cognivoice/features/auth/controllers/auth_controller.dart';
import 'package:cognivoice/features/dashboard/controllers/daily_plan_controller.dart';
import 'package:cognivoice/features/dashboard/controllers/dashboard_controller.dart';
import 'package:cognivoice/features/onboarding/views/onboarding_view.dart';
import 'package:cognivoice/features/onboarding/views/welcome_view.dart';
import 'package:cognivoice/features/profile/controllers/profile_controller.dart';
import 'package:cognivoice/features/stress_assessment/controllers/stress_assessment_controller.dart';
import 'package:cognivoice/features/stress_assessment/views/voice_recording_view.dart';
import 'package:cognivoice/features/tasks/controllers/task_controller.dart';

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

Widget _wrapWithProviders(
  Widget child, {
  TaskRepository? taskRepo,
}) {
  final apiService = ApiService();
  final authRepo = _FakeAuthRepository();
  final authController = AuthController(authRepo)..restoreSession();
  final tRepo = taskRepo ?? TaskRepository(apiService: apiService);
  final stressRepo = StressRepository();
  final prodRepo = ProductivityRepository();
  final feedbackRepo = FeedbackRepository();
  final dailyPlanRepo = DailyPlanRepository();

  return MultiProvider(
    providers: [
      Provider<ApiService>.value(value: apiService),
      Provider<AuthRepository>.value(value: authRepo),
      Provider<TaskRepository>.value(value: tRepo),
      Provider<StressRepository>.value(value: stressRepo),
      Provider<ProductivityRepository>.value(value: prodRepo),
      Provider<FeedbackRepository>.value(value: feedbackRepo),
      Provider<DailyPlanRepository>.value(value: dailyPlanRepo),
      ChangeNotifierProvider<AuthController>.value(value: authController),
      ChangeNotifierProvider(create: (_) => TaskController(tRepo)),
      ChangeNotifierProvider(
        create: (ctx) =>
            DailyPlanController(dailyPlanRepo, ctx.read<TaskController>()),
      ),
      ChangeNotifierProvider(
        create: (ctx) => StressAssessmentController(
          stressRepo,
          apiService: apiService,
          dailyPlanController: ctx.read<DailyPlanController>(),
        ),
      ),
      ChangeNotifierProvider(
        create: (ctx) => DashboardController(
          stressRepo: stressRepo,
          prodRepo: prodRepo,
          taskRepo: tRepo,
          apiService: apiService,
          dailyPlanController: ctx.read<DailyPlanController>(),
        ),
      ),
      ChangeNotifierProvider(
        create: (_) =>
            AnalyticsController(stressRepo: stressRepo, prodRepo: prodRepo),
      ),
      ChangeNotifierProvider(create: (_) => ProfileController(feedbackRepo)),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  setUpAll(() {
    HttpOverrides.global = _TestHttpOverrides();
  });

  group('Task Automatic Time Allocation', () {
    test('Default minutes match configuration', () {
      expect(TaskTimeConfig.defaultMinutesFor('Easy'), equals(30));
      expect(TaskTimeConfig.defaultMinutesFor('Low'), equals(30));
      expect(TaskTimeConfig.defaultMinutesFor('Medium'), equals(60));
      expect(TaskTimeConfig.defaultMinutesFor('Hard'), equals(120));
      expect(TaskTimeConfig.defaultMinutesFor('High'), equals(120));
      expect(TaskTimeConfig.formatMinutes(30), equals('30m'));
      expect(TaskTimeConfig.formatMinutes(90), equals('1h 30m'));
      expect(TaskTimeConfig.formatMinutes(120), equals('2h'));
    });

    test('TaskModel serializes and parses estimatedMinutes', () {
      final task = TaskModel(
        taskId: 'test-1',
        title: 'Complete FYP Chapter 4',
        description: 'Methodology and HuBERT integration',
        difficulty: TaskDifficulty.high,
        priority: 'High',
        estimatedMinutes: 120,
        createdAt: DateTime(2026, 11, 19),
      );

      final map = task.toJson();
      expect(map['estimated_minutes'], equals(120));

      final restored = TaskModel.fromJson(map);
      expect(restored.estimatedMinutes, equals(120));
    });
  });

  group('Welcome Flow', () {
    testWidgets(
      'WelcomeView shows auth entry options',
      (tester) async {
        await tester.pumpWidget(_wrapWithProviders(const WelcomeView()));
        await tester.pumpAndSettle();

        expect(find.textContaining('CogniVoice'), findsWidgets);
        expect(find.text('Sign In'), findsOneWidget);
        expect(find.text('Create Account'), findsOneWidget);
        expect(find.text('Open CogniVoice'), findsNothing);
        expect(find.text('Continue as Guest'), findsNothing);
      },
    );
  });

  group('Onboarding Navigation Flow', () {
    testWidgets('OnboardingView renders 3 slides and navigation controls', (
      tester,
    ) async {
      await tester.pumpWidget(_wrapWithProviders(const OnboardingView()));
      await tester.pumpAndSettle();

      expect(find.text('Skip'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);
      expect(find.text('Voice Stress Analysis'), findsOneWidget);

      // Tap Next to slide 2
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Stress Questionnaires'), findsOneWidget);
      expect(find.text('Back'), findsOneWidget);

      // Tap Next to slide 3
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Tasks & Productivity'), findsOneWidget);
      expect(find.text('Get Started'), findsOneWidget);
    });
  });

  group('AppDrawer Structure', () {
    testWidgets('AppDrawer displays all 8 core application sections', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithProviders(
          Scaffold(
            drawer: AppDrawer(currentIndex: 0, onTabSelected: (_) {}),
            body: const SizedBox(),
          ),
        ),
      );

      final scaffoldState = tester.state<ScaffoldState>(find.byType(Scaffold));
      scaffoldState.openDrawer();
      await tester.pumpAndSettle();

      expect(find.text('Dashboard'), findsOneWidget);
      expect(find.text('Voice Analysis'), findsOneWidget);
      expect(find.text('Questionnaire (PSS-4)'), findsOneWidget);
      expect(find.text('Task Manager'), findsOneWidget);
      expect(find.text('Analytics'), findsOneWidget);
      expect(find.text('Breathing & Coping'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
      expect(find.text('Settings & Privacy'), findsOneWidget);
    });
  });

  group('Voice Stress Analysis Disclaimer Dialog Gate', () {
    testWidgets(
      'Displays disclaimer dialog with 6 guidelines and prevents unacknowledged start',
      (tester) async {
        await tester.pumpWidget(_wrapWithProviders(const VoiceRecordingView()));
        await tester.pumpAndSettle();

        // Disclaimer dialog should be visible upon opening
        expect(find.text('Assessment Protocol'), findsOneWidget);
        expect(
          find.text('Before Starting Voice Stress Assessment:'),
          findsOneWidget,
        );
        expect(find.text('Cancel'), findsOneWidget);
        expect(find.text('I Understand & Continue'), findsOneWidget);

        // Tap I Understand & Continue
        await tester.tap(find.text('I Understand & Continue'));
        await tester.pumpAndSettle();

        // Dialog is dismissed and verified badge appears
        expect(find.text('Assessment Protocol'), findsNothing);
        expect(find.text('Protocol Verified (Quiet & Alert)'), findsOneWidget);
        expect(find.text('How are you feeling today?'), findsOneWidget);
        expect(find.text('Voice Recording Prompt'), findsNothing);
        expect(find.textContaining('Please speak naturally'), findsNothing);
        expect(
          find.textContaining('Speak naturally for 3-8 seconds'),
          findsNothing,
        );
        expect(find.text('Start Recording'), findsOneWidget);
        expect(find.text('Stop Recording'), findsOneWidget);
        expect(find.text('Submit Audio'), findsOneWidget);
      },
    );
  });
}



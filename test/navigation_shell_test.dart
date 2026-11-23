import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:cognivoice/data/mock/mock_tasks.dart';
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
import 'package:cognivoice/features/navigation/views/main_shell_view.dart';
import 'package:cognivoice/features/profile/controllers/profile_controller.dart';
import 'package:cognivoice/features/stress_assessment/controllers/stress_assessment_controller.dart';
import 'package:cognivoice/features/tasks/controllers/task_controller.dart';
import 'package:cognivoice/routes/app_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  setUpAll(() => HttpOverrides.global = _ShellHttpOverrides());
  tearDownAll(() => HttpOverrides.global = null);

  testWidgets('Dashboard has no refresh button and shell has no bottom navigation', (tester) async {
    await tester.pumpWidget(_buildShell());
    await _pumpSettled(tester);

    expect(find.byTooltip('Refresh Dashboard'), findsNothing);
    expect(find.byIcon(Icons.refresh_rounded), findsNothing);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(BottomNavigationBar), findsNothing);
    expect(find.text('Voice Lab'), findsNothing);
    expect(find.text('Weekly History'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('Dashboard hides backend status and opens task manager from shortcut', (tester) async {
    await tester.pumpWidget(_buildShell());
    await _pumpSettled(tester);

    expect(find.text('Backend Live'), findsNothing);
    expect(find.text('Local Mock'), findsNothing);
    expect(find.text('Task Manager'), findsOneWidget);

    await tester.ensureVisible(find.text('Task Manager'));
    await _pumpSettled(tester);
    await tester.tap(find.text('Task Manager'));
    await _pumpSettled(tester);

    expect(find.text('CogniVoice Tasks'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('Dashboard Check stress opens Voice Recording with disclaimer', (tester) async {
    await tester.pumpWidget(_buildShell());
    await _pumpSettled(tester);

    expect(find.text('Check stress'), findsOneWidget);
    await tester.ensureVisible(find.text('Check stress'));
    await _pumpSettled(tester);
    await tester.tap(find.text('Check stress'));
    await _pumpSettled(tester);

    expect(find.text('Stress Predictor'), findsWidgets);
    expect(find.text('Assessment Protocol'), findsOneWidget);
    expect(find.text('I Understand & Continue'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  test('Mock task data is empty', () {
    expect(mockTasks, isEmpty);
  });

  test('Default theme is light', () {
    final profile = ProfileController(FeedbackRepository());
    expect(profile.themeMode, ThemeMode.light);
  });

  testWidgets('System back returns to dashboard from another section', (tester) async {
    await tester.pumpWidget(_buildShell());
    await _pumpSettled(tester);

    final scaffoldState = tester.state<ScaffoldState>(find.byType(Scaffold).first);
    scaffoldState.openDrawer();
    await _pumpSettled(tester);
    await tester.tap(find.text('Voice Analysis'));
    await _pumpSettled(tester);
    expect(find.text('Stress Predictor'), findsWidgets);
    expect(find.text('Assessment Protocol'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await _pumpSettled(tester);
    expect(find.text('Assessment Protocol'), findsNothing);

    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await _pumpSettled(tester);

    expect(find.text('Weekly History'), findsOneWidget);
    expect(find.text('Stress Predictor'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}

Future<void> _pumpSettled(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 800));
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 100));
}

Widget _buildShell() {
  final apiService = ApiService();
  final authRepo = _FakeAuthRepository();
  final authController = AuthController(authRepo);
  authController.restoreSession();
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
        create: (_) => AnalyticsController(stressRepo: stressRepo, prodRepo: prodRepo),
      ),
      ChangeNotifierProvider(create: (_) => ProfileController(feedbackRepo)),
    ],
    child: const MaterialApp(
      home: MainShellView(),
      onGenerateRoute: AppRouter.onGenerateRoute,
    ),
  );
}

class _ShellHttpOverrides extends HttpOverrides {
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
  Future<HttpClientResponse> close() async =>
      _MockHttpClientResponse(_transparentImage);
}

class _MockHttpHeaders extends Fake implements HttpHeaders {
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}
}

class _MockHttpClientResponse extends Fake implements HttpClientResponse {
  final List<int> bytes;

  _MockHttpClientResponse(this.bytes);

  @override
  int get statusCode => 200;

  @override
  int get contentLength => bytes.length;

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
    return Stream<List<int>>.value(bytes).listen(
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
  Future<UserModel> me() async => UserModel(
        userId: '1',
        email: 'test@cognivoice.app',
        fullName: 'Test User',
        role: 'user',
        isActive: true,
        createdAt: '2026-01-01T00:00:00Z',
      );

  @override
  Future<void> logout() async {}
}

final Uint8List _transparentImage = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
  0x42, 0x60, 0x82,
]);



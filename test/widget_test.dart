import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:cognivoice/app.dart';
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
import 'package:cognivoice/features/profile/controllers/profile_controller.dart';
import 'package:cognivoice/features/stress_assessment/controllers/stress_assessment_controller.dart';
import 'package:cognivoice/features/tasks/controllers/task_controller.dart';

void main() {
  setUpAll(() {
    HttpOverrides.global = _TestHttpOverrides();
  });

  testWidgets('CogniVoice app smoke test', (WidgetTester tester) async {
    final apiService = ApiService();
    final authRepo = _FakeAuthRepository();
    final taskRepo = TaskRepository(apiService: apiService);
    final stressRepo = StressRepository();
    final prodRepo = ProductivityRepository();
    final feedbackRepo = FeedbackRepository();
    final dailyPlanRepo = DailyPlanRepository();
    final authController = AuthController(authRepo);

    await tester.pumpWidget(
      MultiProvider(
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

    // Advance past splash transition and let timers settle without waiting on background sync
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
  });
}

class _TestHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return _MockHttpClient();
  }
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
  int get contentLength => _transparentImage.length;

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
    return Stream<List<int>>.value(_transparentImage).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }
}

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository() : super(apiService: ApiService(), tokenStorage: TokenStorage(memory: {}));

  @override
  Future<bool> hasToken() async => false;

  @override
  Future<UserModel> me() async => throw Exception('unauthenticated');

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



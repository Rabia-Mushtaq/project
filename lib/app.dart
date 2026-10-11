import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/constants/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'features/profile/controllers/profile_controller.dart';
import 'routes/app_router.dart';
import 'routes/app_routes.dart';

class CogniVoiceApp extends StatelessWidget {
  const CogniVoiceApp({super.key});

  @override
  Widget build(BuildContext context) {
    final profileCtrl = context.watch<ProfileController>();

    return MaterialApp(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: profileCtrl.themeMode,
      initialRoute: AppRoutes.splash,
      onGenerateRoute: AppRouter.onGenerateRoute,
    );
  }
}

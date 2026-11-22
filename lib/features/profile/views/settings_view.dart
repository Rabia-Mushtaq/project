import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_card.dart';
import '../../../routes/app_routes.dart';
import '../controllers/profile_controller.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.school_outlined, color: AppColors.primary),
            SizedBox(width: 8),
            Text('About CogniVoice'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'CogniVoice: An AI-Based Cognitive Stress and Productivity Prediction System',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text('Institution: ${AppStrings.universityName}'),
            Text('Department: ${AppStrings.departmentName}'),
            const SizedBox(height: 6),
            Text('Supervisor: ${AppStrings.fypSupervisor}'),
            Text('Researchers: ${AppStrings.fypTeam}'),
            const SizedBox(height: 10),
            const Text(
              'This application is developed as part of the Final Year Project (FYP) for the Bachelor of Science in Computer Science (BSCS) program at Khwaja Fareed University of Engineering & Information Technology (KFUEIT).',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profile = context.watch<ProfileController>();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings & Privacy')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppDimensions.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Interface Preferences', style: theme.textTheme.titleMedium),
              const SizedBox(height: AppDimensions.sm),
              AppCard(
                child: Material(
                  color: Colors.transparent,
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Dark Mode Display'),
                    subtitle: const Text(
                      'Saves OLED battery and reduces visual eye fatigue',
                    ),
                    value: profile.isDarkMode,
                    activeThumbColor: AppColors.primary,
                    onChanged: (val) => profile.toggleTheme(val),
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.lg),

              Text(
                'Privacy & Data Protection',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: AppDimensions.sm),
              AppCard(
                child: Material(
                  color: Colors.transparent,
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.delete_sweep_outlined,
                          color: AppColors.warning,
                        ),
                        title: const Text(
                          'Immediate Raw Audio Purge',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: const Text(
                          'Raw PCM microphone buffers are wiped immediately once Jitter and MFCCs are computed.',
                        ),
                      ),
                      const Divider(),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.privacy_tip_outlined,
                          color: AppColors.primaryLight,
                        ),
                        title: const Text('Privacy Policy'),
                        subtitle: const Text(
                          'Read how your data and privacy are safeguarded',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => Navigator.pushNamed(
                          context,
                          AppRoutes.privacyPolicy,
                        ),
                      ),
                      const Divider(),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.description_outlined,
                          color: AppColors.primaryLight,
                        ),
                        title: const Text('Terms & Conditions'),
                        subtitle: const Text(
                          'Usage terms, disclaimers, and user obligations',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => Navigator.pushNamed(
                          context,
                          AppRoutes.termsConditions,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.lg),

              Text(
                'Academic FYP Attribution',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: AppDimensions.sm),
              AppCard(
                padding: EdgeInsets.zero,
                child: Material(
                  color: Colors.transparent,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(
                          Icons.info_outline,
                          color: AppColors.primaryLight,
                        ),
                        title: const Text('Project & Authors'),
                        subtitle: const Text(
                          'KFUEIT BSCS Final Year Project 2026',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => _showAboutDialog(context),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.xxl),
            ],
          ),
        ),
      ),
    );
  }
}

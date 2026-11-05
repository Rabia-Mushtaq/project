import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_card.dart';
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
              'A Privacy-First Final Year Project utilizing on-device Edge-AI vocal biomarkers and Yerkes-Dodson productivity intelligence.',
              style: TextStyle(fontSize: 12),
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
                    subtitle: const Text('Saves OLED battery and reduces visual eye fatigue'),
                    value: profile.isDarkMode,
                    activeThumbColor: AppColors.primary,
                    onChanged: (val) => profile.toggleTheme(val),
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.lg),

              Text('Biometric Privacy & Ethics', style: theme.textTheme.titleMedium),
              const SizedBox(height: AppDimensions.sm),
              AppCard(
                child: Material(
                  color: Colors.transparent,
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.shield_outlined, color: AppColors.flowState),
                        title: const Text('Zero Cloud Voice Streaming'),
                        subtitle: const Text('Audio is processed strictly on device. No audio files are sent over the network.'),
                      ),
                      const Divider(),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.delete_sweep_outlined, color: AppColors.warning),
                        title: const Text('Immediate Raw Audio Purge'),
                        subtitle: const Text('Raw PCM microphone buffers are wiped immediately once Jitter and MFCCs are computed.'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.lg),

              Text('Academic FYP Attribution', style: theme.textTheme.titleMedium),
              const SizedBox(height: AppDimensions.sm),
              AppCard(
                padding: EdgeInsets.zero,
                child: Material(
                  color: Colors.transparent,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.info_outline, color: AppColors.primaryLight),
                        title: const Text('Project & Authors'),
                        subtitle: const Text('KFUEIT BSCS Final Year Project 2026'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => _showAboutDialog(context),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.menu_book_outlined, color: AppColors.secondary),
                        title: const Text('Methodology References'),
                        subtitle: const Text('Ahmed (2024), Yerkes & Dodson (1908), Cohen PSS-4'),
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Methodology based on Chapter 4 System Architecture.')),
                          );
                        },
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

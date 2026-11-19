import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../routes/app_routes.dart';
import '../controllers/stress_assessment_controller.dart';

class StressHubView extends StatelessWidget {
  final VoidCallback? onOpenDrawer;

  const StressHubView({super.key, this.onOpenDrawer});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ctrl = context.watch<StressAssessmentController>();

    return Scaffold(
      appBar: AppBar(
        leading: onOpenDrawer != null
            ? IconButton(
                icon: const Icon(Icons.menu_rounded),
                tooltip: 'Open navigation',
                onPressed: onOpenDrawer,
              )
            : null,
        title: const Text('Voice Stress & Psychometric Lab'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppDimensions.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Biometric Assessment Hub',
                style: theme.textTheme.displayMedium,
              ),
              const SizedBox(height: AppDimensions.xs),
              Text(
                'Select your measurement protocol to calibrate cognitive arousal.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: AppDimensions.lg),

              // Mode Cards
              _ModeSelectionCard(
                title: 'Triangulated Check (Recommended)',
                description: 'Full multi-modal evaluation combining voice paralinguistics with PSS-4 psychometrics.',
                icon: Icons.auto_awesome_rounded,
                badge: 'Highest Accuracy (94%)',
                isSelected: ctrl.mode == AssessmentMode.combined,
                color: AppColors.primary,
                onTap: () => ctrl.setMode(AssessmentMode.combined),
              ),
              const SizedBox(height: AppDimensions.md),
              _ModeSelectionCard(
                title: 'Quick Voice Check',
                description: 'Record an 8-second spoken prompt to extract Jitter, Shimmer, and fundamental pitch F0.',
                icon: Icons.mic_rounded,
                badge: 'Takes 8 Seconds',
                isSelected: ctrl.mode == AssessmentMode.voiceOnly,
                color: AppColors.secondary,
                onTap: () => ctrl.setMode(AssessmentMode.voiceOnly),
              ),
              const SizedBox(height: AppDimensions.md),
              _ModeSelectionCard(
                title: 'PSS-4 Psychometric Survey',
                description: 'Standard 4-item perceived stress scale measuring psychological tension over 24 hours.',
                icon: Icons.assignment_outlined,
                badge: 'Validated Psychometrics',
                isSelected: ctrl.mode == AssessmentMode.surveyOnly,
                color: AppColors.flowState,
                onTap: () => ctrl.setMode(AssessmentMode.surveyOnly),
              ),
              const SizedBox(height: AppDimensions.xl),

              // Privacy & Ethics Box
              AppCard(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderColor: AppColors.primary.withValues(alpha: 0.25),
                child: Row(
                  children: [
                    const Icon(Icons.shield_outlined, color: AppColors.primary, size: 28),
                    const SizedBox(width: AppDimensions.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Strict Biometric Privacy Standards',
                            style: theme.textTheme.titleSmall?.copyWith(fontSize: 13),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Raw microphone buffers are processed locally and erased immediately after feature extraction.',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.xl),

              CustomButton(
                label: 'Begin Assessment Protocol',
                icon: Icons.play_arrow_rounded,
                onPressed: () {
                  ctrl.reset();
                  if (ctrl.mode == AssessmentMode.surveyOnly) {
                    Navigator.pushNamed(context, AppRoutes.pss4Survey);
                  } else {
                    Navigator.pushNamed(context, AppRoutes.voiceRecording);
                  }
                },
              ),
              const SizedBox(height: AppDimensions.xxl),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeSelectionCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final String badge;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  const _ModeSelectionCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.badge,
    required this.isSelected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return AppCard(
      onTap: onTap,
      borderColor: isSelected ? color : null,
      color: isSelected
          ? color.withValues(alpha: isDark ? 0.15 : 0.08)
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: AppDimensions.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                    if (isSelected)
                      Icon(Icons.check_circle_rounded, color: color, size: 20),
                  ],
                ),
                const SizedBox(height: 4),
                Text(description, style: theme.textTheme.bodySmall),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    badge,
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

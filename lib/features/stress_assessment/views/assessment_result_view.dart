import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/models/stress_log_model.dart';
import '../../../routes/app_routes.dart';
import '../../dashboard/controllers/dashboard_controller.dart';
import '../controllers/stress_assessment_controller.dart';

class AssessmentResultView extends StatelessWidget {
  final StressLogModel? log;

  const AssessmentResultView({super.key, this.log});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ctrl = context.watch<StressAssessmentController>();
    final result = log ?? ctrl.latestResult;

    if (result == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Assessment Result')),
        body: const Center(child: Text('No assessment data available.')),
      );
    }

    Color stateColor;
    if (result.stressLabel.toLowerCase() == 'low') {
      stateColor = AppColors.flowState;
    } else if (result.stressLabel.toLowerCase() == 'high') {
      stateColor = AppColors.highStress;
    } else {
      stateColor = AppColors.moderateStress;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cognitive Assessment Report'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppDimensions.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: AppDimensions.md),
              // Big Score Circle
              Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: stateColor.withValues(alpha: 0.12),
                  border: Border.all(color: stateColor, width: 4),
                  boxShadow: [
                    BoxShadow(
                      color: stateColor.withValues(alpha: 0.3),
                      blurRadius: 24,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        result.stressLabel,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: stateColor,
                        ),
                      ),
                      Text(
                        '${(result.confidenceScore * 100).toInt()}% Conf',
                        style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.lg),
              StatusBadge(label: '${result.stressLabel} Stress Classification', color: stateColor),
              const SizedBox(height: AppDimensions.sm),
              Text(
                'Multi-Modal Vocal & Survey Triangulation',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: AppDimensions.xl),

              // Multi-modal breakdown card
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Data Triangulation Summary', style: theme.textTheme.titleSmall),
                    const SizedBox(height: AppDimensions.md),
                    _ResultRow(
                      label: 'Pitch Jitter (Perturbation)',
                      value: '${result.jitterVal}%',
                      status: result.jitterVal > 1.4 ? 'Elevated' : 'Normal',
                    ),
                    const Divider(height: 16),
                    _ResultRow(
                      label: 'Amplitude Shimmer',
                      value: '${result.shimmerVal}%',
                      status: result.shimmerVal > 3.8 ? 'Elevated' : 'Normal',
                    ),
                    const Divider(height: 16),
                    _ResultRow(
                      label: 'Pitch Fundamental F0',
                      value: '${result.pitchF0.toStringAsFixed(1)} Hz',
                      status: result.pitchF0 > 190 ? 'Tension' : 'Normal',
                    ),
                    if (result.pss4Score != null) ...[
                      const Divider(height: 16),
                      _ResultRow(
                        label: 'PSS-4 Psychometric Score',
                        value: '${result.pss4Score}/16',
                        status: result.pss4Score! > 10 ? 'High' : (result.pss4Score! > 5 ? 'Moderate' : 'Low'),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.lg),

              // Coping Recommendation Prompt
              AppCard(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderColor: AppColors.primary.withValues(alpha: 0.3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.spa_outlined, color: AppColors.primaryLight, size: 20),
                        const SizedBox(width: AppDimensions.sm),
                        Text(
                          'Personalized Coping Recommendation',
                          style: theme.textTheme.titleSmall?.copyWith(fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      result.stressLabel == 'High'
                          ? 'Vocal perturbation suggests high laryngeal tension. Practice a 3-minute 4-7-8 breathing reset to balance autonomic state.'
                          : (result.stressLabel == 'Moderate'
                              ? 'Moderate vocal activation detected. Consider taking a 5-minute cognitive reset before resuming tasks.'
                              : 'Vocal stability is optimal. Your cognitive arousal is in the Flow State zone.'),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.xl),

              CustomButton(
                label: 'Practice 4-7-8 Breathing Reset',
                icon: Icons.air_rounded,
                variant: ButtonVariant.secondary,
                onPressed: () {
                  Navigator.pushNamed(context, AppRoutes.breathingExercise);
                },
              ),
              const SizedBox(height: AppDimensions.md),
              CustomButton(
                label: 'Return to Dashboard',
                variant: ButtonVariant.outlined,
                onPressed: () {
                  context.read<DashboardController>().refresh();
                  Navigator.pushNamedAndRemoveUntil(
                    context,
                    AppRoutes.mainShell,
                    (route) => false,
                  );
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

class _ResultRow extends StatelessWidget {
  final String label;
  final String value;
  final String status;

  const _ResultRow({
    required this.label,
    required this.value,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: theme.textTheme.bodyMedium),
        Row(
          children: [
            Text(value, style: theme.textTheme.titleSmall),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: status == 'Elevated' || status == 'High' || status == 'Tension'
                    ? AppColors.warning.withValues(alpha: 0.15)
                    : AppColors.flowState.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                status,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: status == 'Elevated' || status == 'High' || status == 'Tension'
                      ? AppColors.warning
                      : AppColors.flowState,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/models/stress_log_model.dart';
import '../../../data/models/survey_model.dart';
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

    final pss4Score = result.pss4Score ?? ctrl.pss4TotalScore;
    final interpretation = SurveyModel.calculateInterpretation(pss4Score);
    final percentage = SurveyModel.calculatePercentage(pss4Score);
    final stateColor = _stateColor(interpretation);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Questionnaire Result'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppDimensions.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: AppDimensions.md),
              Container(
                width: 160,
                height: 160,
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
                        '$pss4Score/16',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          color: stateColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${percentage.toStringAsFixed(1)}%',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: stateColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.lg),
              StatusBadge(label: interpretation, color: stateColor),
              const SizedBox(height: AppDimensions.sm),
              Text(
                'PSS-4 questionnaire result',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: AppDimensions.xl),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Questionnaire Summary',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: AppDimensions.md),
                    _ResultRow(label: 'Score', value: '$pss4Score/16'),
                    const Divider(height: 16),
                    _ResultRow(
                      label: 'Percentage',
                      value: '${percentage.toStringAsFixed(1)}%',
                    ),
                    const Divider(height: 16),
                    _ResultRow(label: 'Result', value: interpretation),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.lg),
              AppCard(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderColor: AppColors.primary.withValues(alpha: 0.3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.spa_outlined,
                          color: AppColors.primaryLight,
                          size: 20,
                        ),
                        const SizedBox(width: AppDimensions.sm),
                        Expanded(
                          child: Text(
                            'Breathing and Coping Mechanism',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _copingText(interpretation),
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

  static Color _stateColor(String interpretation) {
    if (interpretation.contains('Low')) return AppColors.flowState;
    if (interpretation.contains('High')) return AppColors.highStress;
    return AppColors.moderateStress;
  }

  static String _copingText(String interpretation) {
    if (interpretation.contains('High')) {
      return 'Your questionnaire indicates high stress. Take a short break, reduce immediate workload if possible, and use a 4-7-8 breathing cycle to calm your body before continuing.';
    }
    if (interpretation.contains('Moderate')) {
      return 'Your questionnaire indicates moderate stress. Pause for a brief reset, organize your next task, and use slow breathing to regain focus before resuming work.';
    }
    return 'Your questionnaire indicates low stress. Maintain this balance with regular breaks, steady pacing, and breathing exercises when you need to stay focused.';
  }
}

class _ResultRow extends StatelessWidget {
  final String label;
  final String value;

  const _ResultRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium,
          ),
        ),
        const SizedBox(width: AppDimensions.sm),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall,
          ),
        ),
      ],
    );
  }
}

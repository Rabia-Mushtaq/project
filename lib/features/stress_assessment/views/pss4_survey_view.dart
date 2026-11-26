import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/models/survey_model.dart';
import '../../../routes/app_routes.dart';
import '../controllers/stress_assessment_controller.dart';
import 'assessment_result_view.dart';
import '../../dashboard/controllers/daily_plan_controller.dart';

class Pss4SurveyView extends StatelessWidget {
  const Pss4SurveyView({super.key});

  Color _percentageColor(String interpretation) {
    if (interpretation.contains('Low')) return AppColors.lowStress;
    if (interpretation.contains('Moderate')) return AppColors.moderateStress;
    if (interpretation.contains('High')) return AppColors.highStress;
    return AppColors.primaryLight;
  }

  String _optionLabel(int questionIndex, int optionIndex) {
    final frequency = AppStrings.pss4Frequencies[optionIndex];
    final score = SurveyModel.scoreAnswer(questionIndex, optionIndex);
    return '$frequency ($score)';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ctrl = context.watch<StressAssessmentController>();
    final percentageColor = _percentageColor(ctrl.pss4Interpretation);

    return Scaffold(
      appBar: AppBar(title: const Text('PSS-4 Psychometric Scale')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppDimensions.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.pss4Title,
                          style: theme.textTheme.displayMedium?.copyWith(
                            fontSize: 22,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Past 24 Hours Reflection',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusMd,
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '${ctrl.pss4TotalScore}/16',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryLight,
                          ),
                        ),
                        const SizedBox(height: 2),
                        StatusBadge(label: ctrl.pss4Interpretation),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: percentageColor.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(
                              AppDimensions.radiusFull,
                            ),
                            border: Border.all(
                              color: percentageColor.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Text(
                            '${ctrl.pss4Percentage.toStringAsFixed(1)}%',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: percentageColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.base),
              Text(AppStrings.pss4Subtitle, style: theme.textTheme.bodyMedium),
              const SizedBox(height: AppDimensions.lg),

              // 4 Questions List
              ...List.generate(AppStrings.pss4Questions.length, (qIndex) {
                final currentAnswer = ctrl.pss4Answers[qIndex];
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppDimensions.base),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Question ${qIndex + 1} of 4',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.primaryLight,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppStrings.pss4Questions[qIndex],
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: AppDimensions.md),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: List.generate(
                            AppStrings.pss4Frequencies.length,
                            (optIndex) {
                              final isSelected = currentAnswer == optIndex;
                              return ChoiceChip(
                                label: Text(
                                  _optionLabel(qIndex, optIndex),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                  ),
                                ),
                                selected: isSelected,
                                selectedColor: AppColors.primary.withValues(
                                  alpha: 0.25,
                                ),
                                onSelected: (_) =>
                                    ctrl.setPss4Answer(qIndex, optIndex),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),

              const SizedBox(height: AppDimensions.lg),
              CustomButton(
                label: 'Calculate Stress Score',
                icon: Icons.analytics_outlined,
                onPressed: () async {
                  final dailyPlan = context.read<DailyPlanController>();
                  final score = ctrl.pss4TotalScore;
                  await dailyPlan.markQuestionnaireDone(score: score);
                  if (context.mounted) {
                    Navigator.pushReplacementNamed(
                      context,
                      AppRoutes.assessmentResult,
                      arguments: AssessmentResultArgs(pss4Score: score),
                    );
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

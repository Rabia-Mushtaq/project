import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/app_card.dart';
import '../../../routes/app_routes.dart';
import '../../stress_assessment/controllers/stress_assessment_controller.dart';
import '../controllers/daily_plan_controller.dart';

class DailySetupCards extends StatelessWidget {
  final DailyPlanController dailyPlan;
  final VoidCallback onOpenPlanSheet;

  const DailySetupCards({
    super.key,
    required this.dailyPlan,
    required this.onOpenPlanSheet,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final items = <_SetupItem>[
      _SetupItem(
        icon: Icons.graphic_eq_outlined,
        title: 'Check stress',
        subtitle: 'Voice assessment with AI confidence',
        color: AppColors.secondary,
        done: dailyPlan.stressChecked,
        onTap: () {
          context.read<StressAssessmentController>().reset();
          Navigator.pushNamed(context, AppRoutes.voiceRecording);
        },
      ),
      _SetupItem(
        icon: Icons.assignment_outlined,
        title: 'Fill questionnaire',
        subtitle: 'Complete the PSS-4 stress scale',
        color: AppColors.moderateStress,
        done: dailyPlan.questionnaireDone,
        onTap: () => Navigator.pushNamed(context, AppRoutes.pss4Survey),
      ),
      _SetupItem(
        icon: Icons.playlist_add_check_outlined,
        title: 'Create today plan',
        subtitle: 'Pick pending or newly added tasks',
        color: AppColors.primary,
        done: dailyPlan.planCreated,
        onTap: onOpenPlanSheet,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Start your day',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.sm,
                vertical: AppDimensions.xs,
              ),
              decoration: BoxDecoration(
                color: (isDark ? AppColors.darkSurface : AppColors.lightSurface),
                borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
              ),
              child: Text(
                '${dailyPlan.completedStepCount}/3 done',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.sm),
        SizedBox(
          height: 142,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppDimensions.sm),
            itemBuilder: (context, index) {
              final item = items[index];
              return SizedBox(
                width: 190,
                child: AppCard(
                  padding: const EdgeInsets.all(AppDimensions.md),
                  onTap: item.onTap,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: item.color.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(
                                AppDimensions.radiusSm,
                              ),
                            ),
                            child: Icon(item.icon, size: 20, color: item.color),
                          ),
                          const Spacer(),
                          Icon(
                            item.done ? Icons.check_circle : Icons.arrow_forward_ios,
                            size: item.done ? 20 : 14,
                            color: item.done
                                ? AppColors.flowState
                                : (isDark
                                    ? AppColors.darkTextMuted
                                    : AppColors.lightTextMuted),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppDimensions.sm),
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppDimensions.xs),
                      Expanded(
                        child: Text(
                          item.subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.lightTextSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SetupItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final bool done;
  final VoidCallback onTap;

  const _SetupItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.done,
    required this.onTap,
  });
}

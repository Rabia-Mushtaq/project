import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/app_card.dart';

class DashboardStatusCard extends StatelessWidget {
  final String stressLabel;
  final String aiConfidence;
  final String productivityLabel;
  final String productivityScore;
  final VoidCallback onViewAnalytics;

  const DashboardStatusCard({
    super.key,
    required this.stressLabel,
    required this.aiConfidence,
    required this.productivityLabel,
    required this.productivityScore,
    required this.onViewAnalytics,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Today at a Glance',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(
                Icons.dashboard_customize_outlined,
                size: 20,
                color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.base),
          LayoutBuilder(
            builder: (context, constraints) {
              final gap = AppDimensions.sm;
              final tileWidth = (constraints.maxWidth - gap) / 2;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  SizedBox(
                    width: tileWidth,
                    child: _StatusTile(
                      icon: Icons.psychology_outlined,
                      label: 'Stress Label',
                      value: stressLabel,
                      color: AppColors.moderateStress,
                    ),
                  ),
                  SizedBox(
                    width: tileWidth,
                    child: _StatusTile(
                      icon: Icons.science_outlined,
                      label: 'AI Confidence',
                      value: aiConfidence,
                      color: AppColors.secondary,
                    ),
                  ),
                  SizedBox(
                    width: tileWidth,
                    child: _StatusTile(
                      icon: Icons.speed_outlined,
                      label: 'Productivity',
                      value: productivityLabel,
                      color: AppColors.primary,
                    ),
                  ),
                  SizedBox(
                    width: tileWidth,
                    child: _StatusTile(
                      icon: Icons.score_outlined,
                      label: 'Today Score',
                      value: productivityScore,
                      color: AppColors.flowState,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: AppDimensions.sm),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onViewAnalytics,
              borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
              child: Container(
                height: AppDimensions.minTouchTarget,
                padding: const EdgeInsets.symmetric(horizontal: AppDimensions.sm),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.show_chart_outlined,
                      size: 20,
                      color: isDark ? AppColors.primaryLight : AppColors.primary,
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    Expanded(
                      child: Text(
                        'View stress and productivity graphs',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: isDark ? AppColors.primaryLight : AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 14,
                      color: isDark ? AppColors.primaryLight : AppColors.primary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatusTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(AppDimensions.sm),
      constraints: const BoxConstraints(minHeight: 82),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: AppDimensions.xs),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.sm),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: value == '---'
                  ? (isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted)
                  : (isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

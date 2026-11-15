import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/status_badge.dart';

class CognitiveStatusCard extends StatelessWidget {
  final String cognitiveState;
  final String stressLabel;
  final double velocityScore;
  final VoidCallback onCheckNow;

  const CognitiveStatusCard({
    super.key,
    required this.cognitiveState,
    required this.stressLabel,
    required this.velocityScore,
    required this.onCheckNow,
  });

  Color _getStateColor() {
    final lower = cognitiveState.toLowerCase();
    if (lower.contains('flow') || lower.contains('optimal')) {
      return AppColors.flowState;
    }
    if (lower.contains('burnout') || lower.contains('high')) {
      return AppColors.highStress;
    }
    if (lower.contains('moderate')) {
      return AppColors.moderateStress;
    }
    return AppColors.underArousal;
  }

  String _getStateDescription() {
    final lower = cognitiveState.toLowerCase();
    if (lower.contains('flow')) {
      return 'Optimal balance of physiological arousal and task velocity. Maintain your concentration momentum.';
    }
    if (lower.contains('burnout') || lower.contains('high')) {
      return 'Vocal strain and high task friction detected. Autonomic arousal is exceeding optimal performance.';
    }
    if (lower.contains('moderate')) {
      return 'Cognitive engagement is elevated but manageable. Pacing breaks are recommended.';
    }
    return 'Low mental stimulation detected. Consider starting a sprint challenge.';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final stateColor = _getStateColor();

    return AppCard(
      color: isDark ? AppColors.darkSurfaceElevated : Colors.white,
      borderColor: stateColor.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: stateColor,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: stateColor.withValues(alpha: 0.6),
                            blurRadius: 10,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    Flexible(
                      child: Text(
                        'LIVE COGNITIVE STATUS',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: stateColor,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              Flexible(child: StatusBadge(label: cognitiveState)),
            ],
          ),
          const SizedBox(height: AppDimensions.md),
          Text(
            cognitiveState,
            style: theme.textTheme.displayMedium?.copyWith(
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppDimensions.xs),
          Text(
            _getStateDescription(),
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
          ),
          const SizedBox(height: AppDimensions.base),
          const Divider(),
          const SizedBox(height: AppDimensions.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: _BiomarkerItem(
                  label: 'Vocal Biomarkers',
                  value: '$stressLabel Strain',
                  icon: Icons.mic_none_rounded,
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              Expanded(
                child: _BiomarkerItem(
                  label: 'Task Velocity',
                  value: '${velocityScore.toStringAsFixed(1)} items/hr',
                  icon: Icons.speed_rounded,
                ),
              ),
              const SizedBox(width: AppDimensions.xs),
              InkWell(
                onTap: onCheckNow,
                borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Row(
                    children: [
                      Text(
                        'Check',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 16,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BiomarkerItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _BiomarkerItem({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primaryLight),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(fontSize: 10),
              ),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/app_card.dart';

class StressProbabilityCard extends StatelessWidget {
  final Map<String, double> probabilities;

  const StressProbabilityCard({super.key, required this.probabilities});

  static const List<String> _classOrder = [
    'Low Stress',
    'Medium Stress',
    'High Stress',
  ];

  Color _colorFor(String label) {
    final lower = label.toLowerCase();
    if (lower.contains('low')) return AppColors.flowState;
    if (lower.contains('high')) return AppColors.highStress;
    return AppColors.moderateStress;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    double probabilityFor(String label) {
      for (final entry in probabilities.entries) {
        final key = entry.key.toLowerCase();
        if ((label == 'Low Stress' && key.contains('low')) ||
            (label == 'Medium Stress' &&
                (key.contains('medium') || key.contains('moderate'))) ||
            (label == 'High Stress' && key.contains('high'))) {
          return entry.value.clamp(0.0, 100.0);
        }
      }
      return 0.0;
    }

    String topLabel = _classOrder.first;
    var topValue = -1.0;
    for (final label in _classOrder) {
      final value = probabilityFor(label);
      if (value > topValue) {
        topValue = value;
        topLabel = label;
      }
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.insights_rounded,
                color: AppColors.primaryLight,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Stress Level Probabilities',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Likelihood of each predicted class',
            style: theme.textTheme.bodySmall,
          ),
          const Divider(height: 20),
          for (final label in _classOrder) ...[
            _ProbabilityBar(
              label: label,
              percentage: probabilityFor(label),
              color: _colorFor(label),
              isPredicted: label == topLabel,
              theme: theme,
            ),
            if (label != _classOrder.last)
              const SizedBox(height: AppDimensions.sm),
          ],
        ],
      ),
    );
  }
}

class _ProbabilityBar extends StatelessWidget {
  final String label;
  final double percentage;
  final Color color;
  final bool isPredicted;
  final ThemeData theme;

  const _ProbabilityBar({
    required this.label,
    required this.percentage,
    required this.color,
    required this.isPredicted,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: isPredicted ? FontWeight.w700 : FontWeight.w500,
                  color: isPredicted ? color : null,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${percentage.toStringAsFixed(1)}%',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: percentage / 100.0,
            minHeight: 8,
            backgroundColor: color.withValues(alpha: 0.15),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/app_card.dart';
import '../../../data/models/acoustic_feature_model.dart';

class AcousticMetricsGrid extends StatelessWidget {
  final AcousticFeatureModel features;

  const AcousticMetricsGrid({super.key, required this.features});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Extracted Vocal Biomarkers',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall,
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.flowState.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                'Edge-AI Processed',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppColors.flowState,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.sm),
        Row(
          children: [
            Expanded(
              child: _MetricTile(
                label: 'Pitch Jitter',
                value: '${features.jitterPercent}%',
                status: features.jitterPercent > 1.4 ? 'Elevated' : 'Stable',
                isElevated: features.jitterPercent > 1.4,
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            Expanded(
              child: _MetricTile(
                label: 'Amplitude Shimmer',
                value: '${features.shimmerPercent}%',
                status: features.shimmerPercent > 3.8 ? 'Elevated' : 'Stable',
                isElevated: features.shimmerPercent > 3.8,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.sm),
        Row(
          children: [
            Expanded(
              child: _MetricTile(
                label: 'Fundamental F0',
                value: '${features.pitchF0Hz.toStringAsFixed(1)} Hz',
                status: features.pitchF0Hz > 190 ? 'Tension' : 'Normal',
                isElevated: features.pitchF0Hz > 190,
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            Expanded(
              child: _MetricTile(
                label: 'Ambient Floor',
                value: '${features.noiseFloor.toStringAsFixed(1)} dB',
                status: 'Filtered',
                isElevated: false,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.sm),
        AppCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'MFCC Feature Vector (13 Coefficients)',
                style: theme.textTheme.bodySmall?.copyWith(fontSize: 11, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 36,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: features.mfccList.map((val) {
                    final normalizedHeight = ((val.abs() / 15.0) * 36.0).clamp(4.0, 36.0);
                    return Container(
                      width: 14,
                      height: normalizedHeight,
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final String status;
  final bool isElevated;

  const _MetricTile({
    required this.label,
    required this.value,
    required this.status,
    required this.isElevated,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor = isElevated ? AppColors.warning : AppColors.flowState;

    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                ),
              ),
              const SizedBox(width: 4),
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            status,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: statusColor,
            ),
          ),
        ],
      ),
    );
  }
}

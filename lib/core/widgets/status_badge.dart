import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_dimensions.dart';

class StatusBadge extends StatelessWidget {
  final String label;
  final Color? color;
  final bool isSolid;

  const StatusBadge({
    super.key,
    required this.label,
    this.color,
    this.isSolid = false,
  });

  Color _resolveColor(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('flow') || lower.contains('optimal') || lower.contains('low') || lower.contains('completed')) {
      return AppColors.flowState;
    }
    if (lower.contains('moderate') || lower.contains('medium') || lower.contains('progress')) {
      return AppColors.moderateStress;
    }
    if (lower.contains('high') || lower.contains('burnout') || lower.contains('over-arousal')) {
      return AppColors.highStress;
    }
    return AppColors.underArousal;
  }

  @override
  Widget build(BuildContext context) {
    final badgeColor = color ?? _resolveColor(label);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isSolid ? badgeColor : badgeColor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
        border: isSolid ? null : Border.all(color: badgeColor.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isSolid ? Colors.white : badgeColor,
        ),
      ),
    );
  }
}

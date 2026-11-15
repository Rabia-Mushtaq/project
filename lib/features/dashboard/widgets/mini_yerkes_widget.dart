import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/app_card.dart';

class MiniYerkesWidget extends StatelessWidget {
  final double currentArousal; // 0.0 to 1.0
  final double currentPerformance; // 0.0 to 1.0
  final VoidCallback onTap;

  const MiniYerkesWidget({
    super.key,
    required this.currentArousal,
    required this.currentPerformance,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Yerkes-Dodson Curve Position',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Deep Analytics',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.md),
          SizedBox(
            height: 90,
            width: double.infinity,
            child: CustomPaint(
              painter: _MiniYerkesPainter(
                arousal: currentArousal,
                performance: currentPerformance,
                isDark: theme.brightness == Brightness.dark,
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.sm),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text('Under-arousal', style: theme.textTheme.bodySmall?.copyWith(fontSize: 10)),
                Text(
                  'Flow Peak (Optimal)',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.flowState,
                  ),
                ),
                Text('Burnout / Distress', style: theme.textTheme.bodySmall?.copyWith(fontSize: 10)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniYerkesPainter extends CustomPainter {
  final double arousal;
  final double performance;
  final bool isDark;

  _MiniYerkesPainter({
    required this.arousal,
    required this.performance,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Base curve
    final path = Path();
    path.moveTo(0, h * 0.9);

    // Quad curve representing inverted-U
    path.quadraticBezierTo(
      w * 0.5,
      h * 0.05, // Apex of curve
      w,
      h * 0.9,
    );

    final curvePaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    // Fill under curve
    final fillPath = Path.from(path)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.primary.withValues(alpha: isDark ? 0.25 : 0.15),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, curvePaint);

    // Current Operating Pin
    final pinX = (w * arousal).clamp(10.0, w - 10.0);
    final pinY = (h * (1.0 - (performance * 0.85))).clamp(10.0, h - 10.0);

    final glowPaint = Paint()
      ..color = AppColors.flowState.withValues(alpha: 0.4)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(pinX, pinY), 9, glowPaint);

    final pinPaint = Paint()
      ..color = AppColors.flowState
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(pinX, pinY), 5, pinPaint);

    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(Offset(pinX, pinY), 5, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _MiniYerkesPainter oldDelegate) {
    return oldDelegate.arousal != arousal || oldDelegate.performance != performance;
  }
}

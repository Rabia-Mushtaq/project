import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../data/models/productivity_log_model.dart';

class YerkesDodsonPainter extends CustomPainter {
  final double currentArousal; // 0.0 to 1.0 (X-axis)
  final double currentPerformance; // 0.0 to 1.0 (Y-axis)
  final List<ProductivityLogModel> historyPoints;
  final bool isDark;

  YerkesDodsonPainter({
    required this.currentArousal,
    required this.currentPerformance,
    required this.historyPoints,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Draw background grid lines
    final gridPaint = Paint()
      ..color = (isDark ? AppColors.darkBorder : AppColors.lightBorder).withValues(alpha: 0.5)
      ..strokeWidth = 1.0;

    for (int i = 1; i <= 3; i++) {
      final y = h * (i / 4.0);
      canvas.drawLine(Offset(0, y), Offset(w, y), gridPaint);
    }

    // Inverted-U Curve path
    final curvePath = Path();
    curvePath.moveTo(0, h * 0.92);
    curvePath.quadraticBezierTo(
      w * 0.5,
      h * 0.08, // Peak
      w,
      h * 0.92,
    );

    // Gradient fill under curve
    final fillPath = Path.from(curvePath)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.primary.withValues(alpha: isDark ? 0.35 : 0.2),
          AppColors.secondary.withValues(alpha: isDark ? 0.15 : 0.05),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    canvas.drawPath(fillPath, fillPaint);

    final curveStroke = Paint()
      ..color = AppColors.primaryLight
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(curvePath, curveStroke);

    // Zone 1: Under-Arousal boundary (Left 33%)
    final zoneLinePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(w * 0.33, 0), Offset(w * 0.33, h), zoneLinePaint);
    canvas.drawLine(Offset(w * 0.67, 0), Offset(w * 0.67, h), zoneLinePaint);

    // Historical Points (Small Dots)
    for (var point in historyPoints) {
      final px = (w * point.yerkesArousal).clamp(12.0, w - 12.0);
      final py = (h * (1.0 - (point.yerkesPerformance * 0.85))).clamp(12.0, h - 12.0);

      final histPaint = Paint()
        ..color = AppColors.secondary.withValues(alpha: 0.6)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(px, py), 4, histPaint);
    }

    // Current Operating Coordinate Pin (Prominent with Pulsing Halo)
    final pinX = (w * currentArousal).clamp(14.0, w - 14.0);
    final pinY = (h * (1.0 - (currentPerformance * 0.85))).clamp(14.0, h - 14.0);

    // Outer glow
    final haloPaint = Paint()
      ..color = AppColors.flowState.withValues(alpha: 0.3)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(pinX, pinY), 16, haloPaint);

    // Inner pin
    final pinPaint = Paint()
      ..color = AppColors.flowState
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(pinX, pinY), 7, pinPaint);

    // Pin border
    final pinBorder = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawCircle(Offset(pinX, pinY), 7, pinBorder);
  }

  @override
  bool shouldRepaint(covariant YerkesDodsonPainter oldDelegate) {
    return oldDelegate.currentArousal != currentArousal ||
        oldDelegate.currentPerformance != currentPerformance ||
        oldDelegate.historyPoints != historyPoints;
  }
}

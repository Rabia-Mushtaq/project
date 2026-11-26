import 'package:flutter/material.dart';

class MetricTrendPainter extends CustomPainter {
  final List<double?> values;
  final Color color;
  final Color gridColor;
  final double minValue;
  final double maxValue;

  const MetricTrendPainter({
    required this.values,
    required this.color,
    required this.gridColor,
    this.minValue = 0,
    this.maxValue = 100,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 8.0;
    final chartWidth = size.width - inset * 2;
    final chartHeight = size.height - inset * 2;
    if (chartWidth <= 0 || chartHeight <= 0) return;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    for (var i = 0; i <= 4; i++) {
      final y = inset + chartHeight * i / 4;
      canvas.drawLine(
        Offset(inset, y),
        Offset(inset + chartWidth, y),
        gridPaint,
      );
    }

    final paths = <Path>[];
    final dots = <Offset>[];
    final span = maxValue - minValue;
    Path? activePath;
    for (var i = 0; i < values.length; i++) {
      final value = values[i];
      if (value == null) {
        activePath = null;
        continue;
      }
      final normalized = span == 0
          ? 0.0
          : ((value.clamp(minValue, maxValue) - minValue) / span);
      final x = values.length == 1
          ? inset + chartWidth / 2
          : inset + chartWidth * i / (values.length - 1);
      final y = inset + chartHeight * (1 - normalized);
      final point = Offset(x, y);
      dots.add(point);
      if (activePath == null) {
        activePath = Path()..moveTo(point.dx, point.dy);
        paths.add(activePath);
      }
      activePath.lineTo(point.dx, point.dy);
    }

    if (dots.isEmpty) return;

    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (final path in paths) {
      canvas.drawPath(path, linePaint);
    }

    final dotPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final dotBorder = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    for (final point in dots) {
      canvas.drawCircle(point, 4.5, dotBorder);
      canvas.drawCircle(point, 3.5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant MetricTrendPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.minValue != minValue ||
        oldDelegate.maxValue != maxValue ||
        _valuesDiffer(oldDelegate.values, values);
  }

  bool _valuesDiffer(List<double?> a, List<double?> b) {
    if (a.length != b.length) return true;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return true;
    }
    return false;
  }
}

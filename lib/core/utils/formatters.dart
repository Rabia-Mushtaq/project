import 'package:intl/intl.dart';

class Formatters {
  static String formatDate(DateTime dt) {
    return DateFormat('MMM dd, yyyy').format(dt);
  }

  static String formatTime(DateTime dt) {
    return DateFormat('hh:mm a').format(dt);
  }

  static String formatDateTime(DateTime dt) {
    return DateFormat('MMM dd, hh:mm a').format(dt);
  }

  static String formatDurationSeconds(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  static String formatPercentage(double value) {
    return '${(value * 100).toStringAsFixed(1)}%';
  }

  static String formatScore(double value) {
    return value.toStringAsFixed(1);
  }
}

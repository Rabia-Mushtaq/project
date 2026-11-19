import 'dart:math' as math;

const double completionWeight = 0.60;
const double timeEfficiencyWeight = 0.40;
const double optimalScoreThreshold = 50.0;

class ProductivityEntry {
  final double expectedMinutes;
  final double actualMinutes;
  final double completionPercentage;
  final int difficulty;

  const ProductivityEntry({
    required this.expectedMinutes,
    required this.actualMinutes,
    required this.completionPercentage,
    required this.difficulty,
  });
}

class ProductivityResult {
  final double? score;
  final String? label;
  final double? completionComponent;
  final double? timeEfficiency;

  const ProductivityResult({
    this.score,
    this.label,
    this.completionComponent,
    this.timeEfficiency,
  });

  bool get hasData => score != null;
}

int normalizeDifficulty(Object? value) {
  if (value == null) return 3;
  if (value is String) {
    final text = value.trim().toLowerCase();
    if (text == 'low') return 1;
    if (text == 'medium') return 3;
    if (text == 'high') return 5;
    return normalizeDifficulty(int.tryParse(text));
  }
  final number = value is num ? value.toInt() : 0;
  if (number <= 1) return 1;
  if (number == 2) return 3;
  return 5;
}

ProductivityResult computeProductivityFormula(List<ProductivityEntry> entries) {
  final valid = entries
      .where(
        (entry) =>
            entry.expectedMinutes > 0 &&
            entry.actualMinutes >= 0 &&
            entry.completionPercentage >= 0 &&
            entry.completionPercentage <= 100 &&
            entry.difficulty > 0,
      )
      .toList();

  if (valid.isEmpty) {
    return const ProductivityResult();
  }

  final denominator = valid.fold<double>(
    0.0,
    (sum, entry) => sum + entry.expectedMinutes * entry.difficulty,
  );
  if (denominator <= 0) {
    return const ProductivityResult();
  }

  final completionComponent = math.max(
    0.0,
    math.min(
      1.0,
      valid.fold<double>(
            0.0,
            (sum, entry) =>
                sum +
                entry.expectedMinutes *
                    entry.difficulty *
                    entry.completionPercentage /
                    100.0,
          ) /
          denominator,
    ),
  );

  final totalActual = valid.fold<double>(
    0.0,
    (sum, entry) => sum + entry.actualMinutes,
  );
  final completedExpected = valid.fold<double>(
    0.0,
    (sum, entry) =>
        sum + entry.expectedMinutes * entry.completionPercentage / 100.0,
  );

  final timeEfficiency = totalActual > 0
      ? math.max(0.0, math.min(1.0, completedExpected / totalActual))
      : 0.0;

  final score = double.parse(
    (100.0 *
            (completionWeight * completionComponent +
                timeEfficiencyWeight * timeEfficiency))
        .toStringAsFixed(1),
  );
  final label = score >= optimalScoreThreshold ? 'Optimal' : 'Low';

  return ProductivityResult(
    score: score,
    label: label,
    completionComponent: completionComponent,
    timeEfficiency: timeEfficiency,
  );
}

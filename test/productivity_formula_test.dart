import 'package:cognivoice/core/utils/productivity_formula.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('normalizeDifficulty', () {
    test('maps categorical labels to the 1/3/5 scale', () {
      expect(normalizeDifficulty('Low'), 1);
      expect(normalizeDifficulty('Medium'), 3);
      expect(normalizeDifficulty('High'), 5);
    });

    test('maps legacy 1/2/3 task weights to the 1/3/5 scale', () {
      expect(normalizeDifficulty(1), 1);
      expect(normalizeDifficulty(2), 3);
      expect(normalizeDifficulty(3), 5);
    });
  });

  group('computeProductivityFormula', () {
    test('applies difficulty adjustment, time efficiency and 60/40 weighting', () {
      final result = computeProductivityFormula([
        const ProductivityEntry(
          expectedMinutes: 60,
          actualMinutes: 30,
          completionPercentage: 100,
          difficulty: 1,
        ),
        const ProductivityEntry(
          expectedMinutes: 60,
          actualMinutes: 90,
          completionPercentage: 50,
          difficulty: 5,
        ),
      ]);

      expect(result.completionComponent, closeTo(0.5833, 0.001));
      expect(result.timeEfficiency, closeTo(0.75, 0.001));
      expect(result.score, 65.0);
      expect(result.label, 'Optimal');
    });

    test('caps time efficiency at 1', () {
      final result = computeProductivityFormula([
        const ProductivityEntry(
          expectedMinutes: 60,
          actualMinutes: 10,
          completionPercentage: 100,
          difficulty: 3,
        ),
      ]);

      expect(result.timeEfficiency, 1.0);
      expect(result.score, 100.0);
      expect(result.label, 'Optimal');
    });

    test('uses zero efficiency when actual time is not recorded', () {
      final result = computeProductivityFormula([
        const ProductivityEntry(
          expectedMinutes: 60,
          actualMinutes: 0,
          completionPercentage: 50,
          difficulty: 5,
        ),
      ]);

      expect(result.timeEfficiency, 0.0);
      expect(result.score, 30.0);
      expect(result.label, 'Low');
    });

    test('returns no score when there are no valid daily entries', () {
      final result = computeProductivityFormula(const []);
      expect(result.hasData, isFalse);
      expect(result.score, isNull);
      expect(result.label, isNull);
    });

    test('score of exactly 50 is Optimal', () {
      final result = computeProductivityFormula([
        const ProductivityEntry(
          expectedMinutes: 60,
          actualMinutes: 60,
          completionPercentage: 50,
          difficulty: 1,
        ),
      ]);

      expect(result.score, 50.0);
      expect(result.label, 'Optimal');
    });
  });
}



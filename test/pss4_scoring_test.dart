import 'package:cognivoice/core/constants/app_strings.dart';
import 'package:cognivoice/data/models/survey_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('PSS-4 options show question-specific scores', () {
    expect(AppStrings.pss4Frequencies, [
      'Never',
      'Almost Never',
      'Sometimes',
      'Fairly Often',
      'Very Often',
    ]);

    String label(int questionIndex, int optionIndex) =>
        '${AppStrings.pss4Frequencies[optionIndex]} '
        '(${SurveyModel.scoreAnswer(questionIndex, optionIndex)})';

    expect(label(0, 0), 'Never (0)');
    expect(label(0, 4), 'Very Often (4)');
    expect(label(1, 0), 'Never (4)');
    expect(label(1, 4), 'Very Often (0)');
    expect(label(2, 0), 'Never (4)');
    expect(label(2, 4), 'Very Often (0)');
    expect(label(3, 0), 'Never (0)');
    expect(label(3, 4), 'Very Often (4)');
  });

  test('PSS-4 reverse scores questions two and three only', () {
    final rawAnswers = [0, 1, 2, 3];

    expect(SurveyModel.scoreAnswers(rawAnswers), [0, 3, 2, 3]);
    expect(SurveyModel.calculateTotalScore(rawAnswers), 8);
    expect(SurveyModel.scoreAnswer(0, 4), 4);
    expect(SurveyModel.scoreAnswer(3, 4), 4);
    expect(SurveyModel.scoreAnswer(1, 4), 0);
    expect(SurveyModel.scoreAnswer(2, 0), 4);
  });

  test('PSS-4 percentage and interpretation use the scored total', () {
    expect(SurveyModel.calculatePercentage(8), 50.0);
    expect(SurveyModel.calculateInterpretation(8), 'Moderate Stress');
  });
}



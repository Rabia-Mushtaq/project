import 'dart:math';
import '../mock/mock_stress_data.dart';
import '../models/acoustic_feature_model.dart';
import '../models/stress_log_model.dart';
import '../models/survey_model.dart';

class StressRepository {
  final List<StressLogModel> _logs = List.from(mockStressLogs);

  Future<List<StressLogModel>> getStressLogs() async {
    await Future.delayed(const Duration(milliseconds: 250));
    return List<StressLogModel>.from(_logs);
  }

  // Simulates Edge-AI acoustic feature extraction with zero cloud transmission
  Future<AcousticFeatureModel> extractAcousticFeatures({
    required int durationSeconds,
  }) async {
    // Simulated inference duration: ~800ms
    await Future.delayed(const Duration(milliseconds: 800));

    final random = Random();
    // Realistic biomarker variations
    final jitter = 0.6 + (random.nextDouble() * 1.5); // 0.6% - 2.1%
    final shimmer = 1.8 + (random.nextDouble() * 3.8); // 1.8% - 5.6%
    final f0 = 150.0 + (random.nextDouble() * 70.0); // 150Hz - 220Hz
    final mfccs = List.generate(13, (i) => (random.nextDouble() * 20.0) - 10.0);

    // Immediate privacy deletion simulation (NFR-01)
    _deleteRawAudioBuffer();

    return AcousticFeatureModel(
      featureId: 'feat_${DateTime.now().millisecondsSinceEpoch}',
      jitterPercent: double.parse(jitter.toStringAsFixed(2)),
      shimmerPercent: double.parse(shimmer.toStringAsFixed(2)),
      pitchF0Hz: double.parse(f0.toStringAsFixed(1)),
      mfccList: mfccs,
      energy: 0.75 + (random.nextDouble() * 0.2),
      noiseFloor: 28.0 + (random.nextDouble() * 8.0),
      transcript: 'CogniVoice paralinguistic voice sample processed on-device.',
    );
  }

  void _deleteRawAudioBuffer() {
    // Purges raw microphone PCM buffer from memory immediately
  }

  // Multi-modal prediction combining acoustic biomarkers and PSS-4 score
  Future<StressLogModel> submitAssessment({
    required AcousticFeatureModel features,
    SurveyModel? survey,
    String? taskId,
    String? taskTitle,
  }) async {
    await Future.delayed(const Duration(milliseconds: 400));

    // Acoustic stress index heuristic (0 - 100)
    // Higher Jitter (>1.5%) and Shimmer (>3.8%) signal vocal tension
    double acousticScore = 30.0;
    if (features.jitterPercent > 1.4) acousticScore += 30.0;
    if (features.shimmerPercent > 3.6) acousticScore += 25.0;
    if (features.pitchF0Hz > 195.0) acousticScore += 15.0;

    // Survey influence (0 - 16 scaled to 0 - 100)
    double surveyScore = 40.0;
    if (survey != null) {
      surveyScore = (survey.totalScore / 16.0) * 100.0;
    }

    final combinedScore = survey != null
        ? (acousticScore * 0.6) + (surveyScore * 0.4)
        : acousticScore;

    String label;
    if (combinedScore < 45.0) {
      label = 'Low';
    } else if (combinedScore < 75.0) {
      label = 'Moderate';
    } else {
      label = 'High';
    }

    final confidence = 0.82 + (Random().nextDouble() * 0.14); // 82% - 96%

    final newLog = StressLogModel(
      stressId: 'str_${DateTime.now().millisecondsSinceEpoch}',
      stressLabel: label,
      confidenceScore: double.parse(confidence.toStringAsFixed(2)),
      jitterVal: features.jitterPercent,
      shimmerVal: features.shimmerPercent,
      pitchF0: features.pitchF0Hz,
      transcript: features.transcript,
      pss4Score: survey?.totalScore,
      taskId: taskId,
      taskTitle: taskTitle,
      dateTime: DateTime.now(),
    );

    _logs.insert(0, newLog);
    return newLog;
  }
}

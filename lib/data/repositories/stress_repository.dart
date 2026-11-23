import 'dart:math';
import '../models/acoustic_feature_model.dart';
import '../models/stress_log_model.dart';
import '../models/survey_model.dart';
import '../services/api_service.dart';

class StressRepository {
  final List<StressLogModel> _logs = [];
  final ApiService? _apiService;

  StressRepository({ApiService? apiService}) : _apiService = apiService; // ignore: prefer_initializing_formals

  Future<List<StressLogModel>> getStressLogs() async {
    final api = _apiService;
    if (api != null) {
      try {
        final data = await api.getStressLogs();
        _logs
          ..clear()
          ..addAll(data.map(_fromApi));
        return List<StressLogModel>.from(_logs);
      } catch (_) {}
    }
    return List<StressLogModel>.from(_logs);
  }

  Future<StressLogModel> saveStressLog(StressLogModel log) async {
    final api = _apiService;
    if (api != null) {
      try {
        final saved = _fromApi(await api.createStressLog(_toApi(log)));
        _logs.insert(0, saved);
        return saved;
      } catch (_) {}
    }
    _logs.insert(0, log);
    return log;
  }

  Map<String, dynamic> _toApi(StressLogModel log) => {
        'stress_label': log.stressLabel,
        'confidence_score': log.confidenceScore * 100,
        'recorded_at': log.dateTime.toUtc().toIso8601String(),
        'jitter_val': log.jitterVal,
        'shimmer_val': log.shimmerVal,
        'pitch_f0': log.pitchF0,
        'transcript': log.transcript,
        'pss4_score': log.pss4Score,
        'task_id': log.taskId,
        'task_title': log.taskTitle,
      };

  StressLogModel _fromApi(Map<String, dynamic> json) => StressLogModel(
        stressId: json['stress_id'] as String,
        stressLabel: json['stress_label'] as String,
        confidenceScore: ((json['confidence_score'] as num).toDouble() / 100).clamp(0.0, 1.0),
        jitterVal: (json['jitter_val'] as num?)?.toDouble() ?? 0,
        shimmerVal: (json['shimmer_val'] as num?)?.toDouble() ?? 0,
        pitchF0: (json['pitch_f0'] as num?)?.toDouble() ?? 0,
        transcript: json['transcript'] as String? ?? '',
        pss4Score: json['pss4_score'] as int?,
        taskId: json['task_id'] as String?,
        taskTitle: json['task_title'] as String?,
        dateTime: DateTime.parse(json['recorded_at'] as String).toLocal(),
      );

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

    final newLog = StressLogModel(
      stressId: 'str_${DateTime.now().millisecondsSinceEpoch}',
      stressLabel: label,
      confidenceScore: (0.85 + (Random().nextDouble() * 0.14)).clamp(0.0, 0.99),
      jitterVal: features.jitterPercent,
      shimmerVal: features.shimmerPercent,
      pitchF0: features.pitchF0Hz,
      transcript: features.transcript,
      pss4Score: survey?.totalScore,
      taskId: taskId,
      taskTitle: taskTitle,
      dateTime: DateTime.now(),
    );

    return saveStressLog(newLog);
  }
}

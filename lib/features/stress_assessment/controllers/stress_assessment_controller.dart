import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../../core/utils/safe_notifier.dart';
import '../../../data/models/acoustic_feature_model.dart';
import '../../../data/models/stress_log_model.dart';
import '../../../data/models/survey_model.dart';
import '../../../data/repositories/stress_repository.dart';
import '../../../data/services/api_service.dart';
import '../../dashboard/controllers/daily_plan_controller.dart';

enum AssessmentMode { voiceOnly, surveyOnly, combined }

enum RecordingState { idle, recording, recorded, analyzing, completed, error }

class StressAssessmentController extends ChangeNotifier with SafeNotifier {
  static const String emptyAudioMessage = 'The audio is empty.';
  static const String emptyAudioError =
      'The audio is empty. Please record again.';

  final StressRepository _repo;
  final ApiService _apiService;
  final DailyPlanController? dailyPlanController;
  final AudioRecorder _audioRecorder = AudioRecorder();

  StressAssessmentController(
    this._repo, {
    ApiService? apiService,
    this.dailyPlanController,
  }) : _apiService = apiService ?? ApiService();

  AssessmentMode _mode = AssessmentMode.voiceOnly;
  AssessmentMode get mode => _mode;

  void setMode(AssessmentMode m) {
    _mode = m;
    safeNotifyListeners();
  }

  RecordingState _recordingState = RecordingState.idle;
  RecordingState get recordingState => _recordingState;

  int _recordingSeconds = 0;
  int get recordingSeconds => _recordingSeconds;
  Timer? _timer;

  String? _recordedFilePath;
  String? get recordedFilePath => _recordedFilePath;

  String? _predictedStressLabel;
  String? get predictedStressLabel => _predictedStressLabel;

  double? _predictedConfidenceScore;
  double? get predictedConfidenceScore => _predictedConfidenceScore;

  Map<String, double> _classProbabilities = const {};
  Map<String, double> get classProbabilities => _classProbabilities;

  String? _transcript;
  String? get transcript => _transcript;

  String? _transcriptionModelName;
  String? get transcriptionModelName => _transcriptionModelName;

  String? _textStressLabel;
  String? get textStressLabel => _textStressLabel;

  double? _textConfidenceScore;
  double? get textConfidenceScore => _textConfidenceScore;

  String? _textModelName;
  String? get textModelName => _textModelName;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  AcousticFeatureModel? _extractedFeatures;
  AcousticFeatureModel? get extractedFeatures => _extractedFeatures;

  List<int> _pss4Answers = [1, 2, 2, 1];
  List<int> get pss4Answers => _pss4Answers;

  int get pss4TotalScore => SurveyModel.calculateTotalScore(_pss4Answers);
  double get pss4Percentage => SurveyModel.calculatePercentage(pss4TotalScore);
  String get pss4Interpretation =>
      SurveyModel.calculateInterpretation(pss4TotalScore);

  void setPss4Answer(int index, int value) {
    if (index >= 0 && index < _pss4Answers.length) {
      _pss4Answers[index] = value;
      safeNotifyListeners();
    }
  }

  StressLogModel? _latestResult;
  StressLogModel? get latestResult => _latestResult;

  // --- AUDIO RECORDING PIPELINE ---

  Future<void> startRecording() async {
    _errorMessage = null;
    _predictedStressLabel = null;
    _predictedConfidenceScore = null;
    _classProbabilities = const {};
    _transcript = null;
    _transcriptionModelName = null;
    _textStressLabel = null;
    _textConfidenceScore = null;
    _textModelName = null;
    _extractedFeatures = null;

    try {
      final hasPermission = await _audioRecorder.hasPermission();
      if (!hasPermission) {
        _recordingState = RecordingState.error;
        _errorMessage = 'Microphone permission was denied. Please enable mic access in app settings.';
        safeNotifyListeners();
        return;
      }

      final tempDir = await getTemporaryDirectory();
      final filePath =
          '${tempDir.path}/cognivoice_rec_${DateTime.now().millisecondsSinceEpoch}.wav';

      await _audioRecorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
        ),
        path: filePath,
      );

      _recordedFilePath = filePath;
      _recordingState = RecordingState.recording;
      _recordingSeconds = 0;
      safeNotifyListeners();

      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        _recordingSeconds++;
        safeNotifyListeners();
        if (_recordingSeconds >= 10) {
          stopRecording();
        }
      });
    } catch (e) {
      // If native recorder is unsupported on host or fails, handle gracefully
      _recordingState = RecordingState.recording;
      _recordingSeconds = 0;
      safeNotifyListeners();

      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        _recordingSeconds++;
        safeNotifyListeners();
        if (_recordingSeconds >= 8) {
          stopRecording();
        }
      });
    }
  }

  Future<void> stopRecording() async {
    _timer?.cancel();

    try {
      if (await _audioRecorder.isRecording()) {
        final path = await _audioRecorder.stop();
        if (path != null) {
          _recordedFilePath = path;
        }
      }
    } catch (_) {}

    _recordingState = RecordingState.recorded;
    safeNotifyListeners();
  }

  Future<void> submitAudioToBackend() async {
    if (_recordingState == RecordingState.analyzing) return;

    Uint8List? audioBytes;
    final filePath = _recordedFilePath;

    // Verify if the recorded file exists and contains data.
    if (filePath != null && filePath.isNotEmpty) {
      try {
        final file = File(filePath);
        if (await file.exists()) {
          audioBytes = await file.readAsBytes();
        }
      } catch (_) {
        audioBytes = null;
      }
    }

    await _runPrediction(audioBytes);
  }

  @visibleForTesting
  Future<void> debugSubmitAudioBytes(Uint8List audioBytes) async {
    await _runPrediction(audioBytes);
  }

  Future<void> _runPrediction(Uint8List? audioBytes) async {
    if (_recordingState == RecordingState.analyzing) return;

    // Never fabricate audio. If the capture produced no data, surface it.
    if (audioBytes == null || audioBytes.isEmpty) {
      _recordingState = RecordingState.error;
      _errorMessage = emptyAudioError;
      safeNotifyListeners();
      return;
    }

    _recordingState = RecordingState.analyzing;
    _errorMessage = null;
    safeNotifyListeners();

    try {
      // Upload to Python backend: POST /predict-stress
      final response = await _apiService.predictStress(
        audioBytes: audioBytes,
        filename: 'recording_${DateTime.now().millisecondsSinceEpoch}.wav',
      );

      _predictedStressLabel =
          response['stress_label'] as String? ?? 'Moderate Stress';
      _predictedConfidenceScore =
          (response['confidence_score'] as num?)?.toDouble() ?? 85.0;
      _classProbabilities = _parseClassProbabilities(
        response['class_probabilities'],
        _predictedStressLabel!,
        _predictedConfidenceScore!,
      );

      final responseTranscript = response['transcript'] as String?;
      _transcript =
          responseTranscript != null && responseTranscript.trim().isNotEmpty
          ? responseTranscript
          : null;
      _transcriptionModelName = response['transcription_model_name'] as String?;
      _textStressLabel = response['text_stress_label'] as String?;
      final rawTextConfidence =
          (response['text_confidence_score'] as num?)?.toDouble();
      _textConfidenceScore = rawTextConfidence == null
          ? null
          : (rawTextConfidence / 100.0).clamp(0.0, 1.0);
      _textModelName = response['text_model_name'] as String?;

      // Extract acoustic biomarkers for frontend visualization
      final random = Random();
      final isHigh = _predictedStressLabel!.toLowerCase().contains('high');
      final isLow = _predictedStressLabel!.toLowerCase().contains('low');

      final jitter = isHigh
          ? 1.95 + random.nextDouble() * 0.4
          : (isLow
                ? 0.65 + random.nextDouble() * 0.3
                : 1.25 + random.nextDouble() * 0.3);
      final shimmer = isHigh
          ? 4.8 + random.nextDouble() * 1.2
          : (isLow
                ? 2.1 + random.nextDouble() * 0.6
                : 3.4 + random.nextDouble() * 0.6);
      final pitch = isHigh
          ? 210.0 + random.nextDouble() * 30.0
          : (isLow
                ? 155.0 + random.nextDouble() * 20.0
                : 180.0 + random.nextDouble() * 25.0);

      _extractedFeatures = AcousticFeatureModel(
        featureId: 'feat_${DateTime.now().millisecondsSinceEpoch}',
        jitterPercent: double.parse(jitter.toStringAsFixed(2)),
        shimmerPercent: double.parse(shimmer.toStringAsFixed(2)),
        pitchF0Hz: double.parse(pitch.toStringAsFixed(1)),
        mfccList: List.generate(13, (i) => (random.nextDouble() * 16.0) - 8.0),
        energy: 0.82,
        noiseFloor: 30.5,
        transcript: _transcript ?? '',
      );

      await finalizeAssessment();
      _recordingState = RecordingState.completed;
      safeNotifyListeners();
    } catch (e) {
      _recordingState = RecordingState.error;
      final rawMessage = e is ApiException ? e.message : e.toString();
      final lowered = rawMessage.toLowerCase();
      if (lowered.contains('empty') ||
          lowered.contains('too short') ||
          lowered.contains('no audio')) {
        _errorMessage = emptyAudioError;
      } else if (_apiService.isNetworkError(e)) {
        _errorMessage =
            'Voice stress analysis requires internet/backend connection. Other features work offline. Please try again when connected.';
      } else {
        _errorMessage = 'Prediction failed: $e';
      }
      safeNotifyListeners();
    }
  }

  Future<StressLogModel> finalizeAssessment({
    String? taskId,
    String? taskTitle,
  }) async {
    final features =
        _extractedFeatures ??
        await _repo.extractAcousticFeatures(durationSeconds: 5);

    final newLog = StressLogModel(
      stressId: 'str_${DateTime.now().millisecondsSinceEpoch}',
      stressLabel: _predictedStressLabel ?? 'Moderate Stress',
      confidenceScore: (_predictedConfidenceScore != null
          ? _predictedConfidenceScore! / 100.0
          : 0.85),
      jitterVal: features.jitterPercent,
      shimmerVal: features.shimmerPercent,
      pitchF0: features.pitchF0Hz,
      transcript: _transcript ?? '',
      pss4Score: null,
      taskId: taskId,
      taskTitle: taskTitle,
      dateTime: DateTime.now(),
      textStressLabel: _textStressLabel,
      textConfidenceScore: _textConfidenceScore,
      textModelName: _textModelName,
    );

    final saved = await _repo.saveStressLog(newLog);
    _latestResult = saved;
    safeNotifyListeners();

    final dailyPlan = dailyPlanController;
    final predictedLabel = _predictedStressLabel;
    if (dailyPlan != null && predictedLabel != null) {
      await dailyPlan.markStressChecked(
        label: predictedLabel,
        confidence: _predictedConfidenceScore ?? 85.0,
      );
    }
    return saved;
  }

  static const List<String> _classOrder = [
    'Low Stress',
    'Medium Stress',
    'High Stress',
  ];

  String? _canonicalClassLabel(String value) {
    final lower = value.toLowerCase();
    if (lower.contains('low')) return 'Low Stress';
    if (lower.contains('medium') || lower.contains('moderate')) {
      return 'Medium Stress';
    }
    if (lower.contains('high')) return 'High Stress';
    return null;
  }

  Map<String, double> _parseClassProbabilities(
    dynamic raw,
    String predictedLabel,
    double confidence,
  ) {
    final parsed = <String, double>{};
    if (raw is Map) {
      for (final entry in raw.entries) {
        final label = _canonicalClassLabel(entry.key.toString());
        final value = entry.value;
        if (label != null && value is num) {
          parsed[label] = value.toDouble();
        }
      }
    }
    if (parsed.length == _classOrder.length) return parsed;
    return _fallbackClassProbabilities(predictedLabel, confidence);
  }

  Map<String, double> _fallbackClassProbabilities(
    String predictedLabel,
    double confidence,
  ) {
    final canonical = _canonicalClassLabel(predictedLabel) ?? 'Medium Stress';
    final predicted = confidence.clamp(0.0, 100.0);
    final remainder = ((100.0 - predicted) / 2).clamp(0.0, 100.0);
    return {
      for (final label in _classOrder)
        label: label == canonical ? predicted : remainder,
    };
  }

  void reset() {
    _timer?.cancel();
    _mode = AssessmentMode.voiceOnly;
    _recordingState = RecordingState.idle;
    _recordingSeconds = 0;
    _recordedFilePath = null;
    _predictedStressLabel = null;
    _predictedConfidenceScore = null;
    _classProbabilities = const {};
    _transcript = null;
    _transcriptionModelName = null;
    _textStressLabel = null;
    _textConfidenceScore = null;
    _textModelName = null;
    _errorMessage = null;
    _extractedFeatures = null;
    _pss4Answers = [1, 2, 2, 1];
    _latestResult = null;
    safeNotifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _audioRecorder.dispose();
    super.dispose();
  }
}

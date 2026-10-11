import 'dart:async';
import 'package:flutter/material.dart';
import '../../../data/models/acoustic_feature_model.dart';
import '../../../data/models/stress_log_model.dart';
import '../../../data/models/survey_model.dart';
import '../../../data/repositories/stress_repository.dart';

enum AssessmentMode { voiceOnly, surveyOnly, combined }
enum RecordingState { idle, recording, analyzing, completed }

class StressAssessmentController extends ChangeNotifier {
  final StressRepository _repo;

  StressAssessmentController(this._repo);

  AssessmentMode _mode = AssessmentMode.combined;
  AssessmentMode get mode => _mode;

  void setMode(AssessmentMode m) {
    _mode = m;
    notifyListeners();
  }

  RecordingState _recordingState = RecordingState.idle;
  RecordingState get recordingState => _recordingState;

  int _recordingSeconds = 0;
  int get recordingSeconds => _recordingSeconds;
  Timer? _timer;

  AcousticFeatureModel? _extractedFeatures;
  AcousticFeatureModel? get extractedFeatures => _extractedFeatures;

  // PSS-4 survey state: 4 answers initialized to 1 or 2
  List<int> _pss4Answers = [1, 2, 2, 1];
  List<int> get pss4Answers => _pss4Answers;

  int get pss4TotalScore => _pss4Answers.fold(0, (sum, val) => sum + val);
  String get pss4Interpretation => SurveyModel.calculateInterpretation(pss4TotalScore);

  void setPss4Answer(int index, int value) {
    if (index >= 0 && index < _pss4Answers.length) {
      _pss4Answers[index] = value;
      notifyListeners();
    }
  }

  StressLogModel? _latestResult;
  StressLogModel? get latestResult => _latestResult;

  void startRecording() {
    _recordingState = RecordingState.recording;
    _recordingSeconds = 0;
    _extractedFeatures = null;
    notifyListeners();

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      _recordingSeconds++;
      notifyListeners();
      if (_recordingSeconds >= 8) {
        stopAndExtractFeatures();
      }
    });
  }

  Future<void> stopAndExtractFeatures() async {
    _timer?.cancel();
    _recordingState = RecordingState.analyzing;
    notifyListeners();

    _extractedFeatures = await _repo.extractAcousticFeatures(
      durationSeconds: _recordingSeconds,
    );

    _recordingState = RecordingState.completed;
    notifyListeners();
  }

  Future<StressLogModel> finalizeAssessment({
    String? taskId,
    String? taskTitle,
  }) async {
    final features = _extractedFeatures ?? await _repo.extractAcousticFeatures(durationSeconds: 5);

    SurveyModel? survey;
    if (_mode != AssessmentMode.voiceOnly) {
      survey = SurveyModel(
        surveyId: 'srv_${DateTime.now().millisecondsSinceEpoch}',
        answers: List.from(_pss4Answers),
        totalScore: pss4TotalScore,
        interpretedLevel: pss4Interpretation,
        createdAt: DateTime.now(),
      );
    }

    _latestResult = await _repo.submitAssessment(
      features: features,
      survey: survey,
      taskId: taskId,
      taskTitle: taskTitle,
    );

    notifyListeners();
    return _latestResult!;
  }

  void reset() {
    _timer?.cancel();
    _recordingState = RecordingState.idle;
    _recordingSeconds = 0;
    _extractedFeatures = null;
    _pss4Answers = [1, 2, 2, 1];
    _latestResult = null;
    notifyListeners();
  }
}

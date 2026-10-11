class AcousticFeatureModel {
  final String featureId;
  final double jitterPercent; // Pitch perturbation
  final double shimmerPercent; // Amplitude perturbation
  final double pitchF0Hz; // Fundamental frequency
  final List<double> mfccList; // 13 MFCC coefficients
  final double energy;
  final double noiseFloor;
  final String transcript;

  const AcousticFeatureModel({
    required this.featureId,
    required this.jitterPercent,
    required this.shimmerPercent,
    required this.pitchF0Hz,
    required this.mfccList,
    required this.energy,
    required this.noiseFloor,
    required this.transcript,
  });

  AcousticFeatureModel copyWith({
    String? featureId,
    double? jitterPercent,
    double? shimmerPercent,
    double? pitchF0Hz,
    List<double>? mfccList,
    double? energy,
    double? noiseFloor,
    String? transcript,
  }) {
    return AcousticFeatureModel(
      featureId: featureId ?? this.featureId,
      jitterPercent: jitterPercent ?? this.jitterPercent,
      shimmerPercent: shimmerPercent ?? this.shimmerPercent,
      pitchF0Hz: pitchF0Hz ?? this.pitchF0Hz,
      mfccList: mfccList ?? this.mfccList,
      energy: energy ?? this.energy,
      noiseFloor: noiseFloor ?? this.noiseFloor,
      transcript: transcript ?? this.transcript,
    );
  }

  Map<String, dynamic> toJson() => {
    'featureId': featureId,
    'jitterPercent': jitterPercent,
    'shimmerPercent': shimmerPercent,
    'pitchF0Hz': pitchF0Hz,
    'mfccList': mfccList,
    'energy': energy,
    'noiseFloor': noiseFloor,
    'transcript': transcript,
  };

  factory AcousticFeatureModel.fromJson(Map<String, dynamic> json) => AcousticFeatureModel(
    featureId: json['featureId'] as String,
    jitterPercent: (json['jitterPercent'] as num).toDouble(),
    shimmerPercent: (json['shimmerPercent'] as num).toDouble(),
    pitchF0Hz: (json['pitchF0Hz'] as num).toDouble(),
    mfccList: (json['mfccList'] as List<dynamic>).map((e) => (e as num).toDouble()).toList(),
    energy: (json['energy'] as num).toDouble(),
    noiseFloor: (json['noiseFloor'] as num).toDouble(),
    transcript: json['transcript'] as String,
  );
}

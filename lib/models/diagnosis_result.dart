class DiagnosisResult {
  final String diseaseName;
  final double confidence;
  final String description;
  final String treatment;

  DiagnosisResult({
    required this.diseaseName,
    required this.confidence,
    required this.description,
    required this.treatment,
  });

  factory DiagnosisResult.fromJson(Map<String, dynamic> json) {
    return DiagnosisResult(
      diseaseName: json['diseaseName'] ?? 'Unknown',
      confidence: (json['confidence'] ?? 0.0).toDouble(),
      description: json['description'] ?? 'No description available',
      treatment: json['treatment'] ?? 'No treatment information available',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'diseaseName': diseaseName,
      'confidence': confidence,
      'description': description,
      'treatment': treatment,
    };
  }

  @override
  String toString() {
    return 'DiagnosisResult(diseaseName: $diseaseName, confidence: $confidence)';
  }
}

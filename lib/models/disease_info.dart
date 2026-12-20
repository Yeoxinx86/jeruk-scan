class DiseaseInfo {
  final String label;
  final String datasetKey;
  final String nameId;
  final String scientificName;
  final bool isHealthy;
  final String severity;
  final String severityLabel;
  final String accentHex;
  final String bgHex;
  final String summary;
  final List<String> symptoms;
  final List<String> causes;
  final List<String> organicTreatment;
  final List<String> chemicalTreatment;
  final List<String> prevention;

  const DiseaseInfo({
    required this.label,
    required this.datasetKey,
    required this.nameId,
    required this.scientificName,
    required this.isHealthy,
    required this.severity,
    required this.severityLabel,
    required this.accentHex,
    required this.bgHex,
    required this.summary,
    required this.symptoms,
    required this.causes,
    required this.organicTreatment,
    required this.chemicalTreatment,
    required this.prevention,
  });

  factory DiseaseInfo.fromJson(Map<String, dynamic> json) {
    List<String> strList(String key) =>
        (json[key] as List<dynamic>? ?? const []).map((e) => e.toString()).toList();

    return DiseaseInfo(
      label: json['label'] as String,
      datasetKey: json['dataset_key'] as String? ?? json['label'] as String,
      nameId: json['name_id'] as String,
      scientificName: json['scientific_name'] as String? ?? '',
      isHealthy: json['is_healthy'] as bool? ?? false,
      severity: json['severity'] as String? ?? 'medium',
      severityLabel: json['severity_label'] as String? ?? 'Sedang',
      accentHex: json['accent_hex'] as String? ?? '#1B5E20',
      bgHex: json['bg_hex'] as String? ?? '#E8F5E9',
      summary: json['summary'] as String? ?? '',
      symptoms: strList('symptoms'),
      causes: strList('causes'),
      organicTreatment: strList('organic_treatment'),
      chemicalTreatment: strList('chemical_treatment'),
      prevention: strList('prevention'),
    );
  }
}

class ModelMetadata {
  final String modelId;
  final String architecture;
  final String format;
  final String modelAsset;
  final double fileSizeMb;
  final String inputName;
  final String outputName;
  final int inputSize;
  final List<double> mean;
  final List<double> std;
  final double confidenceThreshold;
  final List<String> labels;
  final String license;
  final String credit;

  const ModelMetadata({
    required this.modelId,
    required this.architecture,
    required this.format,
    required this.modelAsset,
    required this.fileSizeMb,
    required this.inputName,
    required this.outputName,
    required this.inputSize,
    required this.mean,
    required this.std,
    required this.confidenceThreshold,
    required this.labels,
    required this.license,
    required this.credit,
  });

  factory ModelMetadata.fromJson(Map<String, dynamic> json) {
    return ModelMetadata(
      modelId: json['model_id'] as String? ?? 'ixrbhii/citrus-disease-convnext',
      architecture: json['architecture'] as String? ?? 'convnext_small',
      format: json['format'] as String? ?? 'onnx',
      modelAsset:
          json['model_asset'] as String? ?? 'assets/models/citrus_disease_convnext.onnx',
      fileSizeMb: (json['file_size_mb'] as num?)?.toDouble() ?? 0.0,
      inputName: json['input_name'] as String? ?? 'input',
      outputName: json['output_name'] as String? ?? 'logits',
      inputSize: (json['input_size'] as num?)?.toInt() ?? 224,
      mean: (json['mean'] as List<dynamic>? ?? const [0.485, 0.456, 0.406])
          .map((e) => (e as num).toDouble())
          .toList(),
      std: (json['std'] as List<dynamic>? ?? const [0.229, 0.224, 0.225])
          .map((e) => (e as num).toDouble())
          .toList(),
      confidenceThreshold: (json['confidence_threshold'] as num?)?.toDouble() ?? 0.45,
      labels: (json['labels'] as List<dynamic>? ?? const []).map((e) => e.toString()).toList(),
      license: json['license'] as String? ?? 'CC-BY-4.0',
      credit: json['credit'] as String? ?? 'Multi-crop disease models, IXR (agritechixr)',
    );
  }
}

class PredictionScore {
  final String label;
  final double probability;

  const PredictionScore({
    required this.label,
    required this.probability,
  });

  Map<String, dynamic> toJson() => {
        'label': label,
        'probability': probability,
      };

  factory PredictionScore.fromJson(Map<String, dynamic> json) => PredictionScore(
        label: json['label'] as String,
        probability: (json['probability'] as num).toDouble(),
      );
}

class ScanResult {
  final String id;
  final String imagePath;
  final String predictedLabel;
  final double confidence;
  final bool isLowConfidence;
  final List<PredictionScore> topScores;
  final int inferenceMs;
  final DateTime scannedAt;

  const ScanResult({
    required this.id,
    required this.imagePath,
    required this.predictedLabel,
    required this.confidence,
    required this.isLowConfidence,
    required this.topScores,
    required this.inferenceMs,
    required this.scannedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'image_path': imagePath,
        'predicted_label': predictedLabel,
        'confidence': confidence,
        'is_low_confidence': isLowConfidence,
        'top_scores': topScores.map((e) => e.toJson()).toList(),
        'inference_ms': inferenceMs,
        'scanned_at': scannedAt.toIso8601String(),
      };

  factory ScanResult.fromJson(Map<String, dynamic> json) => ScanResult(
        id: json['id'] as String,
        imagePath: json['image_path'] as String,
        predictedLabel: json['predicted_label'] as String,
        confidence: (json['confidence'] as num).toDouble(),
        isLowConfidence: json['is_low_confidence'] as bool? ?? false,
        topScores: (json['top_scores'] as List<dynamic>? ?? const [])
            .map((e) => PredictionScore.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        inferenceMs: (json['inference_ms'] as num?)?.toInt() ?? 0,
        scannedAt: DateTime.tryParse(json['scanned_at'] as String? ?? '') ?? DateTime.now(),
      );
}

import 'dart:isolate';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';

import '../models/disease_info.dart';
import 'disease_repository.dart';
import 'image_preprocessor.dart';

List<double> softmax(List<double> logits) {
  if (logits.isEmpty) return const [];
  var maxLogit = logits[0];
  for (var i = 1; i < logits.length; i++) {
    if (logits[i] > maxLogit) maxLogit = logits[i];
  }
  final exps = List<double>.filled(logits.length, 0.0);
  var sum = 0.0;
  for (var i = 0; i < logits.length; i++) {
    final e = math.exp(logits[i] - maxLogit);
    exps[i] = e;
    sum += e;
  }
  if (sum == 0.0) return List<double>.filled(logits.length, 1.0 / logits.length);
  return exps.map((e) => e / sum).toList(growable: false);
}

class CitrusClassifierService {
  CitrusClassifierService._();

  static final CitrusClassifierService instance = CitrusClassifierService._();

  final OnnxRuntime _ort = OnnxRuntime();
  OrtSession? _session;
  ModelMetadata? _meta;
  bool _initializing = false;

  bool get isReady => _session != null && _meta != null;
  ModelMetadata? get metadata => _meta;

  Future<void> initialize() async {
    if (isReady || _initializing) return;
    _initializing = true;
    try {
      await DiseaseRepository.instance.load();
      _meta = DiseaseRepository.instance.metadata;
      if (_meta == null) {
        throw StateError('Metadata model tidak ditemukan di assets/models/model_meta.json');
      }

      _session = await _ort.createSessionFromAsset(_meta!.modelAsset);
    } finally {
      _initializing = false;
    }
  }

  Future<ScanResult> classifyBytes({
    required Uint8List imageBytes,
    required String savedImagePath,
    required String scanId,
  }) async {
    if (!isReady) {
      await initialize();
    }
    final session = _session!;
    final meta = _meta!;

    final sw = Stopwatch()..start();

    final req = PreprocessRequest(
      imageBytes: imageBytes,
      inputSize: meta.inputSize,
      mean: meta.mean,
      std: meta.std,
    );

    final Float32List inputData = kIsWeb
        ? preprocessImageBytes(req)
        : await Isolate.run(() => preprocessImageBytes(req));

    final inputName =
        session.inputNames.isNotEmpty ? session.inputNames.first : meta.inputName;
    final outputName =
        session.outputNames.isNotEmpty ? session.outputNames.first : meta.outputName;

    final inputTensor = await OrtValue.fromList(
      inputData,
      [1, 3, meta.inputSize, meta.inputSize],
    );

    Map<String, OrtValue>? outputs;
    try {
      outputs = await session.run({inputName: inputTensor});
      final outputTensor = outputs[outputName] ?? outputs.values.first;
      final raw = await outputTensor.asFlattenedList();
      final logits = raw.map((e) => (e as num).toDouble()).toList(growable: false);
      final probs = softmax(logits);

      sw.stop();

      final scored = <PredictionScore>[];
      for (var i = 0; i < probs.length; i++) {
        final label = i < meta.labels.length ? meta.labels[i] : 'Class $i';
        scored.add(PredictionScore(label: label, probability: probs[i]));
      }
      scored.sort((a, b) => b.probability.compareTo(a.probability));

      final top = scored.isNotEmpty
          ? scored.first
          : const PredictionScore(label: 'Healthy', probability: 0.0);

      return ScanResult(
        id: scanId,
        imagePath: savedImagePath,
        predictedLabel: top.label,
        confidence: top.probability,
        isLowConfidence: top.probability < meta.confidenceThreshold,
        topScores: scored.take(3).toList(growable: false),
        inferenceMs: sw.elapsedMilliseconds,
        scannedAt: DateTime.now(),
      );
    } finally {
      await inputTensor.dispose();
      if (outputs != null) {
        for (final t in outputs.values) {
          await t.dispose();
        }
      }
    }
  }

  Future<void> dispose() async {
    await _session?.close();
    _session = null;
  }
}

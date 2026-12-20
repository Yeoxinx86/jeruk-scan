import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:jeruk_scan/models/disease_info.dart';
import 'package:jeruk_scan/services/citrus_classifier_service.dart';
import 'package:jeruk_scan/services/image_preprocessor.dart';

void main() {
  group('softmax', () {
    test('normalizes logits into probabilities summing to 1', () {
      final probs = softmax([2.0, 1.0, 0.1, -1.0]);
      final sum = probs.reduce((a, b) => a + b);
      expect(sum, closeTo(1.0, 1e-6));
      expect(probs[0], greaterThan(probs[1]));
      expect(probs[1], greaterThan(probs[2]));
      expect(probs[2], greaterThan(probs[3]));
    });

    test('handles extreme logits without NaN/Infinity', () {
      final probs = softmax([1000.0, 999.0, 998.0]);
      expect(probs.every((p) => p.isFinite), isTrue);
      expect(probs.reduce((a, b) => a + b), closeTo(1.0, 1e-6));
    });
  });

  group('preprocessImageBytes', () {
    test('outputs exact NCHW ImageNet-normalized Float32List', () {
      // Solid color image (R=102, G=153, B=51) -> 0.4, 0.6, 0.2
      final sample = img.Image(width: 100, height: 80);
      img.fill(sample, color: img.ColorRgb8(102, 153, 51));
      final pngBytes = Uint8List.fromList(img.encodePng(sample));

      const mean = [0.485, 0.456, 0.406];
      const std = [0.229, 0.224, 0.225];
      final tensor = preprocessImageBytes(
        PreprocessRequest(
          imageBytes: pngBytes,
          inputSize: 224,
          mean: mean,
          std: std,
        ),
      );

      const plane = 224 * 224;
      expect(tensor.length, 3 * plane);

      final expectedR = (102 / 255.0 - mean[0]) / std[0];
      final expectedG = (153 / 255.0 - mean[1]) / std[1];
      final expectedB = (51 / 255.0 - mean[2]) / std[2];

      expect(tensor[0], closeTo(expectedR, 1e-4));
      expect(tensor[plane], closeTo(expectedG, 1e-4));
      expect(tensor[2 * plane], closeTo(expectedB, 1e-4));
      expect(tensor[plane - 1], closeTo(expectedR, 1e-4));
      expect(tensor[3 * plane - 1], closeTo(expectedB, 1e-4));
    });
  });

  group('offline assets consistency', () {
    test('every label in model_meta.json has a matching Indonesian disease guide', () {
      final metaMap = jsonDecode(File('assets/models/model_meta.json').readAsStringSync())
          as Map<String, dynamic>;
      final meta = ModelMetadata.fromJson(metaMap);

      final diseaseList = jsonDecode(File('assets/data/diseases_id.json').readAsStringSync())
          as List<dynamic>;
      final diseases = diseaseList
          .map((e) => DiseaseInfo.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();

      expect(meta.labels.length, 8);
      expect(diseases.length, 8);
      expect(File(meta.modelAsset).existsSync(), isTrue);

      final byLabel = {for (final d in diseases) d.label: d};
      for (final label in meta.labels) {
        final d = byLabel[label];
        expect(d, isNotNull, reason: 'Missing Indonesian entry for $label');
        expect(d!.nameId, isNotEmpty);
        expect(d.summary, isNotEmpty);
        expect(d.symptoms, isNotEmpty);
        expect(d.organicTreatment, isNotEmpty);
        expect(d.prevention, isNotEmpty);
      }
    });
  });
}

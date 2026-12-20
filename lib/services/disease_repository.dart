import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/disease_info.dart';

class DiseaseRepository {
  DiseaseRepository._();

  static final DiseaseRepository instance = DiseaseRepository._();

  List<DiseaseInfo> _diseases = const [];
  Map<String, DiseaseInfo> _byLabel = const {};
  ModelMetadata? _metadata;

  List<DiseaseInfo> get all => _diseases;
  ModelMetadata? get metadata => _metadata;

  Future<void> load() async {
    if (_diseases.isNotEmpty && _metadata != null) return;

    final diseaseJson = await rootBundle.loadString('assets/data/diseases_id.json');
    final decoded = jsonDecode(diseaseJson) as List<dynamic>;
    _diseases = decoded
        .map((e) => DiseaseInfo.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(growable: false);
    _byLabel = {
      for (final d in _diseases) d.label: d,
    };

    final metaJson = await rootBundle.loadString('assets/models/model_meta.json');
    _metadata = ModelMetadata.fromJson(
      Map<String, dynamic>.from(jsonDecode(metaJson) as Map),
    );
  }

  DiseaseInfo findByLabel(String label) {
    final direct = _byLabel[label];
    if (direct != null) return direct;

    final normalized = label.toLowerCase().replaceAll('_', ' ').trim();
    for (final d in _diseases) {
      if (d.label.toLowerCase() == normalized ||
          d.datasetKey.toLowerCase().replaceAll('_', ' ') == normalized) {
        return d;
      }
    }

    return DiseaseInfo(
      label: label,
      datasetKey: label,
      nameId: label,
      scientificName: '',
      isHealthy: label.toLowerCase() == 'healthy',
      severity: 'medium',
      severityLabel: 'Perlu Dicek',
      accentHex: '#2E7D32',
      bgHex: '#E8F5E9',
      summary: 'Hasil deteksi offline. Konsultasikan dengan penyuluh pertanian untuk konfirmasi.',
      symptoms: const [],
      causes: const [],
      organicTreatment: const [],
      chemicalTreatment: const [],
      prevention: const [],
    );
  }
}

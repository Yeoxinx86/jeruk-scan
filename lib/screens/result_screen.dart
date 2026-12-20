import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/disease_info.dart';
import '../services/disease_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/citrus_ui.dart';

class ResultScreen extends StatelessWidget {
  final ScanResult result;
  final Uint8List? previewBytes;

  const ResultScreen({
    super.key,
    required this.result,
    this.previewBytes,
  });

  @override
  Widget build(BuildContext context) {
    final info = DiseaseRepository.instance.findByLabel(result.predictedLabel);
    final accent =
        result.isLowConfidence ? AppColors.warning : parseHexColor(info.accentHex);
    final bg =
        result.isLowConfidence ? AppColors.warningSoft : parseHexColor(info.bgHex);
    final thresholdPct =
        ((DiseaseRepository.instance.metadata?.confidenceThreshold ?? 0.45) * 100)
            .toStringAsFixed(0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hasil Diagnosis'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: OfflineBadge(label: 'Lokal'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          // Photo card
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: AspectRatio(
              aspectRatio: 1.25,
              child: _buildPhoto(),
            ),
          ),
          const SizedBox(height: 16),

          // Low confidence banner
          if (result.isLowConfidence) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.warningSoft,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.warning_amber_rounded,
                      color: AppColors.warning, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Tingkat keyakinan di bawah $thresholdPct%. Pastikan foto menampilkan 1 daun jeruk secara dekat, fokus tajam, dan di bawah cahaya matahari yang cukup, lalu pindai ulang.',
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF78350F),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Primary Diagnosis Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        result.isLowConfidence
                            ? Icons.help_outline_rounded
                            : info.isHealthy
                                ? Icons.verified_rounded
                                : Icons.healing_rounded,
                        color: accent,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            info.nameId,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.4,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            info.scientificName.isNotEmpty
                                ? '${info.label} • ${info.scientificName}'
                                : info.label,
                            style: const TextStyle(
                              fontSize: 12,
                              fontStyle: FontStyle.italic,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    SeverityBadge(info: info),
                    _MetaPill(
                      icon: Icons.analytics_rounded,
                      text: 'Keyakinan ${(result.confidence * 100).toStringAsFixed(1)}%',
                    ),
                    _MetaPill(
                      icon: Icons.speed_rounded,
                      text: '${result.inferenceMs} ms',
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  info.summary,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.48,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Dipindai ${formatFullDate(result.scannedAt)} • Tersimpan di riwayat lokal',
                  style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Top 3 probability breakdown
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Probabilitas Teratas (Top 3)',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                for (var i = 0; i < result.topScores.length; i++) ...[
                  Builder(
                    builder: (_) {
                      final s = result.topScores[i];
                      final d = DiseaseRepository.instance.findByLabel(s.label);
                      final barColor = i == 0
                          ? (result.isLowConfidence
                              ? AppColors.warning
                              : parseHexColor(d.accentHex))
                          : AppColors.textMuted;
                      return ConfidenceBar(
                        label: d.nameId,
                        sublabel: '(${d.label})',
                        probability: s.probability,
                        color: barColor,
                        highlight: i == 0,
                      );
                    },
                  ),
                  if (i < result.topScores.length - 1) const SizedBox(height: 12),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Agronomic guidance sections
          DiseaseDetailSections(info: info),
          const SizedBox(height: 16),

          // Disclaimer
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, size: 18, color: AppColors.textSecondary),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Diagnosis AI bersifat pendukung dan tidak menggantikan pemeriksaan penyuluh pertanian (PPL) atau ahli agronomi setempat.',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          ElevatedButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.document_scanner_rounded),
            label: const Text('Pindai Daun Lainnya'),
          ),
        ],
      ),
    );
  }

  Widget _buildPhoto() {
    if (previewBytes != null && previewBytes!.isNotEmpty) {
      return Image.memory(previewBytes!, fit: BoxFit.cover);
    }
    if (!kIsWeb && result.imagePath.isNotEmpty) {
      return Image.file(
        File(result.imagePath),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() => Container(
        color: AppColors.surfaceMuted,
        alignment: Alignment.center,
        child: const Icon(Icons.eco_rounded, size: 64, color: AppColors.primaryMid),
      );
}

class _MetaPill extends StatelessWidget {
  final IconData icon;
  final String text;

  const _MetaPill({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.textSecondary),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class DiseaseDetailSections extends StatelessWidget {
  final DiseaseInfo info;

  const DiseaseDetailSections({super.key, required this.info});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (info.symptoms.isNotEmpty) ...[
          _SectionCard(
            title: 'Gejala Umum',
            icon: Icons.visibility_rounded,
            accent: AppColors.citrus,
            items: info.symptoms,
          ),
          const SizedBox(height: 12),
        ],
        if (info.causes.isNotEmpty) ...[
          _SectionCard(
            title: 'Penyebab & Pemicu',
            icon: Icons.biotech_rounded,
            accent: AppColors.textSecondary,
            items: info.causes,
          ),
          const SizedBox(height: 12),
        ],
        if (info.organicTreatment.isNotEmpty) ...[
          _SectionCard(
            title: 'Penanganan Organik / Budidaya',
            icon: Icons.compost_rounded,
            accent: AppColors.primary,
            items: info.organicTreatment,
          ),
          const SizedBox(height: 12),
        ],
        if (info.chemicalTreatment.isNotEmpty) ...[
          _SectionCard(
            title: 'Pengendalian Kimia (Bila Perlu)',
            icon: Icons.science_rounded,
            accent: AppColors.danger,
            items: info.chemicalTreatment,
          ),
          const SizedBox(height: 12),
        ],
        if (info.prevention.isNotEmpty)
          _SectionCard(
            title: 'Pencegahan',
            icon: Icons.shield_rounded,
            accent: AppColors.primaryMid,
            items: info.prevention,
          ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color accent;
  final List<String> items;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.accent,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 19, color: accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item,
                      style: const TextStyle(
                        fontSize: 13.3,
                        height: 1.44,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../models/disease_info.dart';
import '../services/disease_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/citrus_ui.dart';
import 'result_screen.dart';

class GuideScreen extends StatefulWidget {
  const GuideScreen({super.key});

  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends State<GuideScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final all = DiseaseRepository.instance.all;
    final meta = DiseaseRepository.instance.metadata;
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? all
        : all
            .where((d) =>
                d.nameId.toLowerCase().contains(q) ||
                d.label.toLowerCase().contains(q) ||
                d.summary.toLowerCase().contains(q))
            .toList();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        children: [
          const Text(
            'Panduan Penyakit Jeruk',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Referensi offline lengkap untuk 8 kelas yang dikenali model AI.',
            style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),

          // Search box
          TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Cari penyakit (contoh: kanker, tungau)...',
              hintStyle: const TextStyle(fontSize: 13.5, color: AppColors.textMuted),
              prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textMuted),
              filled: true,
              fillColor: AppColors.surface,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
              ),
            ),
          ),
          const SizedBox(height: 16),

          for (final info in filtered) ...[
            _GuideCard(
              info: info,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => DiseaseDetailScreen(info: info)),
              ),
            ),
            const SizedBox(height: 10),
          ],

          if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Text(
                  'Tidak ditemukan penyakit yang cocok.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            ),

          const SizedBox(height: 14),

          // Model attribution card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.memory_rounded, color: AppColors.primary, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Tentang Model AI Offline',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _SpecRow(label: 'Model', value: meta?.modelId ?? 'ixrbhii/citrus-disease-convnext'),
                _SpecRow(label: 'Arsitektur', value: meta?.architecture ?? 'convnext_small'),
                _SpecRow(
                  label: 'Format Runtime',
                  value: meta != null
                      ? '${meta.format.toUpperCase()} (${meta.fileSizeMb} MB)'
                      : 'ONNX FP16',
                ),
                _SpecRow(
                  label: 'Resolusi Input',
                  value: '${meta?.inputSize ?? 224} × ${meta?.inputSize ?? 224} RGB',
                ),
                _SpecRow(label: 'Lisensi', value: meta?.license ?? 'CC-BY-4.0'),
                const SizedBox(height: 10),
                Text(
                  'Kredit: ${meta?.credit ?? "Multi-crop disease models, IXR (agritechixr) & LeafNet"}. Semua proses inferensi berjalan 100% lokal di perangkat tanpa mengirim foto ke server.',
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.4,
                    color: AppColors.textMuted,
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

class _GuideCard extends StatelessWidget {
  final DiseaseInfo info;
  final VoidCallback onTap;

  const _GuideCard({required this.info, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final accent = parseHexColor(info.accentHex);
    final bg = parseHexColor(info.bgHex, fallback: AppColors.primarySoft);

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  info.isHealthy ? Icons.verified_rounded : Icons.eco_rounded,
                  color: accent,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            info.nameId,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        SeverityBadge(info: info),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      info.label,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      info.summary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.38,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DiseaseDetailScreen extends StatelessWidget {
  final DiseaseInfo info;

  const DiseaseDetailScreen({super.key, required this.info});

  @override
  Widget build(BuildContext context) {
    final accent = parseHexColor(info.accentHex);
    final bg = parseHexColor(info.bgHex, fallback: AppColors.primarySoft);

    return Scaffold(
      appBar: AppBar(title: Text(info.nameId)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: accent.withValues(alpha: 0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SeverityBadge(info: info),
                const SizedBox(height: 10),
                Text(
                  info.nameId,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: accent,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  info.scientificName.isNotEmpty
                      ? '${info.label} • ${info.scientificName}'
                      : info.label,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontStyle: FontStyle.italic,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  info.summary,
                  style: const TextStyle(
                    fontSize: 13.8,
                    height: 1.48,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          DiseaseDetailSections(info: info),
        ],
      ),
    );
  }
}

class _SpecRow extends StatelessWidget {
  final String label;
  final String value;

  const _SpecRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

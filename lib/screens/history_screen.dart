import 'package:flutter/material.dart';

import '../models/disease_info.dart';
import '../services/disease_repository.dart';
import '../services/scan_history_service.dart';
import '../theme/app_theme.dart';
import '../widgets/citrus_ui.dart';
import 'result_screen.dart';

enum _HistoryFilter { all, diseased, healthy, unsure }

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  _HistoryFilter _filter = _HistoryFilter.all;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListenableBuilder(
        listenable: ScanHistoryService.instance,
        builder: (context, _) {
          final allItems = ScanHistoryService.instance.items;
          final healthyCount = allItems
              .where((e) =>
                  !e.isLowConfidence &&
                  DiseaseRepository.instance.findByLabel(e.predictedLabel).isHealthy)
              .length;
          final diseasedCount = allItems
              .where((e) =>
                  !e.isLowConfidence &&
                  !DiseaseRepository.instance.findByLabel(e.predictedLabel).isHealthy)
              .length;

          final filtered = allItems.where((item) {
            final info = DiseaseRepository.instance.findByLabel(item.predictedLabel);
            switch (_filter) {
              case _HistoryFilter.all:
                return true;
              case _HistoryFilter.diseased:
                return !item.isLowConfidence && !info.isHealthy;
              case _HistoryFilter.healthy:
                return !item.isLowConfidence && info.isHealthy;
              case _HistoryFilter.unsure:
                return item.isLowConfidence;
            }
          }).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 14, 8),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Riwayat Pindai',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.4,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (allItems.isNotEmpty)
                      TextButton.icon(
                        onPressed: () => _confirmClearAll(context),
                        icon: const Icon(Icons.delete_outline_rounded,
                            size: 18, color: AppColors.danger),
                        label: const Text(
                          'Hapus Semua',
                          style: TextStyle(color: AppColors.danger, fontSize: 12.5),
                        ),
                      ),
                  ],
                ),
              ),

              // Summary stats
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    _StatBox(
                      label: 'Total Scan',
                      value: '${allItems.length}',
                      color: AppColors.textPrimary,
                    ),
                    const SizedBox(width: 10),
                    _StatBox(
                      label: 'Terdeteksi Sakit',
                      value: '$diseasedCount',
                      color: AppColors.danger,
                    ),
                    const SizedBox(width: 10),
                    _StatBox(
                      label: 'Sehat',
                      value: '$healthyCount',
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Filter chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    _FilterChip(
                      label: 'Semua',
                      selected: _filter == _HistoryFilter.all,
                      onTap: () => setState(() => _filter = _HistoryFilter.all),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Sakit',
                      selected: _filter == _HistoryFilter.diseased,
                      onTap: () => setState(() => _filter = _HistoryFilter.diseased),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Sehat',
                      selected: _filter == _HistoryFilter.healthy,
                      onTap: () => setState(() => _filter = _HistoryFilter.healthy),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Kurang Yakin',
                      selected: _filter == _HistoryFilter.unsure,
                      onTap: () => setState(() => _filter = _HistoryFilter.unsure),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: const BoxDecoration(
                                  color: AppColors.surfaceMuted,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.history_rounded,
                                    size: 32, color: AppColors.textMuted),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                allItems.isEmpty
                                    ? 'Belum ada riwayat pindai'
                                    : 'Tidak ada data pada filter ini',
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Hasil scan disimpan lokal di perangkat tanpa memerlukan koneksi internet.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                        itemCount: filtered.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 10),
                        itemBuilder: (context, idx) {
                          final scan = filtered[idx];
                          return Dismissible(
                            key: ValueKey(scan.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              decoration: BoxDecoration(
                                color: AppColors.dangerSoft,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: const Icon(Icons.delete_rounded,
                                  color: AppColors.danger),
                            ),
                            onDismissed: (_) =>
                                ScanHistoryService.instance.delete(scan.id),
                            child: RecentScanCard(
                              scan: scan,
                              onTap: () => _open(context, scan),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _open(BuildContext context, ScanResult scan) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ResultScreen(result: scan)),
    );
  }

  Future<void> _confirmClearAll(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus semua riwayat?'),
        content: const Text(
          'Semua foto dan hasil diagnosis lokal akan dihapus permanen dari perangkat.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ScanHistoryService.instance.clearAll();
    }
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatBox({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.surface,
      side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
      labelStyle: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: selected ? Colors.white : AppColors.textSecondary,
      ),
      showCheckmark: false,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    );
  }
}

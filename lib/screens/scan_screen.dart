import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/disease_info.dart';
import '../services/citrus_classifier_service.dart';
import '../services/scan_history_service.dart';
import '../theme/app_theme.dart';
import '../widgets/citrus_ui.dart';
import 'result_screen.dart';

class ScanScreen extends StatefulWidget {
  final bool modelReady;
  final String? modelError;
  final VoidCallback onRetryInit;

  const ScanScreen({
    super.key,
    required this.modelReady,
    required this.modelError,
    required this.onRetryInit,
  });

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _isScanning = false;

  Future<void> _pickAndScan(ImageSource source) async {
    if (_isScanning) return;
    if (!widget.modelReady) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Model AI offline sedang disiapkan, mohon tunggu sebentar.'),
        ),
      );
      return;
    }

    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 92,
      );
      if (file == null) return;

      setState(() => _isScanning = true);
      final Uint8List bytes = await file.readAsBytes();
      final scanId = 'scan_${DateTime.now().millisecondsSinceEpoch}';
      final savedPath = await ScanHistoryService.instance.persistImage(bytes, scanId);

      final result = await CitrusClassifierService.instance.classifyBytes(
        imageBytes: bytes,
        savedImagePath: savedPath,
        scanId: scanId,
      );

      await ScanHistoryService.instance.add(result);

      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ResultScreen(result: result, previewBytes: bytes),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text('Gagal memindai foto: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isScanning = false);
      }
    }
  }

  void _openHistoryResult(ScanResult scan) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ResultScreen(result: scan)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final meta = CitrusClassifierService.instance.metadata;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          // Header
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.citrusLight, AppColors.citrus],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.spa_rounded, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'JerukScan',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.4,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Deteksi penyakit daun jeruk',
                      style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const OfflineBadge(label: '100% Offline'),
            ],
          ),
          const SizedBox(height: 18),

          // Model readiness banner
          _buildModelStatusBanner(meta),
          const SizedBox(height: 18),

          // Hero scan frame
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.05),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                AspectRatio(
                  aspectRatio: 1.08,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFF0F6EA), Color(0xFFE5F0DC)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned.fill(
                          child: Padding(
                            padding: const EdgeInsets.all(22),
                            child: CustomPaint(
                              painter: ScanFramePainter(
                                color: _isScanning
                                    ? AppColors.citrus
                                    : AppColors.primaryMid,
                              ),
                            ),
                          ),
                        ),
                        if (_isScanning)
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(
                                width: 42,
                                height: 42,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3.5,
                                  color: AppColors.citrus,
                                ),
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'Menganalisis daun jeruk...',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Berjalan lokal di perangkat (tanpa internet)',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 28),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 72,
                                  height: 72,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.primary.withValues(alpha: 0.12),
                                        blurRadius: 16,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.eco_rounded,
                                    color: AppColors.primary,
                                    size: 38,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'Posisikan 1 daun jeruk\ndi tengah bingkai',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                    height: 1.3,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Dapat mendeteksi 8 kondisi termasuk kanker, bercak hitam, hawar bakteri, embun jelaga & tungau.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.35,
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
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed:
                            (_isScanning || !widget.modelReady) ? null : () => _pickAndScan(ImageSource.camera),
                        icon: const Icon(Icons.photo_camera_rounded, size: 20),
                        label: const Text('Ambil Foto'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed:
                            (_isScanning || !widget.modelReady) ? null : () => _pickAndScan(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_rounded, size: 20),
                        label: const Text('Galeri'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Photo tips
          const Text(
            'Tips Foto Akurat',
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: const [
                _TipChip(icon: Icons.filter_1_rounded, label: '1 daun memenuhi foto'),
                SizedBox(width: 8),
                _TipChip(icon: Icons.wb_sunny_rounded, label: 'Cahaya alami terang'),
                SizedBox(width: 8),
                _TipChip(icon: Icons.center_focus_strong_rounded, label: 'Fokus tajam & jelas'),
                SizedBox(width: 8),
                _TipChip(icon: Icons.do_not_disturb_on_rounded, label: 'Hindari bayangan gelap'),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // Latest scans preview
          ListenableBuilder(
            listenable: ScanHistoryService.instance,
            builder: (context, _) {
              final items = ScanHistoryService.instance.items;
              if (items.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.history_rounded, color: AppColors.textMuted),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Belum ada riwayat pindai. Semua hasil scan tersimpan otomatis secara lokal di HP.',
                          style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                        ),
                      ),
                    ],
                  ),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Pemindaian Terakhir',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final scan in items.take(2)) ...[
                    RecentScanCard(scan: scan, onTap: () => _openHistoryResult(scan)),
                    const SizedBox(height: 10),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildModelStatusBanner(ModelMetadata? meta) {
    if (widget.modelError != null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.dangerSoft,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.danger.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline_rounded, color: AppColors.danger, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Model gagal dimuat: ${widget.modelError}',
                style: const TextStyle(fontSize: 12.5, color: AppColors.danger),
              ),
            ),
            TextButton(
              onPressed: widget.onRetryInit,
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    if (!widget.modelReady) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.citrusSoft,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.citrus),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Menyiapkan model AI ConvNeXt offline di perangkat...',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.14)),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'ConvNeXt-Small Siap • ${meta?.labels.length ?? 8} kelas • ${meta != null ? "${meta.fileSizeMb} MB" : "lokal"}',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TipChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _TipChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.citrus),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

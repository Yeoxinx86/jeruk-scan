import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/disease_info.dart';

class ScanHistoryService extends ChangeNotifier {
  ScanHistoryService._();

  static final ScanHistoryService instance = ScanHistoryService._();
  static const String _storageKey = 'jeruk_scan_history_v1';

  final List<ScanResult> _items = [];
  bool _loaded = false;

  List<ScanResult> get items => List.unmodifiable(_items);

  Future<void> load() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    _items.clear();
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        for (final entry in decoded) {
          _items.add(ScanResult.fromJson(Map<String, dynamic>.from(entry as Map)));
        }
      } catch (_) {
        // Ignore corrupted legacy history cleanly
      }
    }
    _loaded = true;
    notifyListeners();
  }

  Future<String> persistImage(Uint8List bytes, String scanId) async {
    if (kIsWeb) return '';
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/scan_photos');
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }
    final file = File('${folder.path}/$scanId.jpg');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  Future<void> add(ScanResult result) async {
    await load();
    _items.removeWhere((e) => e.id == result.id);
    _items.insert(0, result);
    // Keep last 100 scans to preserve device storage
    if (_items.length > 100) {
      final removed = _items.sublist(100);
      _items.removeRange(100, _items.length);
      for (final old in removed) {
        await _deleteImageFile(old.imagePath);
      }
    }
    await _save();
    notifyListeners();
  }

  Future<void> delete(String id) async {
    await load();
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx == -1) return;
    final removed = _items.removeAt(idx);
    await _deleteImageFile(removed.imagePath);
    await _save();
    notifyListeners();
  }

  Future<void> clearAll() async {
    await load();
    for (final item in _items) {
      await _deleteImageFile(item.imagePath);
    }
    _items.clear();
    await _save();
    notifyListeners();
  }

  Future<void> _deleteImageFile(String path) async {
    if (kIsWeb || path.isEmpty) return;
    try {
      final f = File(path);
      if (await f.exists()) {
        await f.delete();
      }
    } catch (_) {}
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_items.map((e) => e.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
  }
}

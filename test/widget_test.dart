import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeruk_scan/main.dart';
import 'package:jeruk_scan/screens/guide_screen.dart';
import 'package:jeruk_scan/screens/history_screen.dart';
import 'package:jeruk_scan/theme/app_theme.dart';

void main() {
  testWidgets('Bottom navigation and core screens render cleanly', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: const Scaffold(body: HistoryScreen()),
      ),
    );
    await tester.pump();
    expect(find.text('Riwayat Pindai'), findsOneWidget);
    expect(find.text('Total Scan'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: const Scaffold(body: GuideScreen()),
      ),
    );
    await tester.pump();
    expect(find.text('Panduan Penyakit Jeruk'), findsOneWidget);

    await tester.pumpWidget(const JerukScanApp());
    await tester.pump();
    expect(find.text('JerukScan'), findsOneWidget);
    expect(find.text('100% Offline'), findsOneWidget);
    expect(find.text('Ambil Foto'), findsOneWidget);
    expect(find.text('Galeri'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/guide_screen.dart';
import 'screens/history_screen.dart';
import 'screens/scan_screen.dart';
import 'services/citrus_classifier_service.dart';
import 'services/disease_repository.dart';
import 'services/scan_history_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  await DiseaseRepository.instance.load();
  await ScanHistoryService.instance.load();
  runApp(const JerukScanApp());
}

class JerukScanApp extends StatelessWidget {
  const JerukScanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'JerukScan',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  bool _modelReady = false;
  String? _modelError;

  @override
  void initState() {
    super.initState();
    _initModel();
  }

  Future<void> _initModel() async {
    setState(() {
      _modelReady = false;
      _modelError = null;
    });
    try {
      await CitrusClassifierService.instance.initialize();
      if (!mounted) return;
      setState(() => _modelReady = true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _modelError = e.toString());
    }
  }

  @override
  void dispose() {
    CitrusClassifierService.instance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      ScanScreen(
        modelReady: _modelReady,
        modelError: _modelError,
        onRetryInit: _initModel,
      ),
      const HistoryScreen(),
      const GuideScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _tabIndex, children: pages),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border, width: 1)),
        ),
        child: NavigationBar(
          selectedIndex: _tabIndex,
          onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.document_scanner_outlined),
              selectedIcon: Icon(Icons.document_scanner_rounded),
              label: 'Pindai',
            ),
            NavigationDestination(
              icon: Icon(Icons.history_outlined),
              selectedIcon: Icon(Icons.history_rounded),
              label: 'Riwayat',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book_rounded),
              label: 'Panduan',
            ),
          ],
        ),
      ),
    );
  }
}

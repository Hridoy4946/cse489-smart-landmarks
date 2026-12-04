import 'package:flutter/material.dart';
import 'screens/splash_screen.dart';
import 'services/background_worker.dart';
import 'services/landmark_repository.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await BackgroundWorker.initialize();
  runApp(const SmartLandmarksApp());
}

class SmartLandmarksApp extends StatefulWidget {
  const SmartLandmarksApp({super.key});

  @override
  State<SmartLandmarksApp> createState() => _SmartLandmarksAppState();
}

class _SmartLandmarksAppState extends State<SmartLandmarksApp> {
  late final LandmarkRepository _repository;

  @override
  void initState() {
    super.initState();
    _repository = LandmarkRepository();
  }

  @override
  void dispose() {
    _repository.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const primaryDark = Color(0xFF0F172A); // Deep Slate
    const surfaceDark = Color(0xFF1E293B); // Dark Card Slate
    const accentEmerald = Color(0xFF10B981); // Vibrant Emerald
    const borderDark = Color(0xFF334155);

    return MaterialApp(
      title: 'CSE 489 Smart Landmarks',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: primaryDark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: accentEmerald,
          primary: accentEmerald,
          secondary: const Color(0xFF34D399),
          surface: surfaceDark,
          surfaceContainerLowest: primaryDark,
          brightness: Brightness.dark,
        ),
        appBarTheme: const AppBarTheme(
          centerTitle: false,
          elevation: 0,
          backgroundColor: surfaceDark,
          foregroundColor: Colors.white,
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: surfaceDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: borderDark, width: 1),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: surfaceDark,
          elevation: 8,
          indicatorColor: accentEmerald.withValues(alpha: 0.2),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: primaryDark,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: borderDark),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: borderDark),
          ),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: primaryDark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: accentEmerald,
          primary: accentEmerald,
          brightness: Brightness.dark,
        ),
      ),
      home: SplashScreen(repository: _repository),
    );
  }
}

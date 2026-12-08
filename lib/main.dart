import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'data/database_service.dart';
import 'data/patient_repository.dart';
import 'data/consultation_repository.dart';
import 'services/auth_service.dart';
import 'services/patient_service.dart';
import 'services/consultation_service.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PatientRegistryApp());
}

class PatientRegistryApp extends StatefulWidget {
  const PatientRegistryApp({super.key});
  @override
  State<PatientRegistryApp> createState() => _PatientRegistryAppState();
}

class _PatientRegistryAppState extends State<PatientRegistryApp>
    with WidgetsBindingObserver {
  final _db = DatabaseService();
  final _auth = AuthService();
  late final PatientRepository _patientRepository = PatientRepository(_db);
  late final PatientService _patients = PatientService(_patientRepository);
  late final ConsultationService _consultations = ConsultationService(
    ConsultationRepository(_db),
    _patientRepository,
  );
  bool _unlocked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_db.close());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_unlocked &&
        (state == AppLifecycleState.paused ||
            state == AppLifecycleState.hidden)) {
      unawaited(_logout());
    }
  }

  Future<void> _unlock(String key) async {
    await _db.open(key);
    if (mounted) setState(() => _unlocked = true);
  }

  Future<void> _logout() async {
    if (mounted) setState(() => _unlocked = false);
    await _db.close();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Registro de pacientes',
    debugShowCheckedModeBanner: false,
    locale: const Locale('es'),
    supportedLocales: const [Locale('es')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF205DA8)),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(0, 50)),
      ),
    ),
    home: _unlocked
        ? HomeScreen(
            patients: _patients,
            consultations: _consultations,
            onLogout: _logout,
          )
        : LoginScreen(auth: _auth, onUnlock: _unlock),
  );
}

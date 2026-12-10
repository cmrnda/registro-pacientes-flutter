// RNF2 — Respuesta menor a 2 segundos.
// Prueba de integración que se ejecuta en el dispositivo Android (modo profile).
// Prepara una base de prueba con datos ficticios (1.000 pacientes y 5.000
// consultas) usando las clases reales de la aplicación y mide:
//   * Tiempo de servicio: llamada directa al método del servicio (lógica +
//     persistencia SQLCipher), sin interfaz.
//   * Tiempo total observado en la interfaz: desde el toque del botón hasta que
//     el resultado esperado está dibujado en pantalla (frames incluidos).
// Este archivo es arnés de prueba: no forma parte del producto.
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:registro_pacientes/data/consultation_repository.dart';
import 'package:registro_pacientes/data/database_service.dart';
import 'package:registro_pacientes/data/patient_repository.dart';
import 'package:registro_pacientes/main.dart';
import 'package:registro_pacientes/models/medical_consultation.dart';
import 'package:registro_pacientes/models/patient.dart';
import 'package:registro_pacientes/services/auth_service.dart';
import 'package:registro_pacientes/services/consultation_service.dart';
import 'package:registro_pacientes/services/patient_service.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

const _password = 'RendimientoQA2026'; // Contraseña solo de prueba.
const _reps = 20;
const _patients = 1000;
const _consultations = 5000;
const _heavyCi = '1000001'; // Paciente con 50 consultas.

final _firstNames = [
  'Ana',
  'Luis',
  'Carmen',
  'Jorge',
  'Rosa',
  'Mario',
  'Elena',
  'Pedro',
  'Lucia',
  'Raul',
];
final _lastNames = [
  'Quispe',
  'Mamani',
  'Condori',
  'Rojas',
  'Flores',
  'Vargas',
  'Choque',
  'Gutierrez',
  'Lopez',
  'Torrez',
];

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final results = <String, List<double>>{};
  void record(String key, Duration d) =>
      (results[key] ??= []).add(d.inMicroseconds / 1000.0);

  Future<void> waitFor(
    WidgetTester tester,
    Finder finder, {
    Duration timeout = const Duration(seconds: 15),
  }) async {
    final sw = Stopwatch()..start();
    while (finder.evaluate().isEmpty) {
      if (sw.elapsed > timeout)
        throw TestFailure(
          'Tiempo agotado: $finder. Textos visibles: ${find.byType(Text).evaluate().map((e) => (e.widget as Text).data).join(' | ')}',
        );
      await tester.pump(const Duration(milliseconds: 1));
    }
  }

  Future<void> typeInto(WidgetTester tester, Finder field, String value) async {
    final editable = find.descendant(
      of: field,
      matching: find.byType(EditableText),
    );
    final target = editable.evaluate().isNotEmpty ? editable.first : field;
    tester.widget<EditableText>(target).controller.text = value;
    await tester.pump();
  }

  Future<void> prepare(WidgetTester tester, Finder target) async {
    FocusManager.instance.primaryFocus?.unfocus();
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 25));
    }
    await tester.ensureVisible(target);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 25));
    }
  }

  Future<void> tapOn(WidgetTester tester, Finder target) async {
    await prepare(tester, target);
    await tester.tap(target);
    await tester.pump();
  }

  Future<Duration> timeUntil(
    WidgetTester tester,
    Finder tap,
    Finder done,
  ) async {
    await prepare(tester, tap);
    final sw = Stopwatch()..start();
    await tester.tap(tap);
    await tester.pump();
    await waitFor(tester, done);
    sw.stop();
    return sw.elapsed;
  }

  void clearSnackBars(WidgetTester tester) {
    for (final e in find.byType(ScaffoldMessenger).evaluate()) {
      ((e as StatefulElement).state as ScaffoldMessengerState).clearSnackBars();
    }
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 25));
    }
  }

  testWidgets(
    'RNF2 — mediciones de rendimiento',
    (tester) async {
      // 1. Estado limpio y contraseña de prueba.
      const storage = FlutterSecureStorage(
        aOptions: AndroidOptions(encryptedSharedPreferences: true),
      );
      await storage.deleteAll();
      await deleteDatabase(p.join(await getDatabasesPath(), 'patients.db'));
      final auth = AuthService();
      final key = await auth.configure(_password);

      // 2. Carga de datos ficticios con las clases reales.
      final db = DatabaseService();
      await db.open(key);
      final seed = Stopwatch()..start();
      await db.database.transaction((txn) async {
        final batch = txn.batch();
        for (var i = 0; i < _patients; i++) {
          batch.insert(
            'patients',
            Patient(
              ci: '${1000000 + i}',
              firstName: _firstNames[i % 10],
              lastName:
                  '${_lastNames[(i ~/ 10) % 10]} ${_lastNames[(i ~/ 100) % 10]}',
              birthDate: DateTime(1950 + i % 60, 1 + i % 12, 1 + i % 28),
              phone: '${70000000 + i}',
            ).toMap(),
          );
        }
        await batch.commit(noResult: true);
      });
      await db.database.transaction((txn) async {
        final batch = txn.batch();
        for (var j = 0; j < _consultations; j++) {
          final patientId = j < 50
              ? 2
              : 1 + (j % _patients); // id 2 = CI 1000001
          batch.insert(
            'consultations',
            MedicalConsultation(
              patientId: patientId,
              date: DateTime(2020, 1, 1).add(Duration(days: j % 2000)),
              reason: 'Motivo ${j.toString().padLeft(4, '0')}',
              diagnosis: 'Diagnostico de prueba $j',
              treatment: 'Tratamiento de prueba $j',
            ).toMap(),
          );
        }
        await batch.commit(noResult: true);
      });
      seed.stop();
      binding.reportData = {'seed_ms': seed.elapsedMilliseconds};

      // 3. Tiempo de servicio (lógica + persistencia, sin interfaz).
      final patientRepo = PatientRepository(db);
      final patientService = PatientService(patientRepo);
      final consultationService = ConsultationService(
        ConsultationRepository(db),
        patientRepo,
      );
      for (var i = 0; i < _reps; i++) {
        var sw = Stopwatch()..start();
        await patientService.registerPatient(
          Patient(
            ci: '${2000000 + i}',
            firstName: 'Servicio',
            lastName: 'Medicion',
            birthDate: DateTime(1990),
            phone: '7${1000000 + i}',
          ),
        );
        record('PERF-01 servicio', sw.elapsed);
        sw = Stopwatch()..start();
        await patientService.searchPatients(
          i.isEven ? '${1000000 + i * 37}' : 'Quispe',
        );
        record('PERF-02 servicio', sw.elapsed);
        sw = Stopwatch()..start();
        await consultationService.registerConsultation(
          patientId: 3,
          date: DateTime.now(),
          reason: 'Servicio $i',
          diagnosis: 'D',
          treatment: 'T',
        );
        record('PERF-03 servicio', sw.elapsed);
        sw = Stopwatch()..start();
        await consultationService.getPatientHistory(2);
        record('PERF-04 servicio', sw.elapsed);
      }
      await db.close();

      // 4. Tiempo total observado en la interfaz real.
      await tester.pumpWidget(const PatientRegistryApp());
      await waitFor(tester, find.text('Ingresar'));
      for (var attempt = 0; attempt < 5; attempt++) {
        await settle(tester);
        await typeInto(tester, find.byType(TextField).first, _password);
        await settle(tester);
        if (find.text('${_password.length}/128').evaluate().isNotEmpty) break;
      }
      await tapOn(tester, find.text('Ingresar'));
      await waitFor(tester, find.text('Menú principal'));

      for (var i = 0; i < _reps; i++) {
        // PERF-01 Registrar paciente.
        await tester.tap(find.text('Registrar paciente'));
        await waitFor(tester, find.text('Guardar paciente'));
        await settle(tester);
        final fields = find.byType(TextField);
        await typeInto(tester, fields.at(0), '${3000000 + i}');
        await typeInto(tester, fields.at(1), 'Interfaz');
        await typeInto(tester, fields.at(2), 'Medicion Prueba');
        await typeInto(tester, fields.at(3), '7${2000000 + i}');
        await tapOn(tester, find.text('Seleccionar fecha'));
        await settle(tester);
        await tester.tap(find.byTooltip('Cambiar a cuadro de texto'));
        await settle(tester);
        await typeInto(
          tester,
          find.descendant(
            of: find.byType(Dialog),
            matching: find.byType(TextField),
          ),
          '15/03/1990',
        );
        await tapOn(
          tester,
          find.textContaining(RegExp('aceptar', caseSensitive: false)),
        );
        await settle(tester);
        clearSnackBars(tester);
        await tester.pump();
        record(
          'PERF-01 interfaz',
          await timeUntil(
            tester,
            find.text('Guardar paciente'),
            find.text('Paciente registrado correctamente.'),
          ),
        );
        await settle(tester);

        // PERF-02 Buscar paciente (alterna CI y apellido con varios resultados).
        await tester.tap(find.text('Buscar paciente'));
        await waitFor(tester, find.text('Buscar'));
        await settle(tester);
        final byCi = i.isEven;
        final ci = '${1000000 + i * 37}';
        await typeInto(
          tester,
          find.byType(TextField).first,
          byCi ? ci : 'Quispe Mamani',
        );
        record(
          'PERF-02 interfaz',
          await timeUntil(
            tester,
            find.text('Buscar'),
            byCi ? find.text('CI: $ci') : find.text('CI: 1000100'),
          ),
        );
        await tapOn(tester, find.byTooltip('Atrás'));
        await settle(tester);

        // PERF-03 Registrar consulta médica.
        await tester.tap(find.text('Registrar consulta médica'));
        await waitFor(tester, find.text('Buscar'));
        await settle(tester);
        await typeInto(tester, find.byType(TextField).first, '1000002');
        await tapOn(tester, find.text('Buscar'));
        await waitFor(tester, find.text('CI: 1000002'));
        await tapOn(tester, find.text('CI: 1000002'));
        await waitFor(tester, find.text('Guardar consulta'));
        await settle(tester);
        final cf = find.byType(TextField);
        await typeInto(tester, cf.at(0), 'Control de rendimiento $i');
        await typeInto(tester, cf.at(1), 'Sin hallazgos');
        await typeInto(tester, cf.at(2), 'Ninguno');
        clearSnackBars(tester);
        await tester.pump();
        record(
          'PERF-03 interfaz',
          await timeUntil(
            tester,
            find.text('Guardar consulta'),
            find.text('Consulta registrada correctamente.'),
          ),
        );
        await settle(tester);

        // PERF-04 Consultar historial (paciente con 50 consultas).
        await tester.tap(find.text('Consultar historial'));
        await waitFor(tester, find.text('Buscar'));
        await settle(tester);
        await typeInto(tester, find.byType(TextField).first, _heavyCi);
        await tapOn(tester, find.text('Buscar'));
        await waitFor(tester, find.text('CI: $_heavyCi'));
        record(
          'PERF-04 interfaz',
          await timeUntil(
            tester,
            find.text('CI: $_heavyCi'),
            find.textContaining('Motivo '),
          ),
        );
        while (find.byTooltip('Atrás').evaluate().isNotEmpty) {
          await tapOn(tester, find.byTooltip('Atrás'));
          await settle(tester);
        }
      }

      binding.reportData = {
        'seed_ms': seed.elapsedMilliseconds,
        'patients': _patients + _reps,
        'consultations': _consultations + _reps,
        'results_ms': results,
      };
    },
    timeout: const Timeout(Duration(minutes: 30)),
  );
}

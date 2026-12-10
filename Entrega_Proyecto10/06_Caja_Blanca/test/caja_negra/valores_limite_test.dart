// Caja negra — análisis de valores límite (valor anterior, igual y posterior a
// cada límite), como pruebas parametrizadas sobre los servicios reales.
// Complementa los casos CN-07 y CN-28–30 ejecutados en el dispositivo.
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:registro_pacientes/data/patient_repository.dart';
import 'package:registro_pacientes/models/patient.dart';
import 'package:registro_pacientes/services/auth_service.dart';
import 'package:registro_pacientes/services/consultation_service.dart';
import 'package:registro_pacientes/services/patient_service.dart';
import 'package:registro_pacientes/services/validation.dart';

import '../support/fakes.dart';

/// Repositorio de pacientes que acepta cualquier inserción.
class _AcceptingPatientRepository implements PatientRepository {
  int inserts = 0;
  @override
  Future<bool> existsByCi(String ci) async => false;
  @override
  Future<int> insert(Patient patient) async => ++inserts;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

String digits(int n) => List.filled(n, '7').join();
String letters(int n) => List.filled(n, 'a').join();

void main() {
  late _AcceptingPatientRepository repo;
  late PatientService patients;

  setUp(() {
    repo = _AcceptingPatientRepository();
    patients = PatientService(repo);
  });

  Future<int> registerPatient({
    String ci = '7654321',
    String first = 'Ana',
    String last = 'Prueba',
    String phone = '70000001',
  }) => patients.registerPatient(
    Patient(
      ci: ci,
      firstName: first,
      lastName: last,
      birthDate: DateTime(2000, 1, 1),
      phone: phone,
    ),
  );

  void boundary(
    String field,
    Map<int, bool> cases,
    Future<Object?> Function(int length) run,
  ) {
    group('VL $field', () {
      cases.forEach((length, valid) {
        test('$length → ${valid ? 'aceptado' : 'rechazado'}', () async {
          if (valid) {
            await expectLater(run(length), completes);
          } else {
            await expectLater(run(length), throwsA(isA<AppException>()));
          }
        });
      });
    });
  }

  // RF1 — cédula: 5 a 10 dígitos.
  boundary('CI (dígitos)', {
    4: false,
    5: true,
    6: true,
    9: true,
    10: true,
    11: false,
  }, (n) => registerPatient(ci: digits(n)));
  // RF1 — teléfono: 7 a 15 dígitos.
  boundary('Teléfono (dígitos)', {
    6: false,
    7: true,
    8: true,
    14: true,
    15: true,
    16: false,
  }, (n) => registerPatient(phone: digits(n)));
  // RF1 — nombres y apellidos: hasta 80 caracteres.
  boundary('Nombres (caracteres)', {
    79: true,
    80: true,
    81: false,
  }, (n) => registerPatient(first: letters(n)));
  boundary('Apellidos (caracteres)', {
    79: true,
    80: true,
    81: false,
  }, (n) => registerPatient(last: letters(n)));
  // RF2 — búsqueda por CI usa el mismo patrón.
  boundary(
    'Búsqueda por CI (dígitos)',
    {4: false, 5: true, 10: true, 11: false},
    (n) => PatientService(FakePatientRepository()).searchPatients(digits(n)),
  );

  // RF3 — longitudes de la consulta médica.
  ConsultationService consultation() => ConsultationService(
    FakeConsultationRepository(),
    FakePatientRepository(),
  );
  Future<int> consult({
    String r = 'Motivo',
    String d = 'Diagnóstico',
    String t = 'Tratamiento',
  }) => consultation().registerConsultation(
    patientId: 1,
    date: DateTime.now(),
    reason: r,
    diagnosis: d,
    treatment: t,
  );
  boundary('Motivo (caracteres)', {
    499: true,
    500: true,
    501: false,
  }, (n) => consult(r: letters(n)));
  boundary('Diagnóstico (caracteres)', {
    999: true,
    1000: true,
    1001: false,
  }, (n) => consult(d: letters(n)));
  boundary('Tratamiento (caracteres)', {
    999: true,
    1000: true,
    1001: false,
  }, (n) => consult(t: letters(n)));

  // RNF1 — contraseña: 8 a 128 caracteres.
  Future<String> configure(int n) {
    FlutterSecureStorage.setMockInitialValues({});
    return AuthService().configure(letters(n));
  }

  boundary('Contraseña mínima', {7: false, 8: true, 9: true}, configure);
  boundary('Contraseña máxima', {127: true, 128: true, 129: false}, configure);

  test('CN-28: 129 caracteres muestra el mensaje del servicio', () async {
    FlutterSecureStorage.setMockInitialValues({});
    await expectLater(
      AuthService().configure(letters(129)),
      throwsA(
        isA<AppException>().having(
          (e) => e.message,
          'message',
          'La contraseña no puede superar 128 caracteres.',
        ),
      ),
    );
  });
  test(
    'CN-30: 501 caracteres en motivo muestra el mensaje del servicio',
    () async {
      await expectLater(
        consult(r: letters(501)),
        throwsA(
          isA<AppException>().having(
            (e) => e.message,
            'message',
            'Uno de los textos supera la longitud permitida.',
          ),
        ),
      );
    },
  );
}

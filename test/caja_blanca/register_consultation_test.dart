// Caja blanca — Módulo 2: ConsultationService.registerConsultation (V(G) = 11).
// Cada prueba recorre un camino del conjunto base (sección 7.3 del informe).
import 'package:flutter_test/flutter_test.dart';
import 'package:registro_pacientes/services/consultation_service.dart';
import 'package:registro_pacientes/services/validation.dart';

import '../support/fakes.dart';

Matcher appError(String message) =>
    throwsA(isA<AppException>().having((e) => e.message, 'message', message));

void main() {
  late FakePatientRepository patients;
  late FakeConsultationRepository consultations;
  late ConsultationService service;
  final today = DateTime.now();

  setUp(() {
    patients = FakePatientRepository(existingIds: {1});
    consultations = FakeConsultationRepository(nextId: 1);
    service = ConsultationService(consultations, patients);
  });

  Future<int> register({
    int patientId = 1,
    DateTime? date,
    String reason = 'Motivo',
    String diagnosis = 'Diagnóstico',
    String treatment = 'Tratamiento',
  }) => service.registerConsultation(
    patientId: patientId,
    date: date ?? today,
    reason: reason,
    diagnosis: diagnosis,
    treatment: treatment,
  );

  group('registerConsultation — caminos independientes', () {
    test('CB-C01 camino 1-2-3-20: paciente inexistente', () async {
      await expectLater(
        register(patientId: 99),
        appError('El paciente no existe.'),
      );
      expect(consultations.inserted, isEmpty);
    });

    test('CB-C02 camino 1-2-4-5-20: motivo vacío', () async {
      await expectLater(
        register(reason: '   '),
        appError('Ingresa el motivo de consulta.'),
      );
      expect(consultations.inserted, isEmpty);
    });

    test('CB-C03 camino 1-2-4-6-7-20: diagnóstico vacío', () async {
      await expectLater(
        register(diagnosis: ''),
        appError('Ingresa el diagnóstico.'),
      );
      expect(consultations.inserted, isEmpty);
    });

    test('CB-C04 camino 1-2-4-6-8-9-20: tratamiento vacío', () async {
      await expectLater(
        register(treatment: ''),
        appError('Ingresa el tratamiento.'),
      );
      expect(consultations.inserted, isEmpty);
    });

    test(
      'CB-C05 camino 1-2-4-6-8-10-13-20: motivo de 501 caracteres',
      () async {
        await expectLater(
          register(reason: 'M' * 501),
          appError('Uno de los textos supera la longitud permitida.'),
        );
        expect(consultations.inserted, isEmpty);
      },
    );

    test(
      'CB-C06 camino 1-2-4-6-8-10-11-13-20: diagnóstico de 1001 caracteres',
      () async {
        await expectLater(
          register(diagnosis: 'D' * 1001),
          appError('Uno de los textos supera la longitud permitida.'),
        );
        expect(consultations.inserted, isEmpty);
      },
    );

    test(
      'CB-C07 camino 1-2-4-6-8-10-11-12-13-20: tratamiento de 1001 caracteres',
      () async {
        await expectLater(
          register(treatment: 'T' * 1001),
          appError('Uno de los textos supera la longitud permitida.'),
        );
        expect(consultations.inserted, isEmpty);
      },
    );

    test(
      'CB-C08 camino 1-2-4-6-8-10-11-12-14-16-20: fecha futura (mañana)',
      () async {
        await expectLater(
          register(date: today.add(const Duration(days: 1))),
          appError('Fecha de consulta inválida.'),
        );
        expect(consultations.inserted, isEmpty);
      },
    );

    test(
      'CB-C09 camino 1-2-4-6-8-10-11-12-14-15-16-20: año menor a 1900',
      () async {
        await expectLater(
          register(date: DateTime(1899, 12, 31)),
          appError('Fecha de consulta inválida.'),
        );
        expect(consultations.inserted, isEmpty);
      },
    );

    test(
      'CB-C10 camino 1-2-4-6-8-10-11-12-14-15-17-18-20: registro exitoso',
      () async {
        final id = await register(
          reason: '  Control  ',
          diagnosis: ' Evolución favorable ',
          treatment: ' Reposo ',
        );
        expect(id, 1);
        expect(consultations.inserted, hasLength(1));
        final saved = consultations.inserted.single;
        expect(saved.patientId, 1);
        expect(saved.reason, 'Control');
        expect(saved.diagnosis, 'Evolución favorable');
        expect(saved.treatment, 'Reposo');
        expect(saved.date, DateTime(today.year, today.month, today.day));
      },
    );

    test(
      'CB-C11 camino 1-2-4-6-8-10-11-12-14-15-17-19-20: error de persistencia',
      () async {
        service = ConsultationService(
          FakeConsultationRepository(failInsert: true),
          patients,
        );
        await expectLater(
          register(),
          appError('No se pudo guardar la consulta.'),
        );
      },
    );
  });

  group('registerConsultation — valores límite complementarios', () {
    test(
      'motivo de 500 y diagnóstico/tratamiento de 1000 se aceptan',
      () async {
        expect(
          await register(
            reason: 'M' * 500,
            diagnosis: 'D' * 1000,
            treatment: 'T' * 1000,
          ),
          1,
        );
      },
    );

    test('fecha 01/01/1900 se acepta', () async {
      expect(await register(date: DateTime(1900, 1, 1)), 1);
    });
  });
}

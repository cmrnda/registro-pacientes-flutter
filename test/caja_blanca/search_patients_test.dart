// Caja blanca — Módulo 1: PatientService.searchPatients (V(G) = 7).
// Cada prueba recorre un camino del conjunto base (sección 7.2 del informe).
import 'package:flutter_test/flutter_test.dart';
import 'package:registro_pacientes/services/patient_service.dart';
import 'package:registro_pacientes/services/validation.dart';

import '../support/fakes.dart';

Matcher appError(String message) =>
    throwsA(isA<AppException>().having((e) => e.message, 'message', message));

void main() {
  group('searchPatients — caminos independientes', () {
    test('CB-B01 camino 1-2-3-16: criterio vacío', () async {
      final repo = FakePatientRepository();
      final service = PatientService(repo);
      await expectLater(
        service.searchPatients('   '),
        appError('Ingresa una cédula, nombre o apellido.'),
      );
      expect(repo.repositoryCalls, 0);
    });

    test('CB-B02 camino 1-2-4-5-6-7-16: CI con formato inválido', () async {
      final repo = FakePatientRepository();
      final service = PatientService(repo);
      await expectLater(
        service.searchPatients('12'),
        appError('Cédula de búsqueda inválida.'),
      );
      expect(repo.repositoryCalls, 0);
    });

    test(
      'CB-B03 camino 1-2-4-5-6-8-13-15-16: CI válida con coincidencia',
      () async {
        final repo = FakePatientRepository(ciResults: [patientA]);
        final service = PatientService(repo);
        final result = await service.searchPatients(' 7654321 ');
        expect(result, [patientA]);
        expect(repo.searchByCiCalls, ['7654321']);
        expect(repo.searchByNameCalls, isEmpty);
      },
    );

    test('CB-B04 camino 1-2-4-9-11-16: criterio de 81 caracteres', () async {
      final repo = FakePatientRepository();
      final service = PatientService(repo);
      await expectLater(
        service.searchPatients('A' * 81),
        appError('Criterio de búsqueda inválido.'),
      );
      expect(repo.repositoryCalls, 0);
    });

    test('CB-B05 camino 1-2-4-9-10-11-16: caracteres no admitidos', () async {
      final repo = FakePatientRepository();
      final service = PatientService(repo);
      await expectLater(
        service.searchPatients('Ana@'),
        appError('Criterio de búsqueda inválido.'),
      );
      expect(repo.repositoryCalls, 0);
    });

    test(
      'CB-B06 camino 1-2-4-9-10-12-13-15-16: nombre con coincidencia',
      () async {
        final repo = FakePatientRepository(nameResults: [patientA]);
        final service = PatientService(repo);
        final result = await service.searchPatients('Quispe');
        expect(result, [patientA]);
        expect(repo.searchByNameCalls, ['Quispe']);
        expect(repo.searchByCiCalls, isEmpty);
      },
    );

    test(
      'CB-B07 camino 1-2-4-9-10-12-13-14-16: nombre sin coincidencias',
      () async {
        final repo = FakePatientRepository(nameResults: const []);
        final service = PatientService(repo);
        final result = await service.searchPatients('SinCoincidenciaXYZ');
        expect(result, isEmpty);
        expect(repo.searchByNameCalls, ['SinCoincidenciaXYZ']);
      },
    );
  });

  group('searchPatients — valores límite complementarios', () {
    test('80 caracteres alfabéticos es un criterio aceptado', () async {
      final repo = FakePatientRepository();
      final service = PatientService(repo);
      expect(await service.searchPatients('A' * 80), isEmpty);
      expect(repo.searchByNameCalls.length, 1);
    });

    test('CI de 5 dígitos (límite inferior) se busca por cédula', () async {
      final repo = FakePatientRepository();
      final service = PatientService(repo);
      await service.searchPatients('12345');
      expect(repo.searchByCiCalls, ['12345']);
    });

    test('CI de 4 dígitos (bajo el límite) se rechaza', () async {
      final service = PatientService(FakePatientRepository());
      await expectLater(
        service.searchPatients('1234'),
        appError('Cédula de búsqueda inválida.'),
      );
    });
  });
}

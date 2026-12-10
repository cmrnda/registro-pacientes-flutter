// Dobles de prueba para las pruebas de caja blanca.
// Sustituyen a los repositorios reales (que requieren SQLCipher en Android)
// sin modificar el código de producción.
import 'package:registro_pacientes/data/consultation_repository.dart';
import 'package:registro_pacientes/data/patient_repository.dart';
import 'package:registro_pacientes/models/medical_consultation.dart';
import 'package:registro_pacientes/models/patient.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

/// Excepción de persistencia simulada (equivale a un fallo de SQLite).
class FakeDatabaseException implements DatabaseException {
  @override
  bool isUniqueConstraintError([String? field]) => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  String toString() => 'FakeDatabaseException';
}

class FakePatientRepository implements PatientRepository {
  FakePatientRepository({
    this.ciResults = const [],
    this.nameResults = const [],
    this.existingIds = const {1},
  });

  final List<Patient> ciResults;
  final List<Patient> nameResults;
  final Set<int> existingIds;

  final List<String> searchByCiCalls = [];
  final List<String> searchByNameCalls = [];

  int get repositoryCalls => searchByCiCalls.length + searchByNameCalls.length;

  @override
  Future<List<Patient>> searchByCi(String ci) async {
    searchByCiCalls.add(ci);
    return ciResults;
  }

  @override
  Future<List<Patient>> searchByName(String name) async {
    searchByNameCalls.add(name);
    return nameResults;
  }

  @override
  Future<bool> existsById(int id) async => existingIds.contains(id);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeConsultationRepository implements ConsultationRepository {
  FakeConsultationRepository({this.failInsert = false, this.nextId = 1});

  final bool failInsert;
  final int nextId;
  final List<MedicalConsultation> inserted = [];

  @override
  Future<int> insert(MedicalConsultation consultation) async {
    if (failInsert) throw FakeDatabaseException();
    inserted.add(consultation);
    return nextId;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final patientA = Patient(
  id: 1,
  ci: '7654321',
  firstName: 'María Fernanda',
  lastName: 'Quispe Mamani',
  birthDate: DateTime(1990, 3, 15),
  phone: '71234567',
);

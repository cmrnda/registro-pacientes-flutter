import 'package:sqflite_sqlcipher/sqflite.dart';
import '../data/patient_repository.dart';
import '../models/patient.dart';
import 'validation.dart';

class PatientService {
  PatientService(this._repository);
  final PatientRepository _repository;
  static final ciPattern = RegExp(r'^\d{5,10}(-[A-Za-z0-9]{1,4})?$');

  Future<int> registerPatient(Patient patient) async {
    final ci = patient.ci.trim().toUpperCase();
    final first = patient.firstName.trim();
    final last = patient.lastName.trim();
    final phone = patient.phone.trim();
    if (!ciPattern.hasMatch(ci))
      throw const AppException('Cédula de identidad inválida.');
    if (first.isEmpty || last.isEmpty)
      throw const AppException('Completa nombres y apellidos.');
    if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(phone))
      throw const AppException('Teléfono inválido.');
    final birth = dateOnly(patient.birthDate);
    if (birth.isAfter(dateOnly(DateTime.now())) || birth.year < 1900) {
      throw const AppException('Fecha de nacimiento inválida.');
    }
    if (await _repository.existsByCi(ci))
      throw const AppException('Ya existe un paciente con esa cédula.');
    try {
      return await _repository.insert(
        Patient(
          ci: ci,
          firstName: first,
          lastName: last,
          birthDate: birth,
          phone: phone,
        ),
      );
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError())
        throw const AppException('Ya existe un paciente con esa cédula.');
      throw const AppException('No se pudo registrar el paciente.');
    }
  }

  Future<List<Patient>> searchPatients(String input) async {
    final query = input.trim();
    if (query.isEmpty)
      throw const AppException('Ingresa una cédula, nombre o apellido.');
    final List<Patient> results;
    if (RegExp(r'^\d').hasMatch(query)) {
      if (!ciPattern.hasMatch(query))
        throw const AppException('Cédula de búsqueda inválida.');
      results = await _repository.searchByCi(query.toUpperCase());
    } else {
      results = await _repository.searchByName(query);
    }
    if (results.isEmpty) return const <Patient>[];
    return results;
  }
}

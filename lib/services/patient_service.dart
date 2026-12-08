import 'package:sqflite_sqlcipher/sqflite.dart';
import '../data/patient_repository.dart';
import '../models/patient.dart';
import 'validation.dart';

class PatientService {
  PatientService(this._repository);
  final PatientRepository _repository;
  static final ciPattern = RegExp(r'^\d{5,10}(-[A-Za-z0-9]{1,4})?$');
  static final _namePattern = RegExp(r"^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ' -]+$");

  static String _normalizeCi(String value) => value
      .trim()
      .toUpperCase()
      .replaceAll(RegExp(r'\s*-\s*'), '-')
      .replaceAll(RegExp(r'\s+'), '-');

  static String _normalizeName(String value) =>
      value.trim().replaceAll(RegExp(r'\s+'), ' ');

  Future<int> registerPatient(Patient patient) async {
    final ci = _normalizeCi(patient.ci);
    final first = _normalizeName(patient.firstName);
    final last = _normalizeName(patient.lastName);
    final phone = patient.phone.replaceAll(RegExp(r'[\s()\-]'), '');
    if (!ciPattern.hasMatch(ci))
      throw const AppException('Cédula de identidad inválida.');
    if (first.isEmpty || last.isEmpty)
      throw const AppException('Completa nombres y apellidos.');
    if (first.length > 80 || last.length > 80)
      throw const AppException(
        'Nombres y apellidos admiten hasta 80 caracteres.',
      );
    if (!_namePattern.hasMatch(first) || !_namePattern.hasMatch(last))
      throw const AppException(
        'Nombres y apellidos solo admiten letras, espacios, guiones y apóstrofes.',
      );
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
      final ci = _normalizeCi(query);
      if (!ciPattern.hasMatch(ci))
        throw const AppException('Cédula de búsqueda inválida.');
      results = await _repository.searchByCi(ci);
    } else {
      if (query.length > 80 || !_namePattern.hasMatch(query)) {
        throw const AppException('Criterio de búsqueda inválido.');
      }
      results = await _repository.searchByName(query);
    }
    if (results.isEmpty) return const <Patient>[];
    return results;
  }
}

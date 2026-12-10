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

  Future<List<Patient>> searchPatients(String input) async {  // McCabe V(G)=7 (ver explicación al final del archivo)
    final query = input.trim();  // Nodo 1: limpia espacios
    if (query.isEmpty)  // Nodo 2: decisión ¿vacío? V→3 / F→4
      throw const AppException('Ingresa una cédula, nombre o apellido.');  // Nodo 3: error criterio vacío → fin (16)
    final List<Patient> results;
    if (RegExp(r'^\d').hasMatch(query)) {  // Nodo 4: decisión ¿empieza con dígito? V→5 (CI) / F→9 (nombre)
      final ci = _normalizeCi(query);  // Nodo 5: normaliza la CI
      if (!ciPattern.hasMatch(ci))  // Nodo 6: decisión ¿CI con formato inválido? V→7 / F→8
        throw const AppException('Cédula de búsqueda inválida.');  // Nodo 7: error CI inválida → fin (16)
      results = await _repository.searchByCi(ci);  // Nodo 8: busca por CI exacta → 13
    } else {
      if (query.length > 80 || !_namePattern.hasMatch(query)) {  // Nodos 9 y 10: el || son DOS decisiones (longitud > 80, patrón)
        throw const AppException('Criterio de búsqueda inválido.');  // Nodo 11: error criterio inválido → fin (16)
      }
      results = await _repository.searchByName(query);  // Nodo 12: busca por nombre/apellido parcial → 13
    }
    if (results.isEmpty) return const <Patient>[];  // Nodo 13: decisión ¿sin resultados? V→14 lista vacía / F→15
    return results;  // Nodo 15: devuelve resultados → fin (16)
  }
}

// ---------------------------------------------------------------------------
// COMPLEJIDAD CICLOMÁTICA DE McCABE — searchPatients (líneas 63–81)
// ---------------------------------------------------------------------------
// Qué hace el algoritmo:
//   1. Limpia el texto. Si queda vacío, lanza error.
//   2. Si empieza con un dígito, se trata como cédula: se normaliza, se valida
//      con ciPattern (5–10 dígitos y complemento opcional) y se busca la CI
//      exacta en el repositorio.
//   3. Si no, se trata como nombre: debe tener como máximo 80 caracteres y solo
//      letras, espacios, guiones o apóstrofes; se busca por coincidencia parcial.
//   4. Devuelve la lista (vacía si no hubo coincidencias).
//
// Grafo de flujo (los números de nodo están comentados en cada línea):
//   N = 16 nodos, E = 21 aristas, P = 6 nodos de decisión
//   (líneas 65, 68, 70, 74a, 74b, 79; el || de la línea 74 cuenta como dos).
//
// Cálculo por los tres métodos:
//   V(G) = R          = 7 regiones (6 internas + la exterior)
//   V(G) = E - N + 2  = 21 - 16 + 2 = 7
//   V(G) = P + 1      = 6 + 1       = 7
//
// Por eso hacen falta 7 caminos independientes, probados en
// test/caja_blanca/search_patients_test.dart:
//   CB-B01 1-2-3-16                criterio vacío
//   CB-B02 1-2-4-5-6-7-16          CI inválida ("12")
//   CB-B03 1-2-4-5-6-8-13-15-16    CI válida con resultado
//   CB-B04 1-2-4-9-11-16           nombre de 81 caracteres
//   CB-B05 1-2-4-9-10-11-16        nombre con caracteres no admitidos ("Ana@")
//   CB-B06 1-2-4-9-10-12-13-15-16  nombre válido con resultado
//   CB-B07 1-2-4-9-10-12-13-14-16  nombre válido sin resultados
// Grafo: docs/diagramas/drawio/08_mccabe_busqueda.drawio

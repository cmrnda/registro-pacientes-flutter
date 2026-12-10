import 'package:sqflite_sqlcipher/sqflite.dart';
import '../data/consultation_repository.dart';
import '../data/patient_repository.dart';
import '../models/medical_consultation.dart';
import 'validation.dart';

class ConsultationService {
  ConsultationService(this._repository, this._patients);
  final ConsultationRepository _repository;
  final PatientRepository _patients;

  Future<int> registerConsultation({  // McCabe V(G)=11 (ver explicación al final del archivo) · Nodo 1: inicio
    required int patientId,
    required DateTime date,
    required String reason,
    required String diagnosis,
    required String treatment,
  }) async {
    if (!await _patients.existsById(patientId)) {  // Nodo 2: decisión ¿paciente no existe? V→3 / F→4
      throw const AppException('El paciente no existe.');  // Nodo 3: error paciente inexistente → fin (20)
    }
    if (reason.trim().isEmpty)  // Nodo 4: decisión ¿motivo vacío? V→5 / F→6
      throw const AppException('Ingresa el motivo de consulta.');  // Nodo 5: error motivo → fin (20)
    if (diagnosis.trim().isEmpty)  // Nodo 6: decisión ¿diagnóstico vacío? V→7 / F→8
      throw const AppException('Ingresa el diagnóstico.');  // Nodo 7: error diagnóstico → fin (20)
    if (treatment.trim().isEmpty)  // Nodo 8: decisión ¿tratamiento vacío? V→9 / F→10
      throw const AppException('Ingresa el tratamiento.');  // Nodo 9: error tratamiento → fin (20)
    if (reason.trim().length > 500 ||  // Nodo 10: decisión ¿motivo > 500? V→13 / F→11
        diagnosis.trim().length > 1000 ||  // Nodo 11: decisión ¿diagnóstico > 1000? V→13 / F→12
        treatment.trim().length > 1000) {  // Nodo 12: decisión ¿tratamiento > 1000? V→13 / F→14
      throw const AppException(  // Nodo 13: error de longitud → fin (20)
        'Uno de los textos supera la longitud permitida.',
      );
    }
    final day = dateOnly(date);
    if (day.isAfter(dateOnly(DateTime.now())) || day.year < 1900) {  // Nodos 14 y 15: ¿fecha futura? / ¿año < 1900? V→16
      throw const AppException('Fecha de consulta inválida.');  // Nodo 16: error fecha inválida → fin (20)
    }
    try {  // Nodo 17: decisión try: insert exitoso → 18 / excepción → 19
      return await _repository.insert(  // Nodo 18: devuelve el id → fin (20)
        MedicalConsultation(
          patientId: patientId,
          date: day,
          reason: reason.trim(),
          diagnosis: diagnosis.trim(),
          treatment: treatment.trim(),
        ),
      );
    } on DatabaseException {  // Nodo 19: catch DatabaseException
      throw const AppException('No se pudo guardar la consulta.');  // Nodo 19: error al guardar → fin (20)
    }
  }

  Future<List<MedicalConsultation>> getPatientHistory(int patientId) async {
    if (!await _patients.existsById(patientId))
      throw const AppException('El paciente no existe.');
    return _repository.findByPatient(patientId);
  }
}

// ---------------------------------------------------------------------------
// COMPLEJIDAD CICLOMÁTICA DE McCABE — registerConsultation (líneas 12–52)
// ---------------------------------------------------------------------------
// Qué hace el algoritmo (validación en cascada antes de guardar):
//   1. El paciente debe existir.
//   2. Motivo, diagnóstico y tratamiento no pueden estar vacíos.
//   3. Longitudes máximas: motivo 500, diagnóstico 1000, tratamiento 1000.
//   4. La fecha no puede ser futura ni anterior a 1900.
//   5. Se inserta; si la base falla (DatabaseException) se informa el error.
//   Cada validación que falla lanza AppException y termina el método.
//
// Grafo de flujo (números de nodo comentados en cada línea):
//   N = 20 nodos, E = 29 aristas, P = 10 nodos de decisión:
//   existe(19), motivo(22), diagnóstico(24), tratamiento(26),
//   3 condiciones del || de longitudes (28–30), 2 condiciones del || de
//   fecha (36) y el try/catch (39), que se cuenta como bifurcación.
//
// Cálculo por los tres métodos:
//   V(G) = R          = 11 regiones (10 internas + la exterior)
//   V(G) = E - N + 2  = 29 - 20 + 2 = 11
//   V(G) = P + 1      = 10 + 1      = 11
//   (Si no se descompone el || ni se cuenta el catch, se obtiene 8.)
//
// 11 caminos independientes, probados en
// test/caja_blanca/register_consultation_test.dart:
//   CB-C01 paciente inexistente      CB-C07 tratamiento de 1001
//   CB-C02 motivo vacío              CB-C08 fecha futura
//   CB-C03 diagnóstico vacío         CB-C09 fecha 1899-12-31
//   CB-C04 tratamiento vacío         CB-C10 datos válidos → devuelve id
//   CB-C05 motivo de 501             CB-C11 la base lanza DatabaseException
//   CB-C06 diagnóstico de 1001
// Grafo: docs/diagramas/drawio/09_mccabe_consulta.drawio

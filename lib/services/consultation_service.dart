import 'package:sqflite_sqlcipher/sqflite.dart';
import '../data/consultation_repository.dart';
import '../data/patient_repository.dart';
import '../models/medical_consultation.dart';
import 'validation.dart';

class ConsultationService {
  ConsultationService(this._repository, this._patients);
  final ConsultationRepository _repository;
  final PatientRepository _patients;

  Future<int> registerConsultation({
    required int patientId,
    required DateTime date,
    required String reason,
    required String diagnosis,
    required String treatment,
  }) async {
    if (!await _patients.existsById(patientId)) {
      throw const AppException('El paciente no existe.');
    }
    if (reason.trim().isEmpty)
      throw const AppException('Ingresa el motivo de consulta.');
    if (diagnosis.trim().isEmpty)
      throw const AppException('Ingresa el diagnóstico.');
    if (treatment.trim().isEmpty)
      throw const AppException('Ingresa el tratamiento.');
    if (reason.trim().length > 500 ||
        diagnosis.trim().length > 1000 ||
        treatment.trim().length > 1000) {
      throw const AppException(
        'Uno de los textos supera la longitud permitida.',
      );
    }
    final day = dateOnly(date);
    if (day.isAfter(dateOnly(DateTime.now())) || day.year < 1900) {
      throw const AppException('Fecha de consulta inválida.');
    }
    try {
      return await _repository.insert(
        MedicalConsultation(
          patientId: patientId,
          date: day,
          reason: reason.trim(),
          diagnosis: diagnosis.trim(),
          treatment: treatment.trim(),
        ),
      );
    } on DatabaseException {
      throw const AppException('No se pudo guardar la consulta.');
    }
  }

  Future<List<MedicalConsultation>> getPatientHistory(int patientId) async {
    if (!await _patients.existsById(patientId))
      throw const AppException('El paciente no existe.');
    return _repository.findByPatient(patientId);
  }
}

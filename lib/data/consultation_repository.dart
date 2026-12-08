import '../models/medical_consultation.dart';
import 'database_service.dart';

class ConsultationRepository {
  ConsultationRepository(this._database);
  final DatabaseService _database;

  Future<int> insert(MedicalConsultation consultation) =>
      _database.database.insert('consultations', consultation.toMap());

  Future<List<MedicalConsultation>> findByPatient(int patientId) async {
    final rows = await _database.database.query(
      'consultations',
      where: 'patient_id = ?',
      whereArgs: [patientId],
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(MedicalConsultation.fromMap).toList();
  }
}

import '../models/patient.dart';
import 'database_service.dart';

class PatientRepository {
  PatientRepository(this._database);
  final DatabaseService _database;

  Future<int> insert(Patient patient) =>
      _database.database.insert('patients', patient.toMap());

  Future<bool> existsByCi(String ci) async {
    final rows = await _database.database.query(
      'patients',
      columns: ['id'],
      where: 'ci = ?',
      whereArgs: [ci],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<bool> existsById(int id) async {
    final rows = await _database.database.query(
      'patients',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<List<Patient>> searchByCi(String ci) async {
    final rows = await _database.database.query(
      'patients',
      where: 'ci = ?',
      whereArgs: [ci],
    );
    return rows.map(Patient.fromMap).toList();
  }

  Future<List<Patient>> searchByName(String name) async {
    final escaped = name
        .replaceAll('!', '!!')
        .replaceAll('%', '!%')
        .replaceAll('_', '!_');
    final pattern = '%$escaped%';
    final rows = await _database.database.query(
      'patients',
      where:
          "first_name LIKE ? ESCAPE '!' OR last_name LIKE ? ESCAPE '!' OR (first_name || ' ' || last_name) LIKE ? ESCAPE '!'",
      whereArgs: [pattern, pattern, pattern],
      orderBy: 'last_name, first_name, id',
    );
    return rows.map(Patient.fromMap).toList();
  }
}

import 'package:path/path.dart' as p;
import 'package:sqflite_sqlcipher/sqflite.dart';

class DatabaseService {
  Database? _database;

  Database get database =>
      _database ?? (throw StateError('Base de datos cerrada'));

  Future<void> open(String key) async {
    if (_database != null) return;
    final path = p.join(await getDatabasesPath(), 'patients.db');
    _database = await openDatabase(
      path,
      password: key,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
        await db.rawQuery('PRAGMA secure_delete = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''CREATE TABLE patients (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          ci TEXT NOT NULL UNIQUE COLLATE NOCASE,
          first_name TEXT NOT NULL COLLATE NOCASE,
          last_name TEXT NOT NULL COLLATE NOCASE,
          birth_date TEXT NOT NULL,
          phone TEXT NOT NULL
        )''');
        await db.execute('''CREATE TABLE consultations (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          patient_id INTEGER NOT NULL REFERENCES patients(id),
          date TEXT NOT NULL,
          reason TEXT NOT NULL, diagnosis TEXT NOT NULL, treatment TEXT NOT NULL
        )''');
        await db.execute(
          'CREATE INDEX idx_patient_names ON patients(last_name, first_name)',
        );
        await db.execute(
          'CREATE INDEX idx_consultation_patient_date ON consultations(patient_id, date DESC, id DESC)',
        );
      },
    );
  }

  Future<void> close() async {
    final db = _database;
    _database = null;
    await db?.close();
  }
}

class MedicalConsultation {
  const MedicalConsultation({
    this.id,
    required this.patientId,
    required this.date,
    required this.reason,
    required this.diagnosis,
    required this.treatment,
  });

  final int? id;
  final int patientId;
  final DateTime date;
  final String reason, diagnosis, treatment;

  Map<String, Object?> toMap() => {
    'patient_id': patientId,
    'date': date.toIso8601String(),
    'reason': reason,
    'diagnosis': diagnosis,
    'treatment': treatment,
  };

  factory MedicalConsultation.fromMap(Map<String, Object?> map) =>
      MedicalConsultation(
        id: map['id'] as int,
        patientId: map['patient_id'] as int,
        date: DateTime.parse(map['date'] as String),
        reason: map['reason'] as String,
        diagnosis: map['diagnosis'] as String,
        treatment: map['treatment'] as String,
      );
}

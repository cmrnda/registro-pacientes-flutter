class Patient {
  const Patient({
    this.id,
    required this.ci,
    required this.firstName,
    required this.lastName,
    required this.birthDate,
    required this.phone,
  });

  final int? id;
  final String ci, firstName, lastName, phone;
  final DateTime birthDate;

  String get fullName => '$firstName $lastName';

  Map<String, Object?> toMap() => {
    'ci': ci,
    'first_name': firstName,
    'last_name': lastName,
    'birth_date': birthDate.toIso8601String(),
    'phone': phone,
  };

  factory Patient.fromMap(Map<String, Object?> map) => Patient(
    id: map['id'] as int,
    ci: map['ci'] as String,
    firstName: map['first_name'] as String,
    lastName: map['last_name'] as String,
    birthDate: DateTime.parse(map['birth_date'] as String),
    phone: map['phone'] as String,
  );
}

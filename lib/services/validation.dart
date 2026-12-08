class AppException implements Exception {
  const AppException(this.message);
  final String message;
  @override
  String toString() => message;
}

String dateLabel(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

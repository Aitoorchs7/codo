// Fallos al pedir los festivos; la pantalla decide el texto
enum HolidaysError { notConfigured, timeout, noConnection, server, badData }

class HolidaysFailure implements Exception {
  final HolidaysError error;
  const HolidaysFailure(this.error);

  @override
  String toString() => error.name;
}
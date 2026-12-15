import 'dart:convert';

import 'package:codo/admins/holidays_admin.dart';
import 'package:codo/admins/holidays_failure.dart';
import 'package:codo/models/holiday.dart';

class HolidaysRepository {
  HolidaysRepository({HolidaysAdmin? admin}) : _admin = admin ?? HolidaysAdmin();
  final HolidaysAdmin _admin;

  // Próximos festivos nacionales de este año, del más cercano al más lejano.
  // Solo informa: quien decide si un día cuenta para la racha es el servidor.
  Future<List<Holiday>> upcoming({DateTime? now, int max = 3}) async {
    final today = now ?? DateTime.now();
    final start = DateTime(today.year, today.month, today.day); // sin la hora
    final all = await _withRetry(() => _fetchYear(today.year));
    final next = all
        .where((h) => h.national && !h.date.isBefore(start))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    return next.take(max).toList();
  }

  // Un único reintento si falla la red o el servidor; con datos malos o sin URL, no
  Future<T> _withRetry<T>(Future<T> Function() task) async {
    try {
      return await task();
    } on HolidaysFailure catch (e) {
      if (e.error == HolidaysError.badData ||
          e.error == HolidaysError.notConfigured) {
        rethrow;
      }
      await Future<void>.delayed(const Duration(seconds: 1));
      return task();
    }
  }

  Future<List<Holiday>> _fetchYear(int year) async {
    final body = await _admin.fetchYearBody(year);
    try {
      final json = jsonDecode(body);
      if (json is! List) throw const FormatException('No es una lista');
      return json.whereType<Map<String, dynamic>>().map(Holiday.fromJson).toList();
    } on FormatException {
      throw const HolidaysFailure(HolidaysError.badData);
    }
  }
}
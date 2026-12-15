import 'dart:async';
import 'package:http/http.dart' as http;
import 'holidays_failure.dart';

class HolidaysAdmin {
  // En las pruebas se pasan un cliente falso y una URL; en la app, la de env.json
  HolidaysAdmin({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? _envUrl;
  final http.Client _client;
  final String _baseUrl;

  // Llega con --dart-define-from-file=env.json; no hay ninguna URL en el código
  static const _envUrl = String.fromEnvironment('HOLIDAYS_API_URL');

  // Festivos de un año y un país, como TEXTO JSON
  Future<String> fetchYearBody(int year, {String country = 'ES'}) async {
    if (_baseUrl.isEmpty) throw const HolidaysFailure(HolidaysError.notConfigured);
    final uri = Uri.parse('$_baseUrl/PublicHolidays/$year/$country');
    try {
      final response = await _client.get(uri).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) {
        throw const HolidaysFailure(HolidaysError.server);
      }
      return response.body;
    } on TimeoutException {
      throw const HolidaysFailure(HolidaysError.timeout);
    } on http.ClientException {
      throw const HolidaysFailure(HolidaysError.noConnection);
    }
  }
}
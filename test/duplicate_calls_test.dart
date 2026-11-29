import 'dart:convert';

import 'package:codo/admins/weather_admin.dart';
import 'package:codo/repositories/weather_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// Responde siempre lo mismo y tarda 20 ms, como una red rápida
http.Client fakeServer() => MockClient((request) async {
  await Future<void>.delayed(const Duration(milliseconds: 20));
  return http.Response(
    jsonEncode({'current': {'temperature_2m': 15.0}}),
    200,
  );
});

// 100 vueltas: en cada una, «Hoy» y «Ahora» piden lo mismo A LA VEZ.
// Devuelve cuántas llamadas reales sobraron (bastaba 1 por vuelta).
Future<int> countDuplicates({required bool shareInFlight}) async {
  var duplicates = 0;
  for (var run = 1; run <= 100; run++) {
    // UN solo repositorio, nuevo en cada vuelta (caché vacía), como en la app
    final repo = WeatherRepository(
      admin: WeatherAdmin(client: fakeServer()),
      shareInFlight: shareInFlight,
    );
    await Future.wait([
      repo.currentTemp(40.42, -3.70), // pantalla Hoy
      repo.currentTemp(40.42, -3.70), // pantalla Ahora
    ]);
    duplicates += repo.realCalls - 1;
  }
  return duplicates;
}

void main() {
  test('BEFORE: without protection every run makes a duplicate call', () async {
    final duplicates = await countDuplicates(shareInFlight: false);
    debugPrint('ANTES · llamadas duplicadas en 100 ejecuciones: $duplicates');
    expect(duplicates, 100);
  });

  test('AFTER: two screens asking at once make no duplicate calls (100 runs)', () async {
    final duplicates = await countDuplicates(shareInFlight: true);
    debugPrint('DESPUÉS · llamadas duplicadas en 100 ejecuciones: $duplicates');
    expect(duplicates, 0);
  });
}

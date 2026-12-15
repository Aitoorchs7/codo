import 'package:codo/admins/holidays_admin.dart';
import 'package:codo/admins/holidays_failure.dart';
import 'package:codo/repositories/holidays_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _body = '''[
  {"date":"2026-12-08","localName":"Inmaculada","global":true},
  {"date":"2026-12-25","localName":"Navidad","global":true},
  {"date":"2026-12-26","localName":"San Esteban","global":false}
]''';

HolidaysRepository _repo(MockClient client) => HolidaysRepository(
    admin: HolidaysAdmin(client: client, baseUrl: 'https://test'));

void main() {
  test('solo nacionales y a partir de hoy', () async {
    final repo = _repo(MockClient((_) async => http.Response(_body, 200)));
    final result = await repo.upcoming(now: DateTime(2026, 12, 15));
    expect(result.map((h) => h.name), ['Navidad']);
  });

  test('reintenta una vez si el servidor falla', () async {
    var calls = 0;
    final repo = _repo(MockClient((_) async {
      calls++;
      return calls == 1 ? http.Response('', 500) : http.Response(_body, 200);
    }));
    await repo.upcoming(now: DateTime(2026, 12, 1));
    expect(calls, 2);
  });

  test('con datos rotos no reintenta', () async {
    var calls = 0;
    final repo = _repo(MockClient((_) async {
      calls++;
      return http.Response('{"no":"lista"}', 200);
    }));
    await expectLater(
      repo.upcoming(),
      throwsA(isA<HolidaysFailure>()
          .having((f) => f.error, 'error', HolidaysError.badData)),
    );
    expect(calls, 1);
  });
}
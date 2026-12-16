import 'package:codo/admins/pact_failure.dart';
import 'package:codo/admins/pact_functions_admin.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('mapPactError', () {
    test('maps each server code to its domain error', () {
      expect(mapPactError('already-exists'), PactError.alreadyDone);
      expect(mapPactError('permission-denied'), PactError.notMember);
      expect(mapPactError('failed-precondition'), PactError.notActive);
      expect(mapPactError('not-found'), PactError.notFound);
      expect(mapPactError('unauthenticated'), PactError.signedOut);
      expect(mapPactError('unavailable'), PactError.network);
      expect(mapPactError('deadline-exceeded'), PactError.network);
    });

    test('maps an unexpected code to unknown', () {
      expect(mapPactError('internal'), PactError.unknown);
      expect(mapPactError(''), PactError.unknown);
    });
  });
}

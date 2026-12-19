import 'package:codo/admins/join_failure.dart';
import 'package:codo/admins/session_functions_admin.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('mapJoinError', () {
    test('maps each server code to its domain error', () {
      expect(mapJoinError('resource-exhausted'), JoinError.full);
      expect(mapJoinError('failed-precondition'), JoinError.ended);
      expect(mapJoinError('not-found'), JoinError.notFound);
      expect(mapJoinError('permission-denied'), JoinError.friendsOnly);
      expect(mapJoinError('unauthenticated'), JoinError.signedOut);
      expect(mapJoinError('aborted'), JoinError.tooBusy);
      expect(mapJoinError('unavailable'), JoinError.network);
    });

    test('maps an unexpected code to unknown', () {
      expect(mapJoinError('internal'), JoinError.unknown);
    });
  });
}

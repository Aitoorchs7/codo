import 'package:codo/admins/messaging_admin.dart';
import 'package:codo/models/push_message.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PushMessage.fromData', () {
    test('reads the type and target sent by the server', () {
      final m = PushMessage.fromData({'type': 'pact_check_in', 'targetId': 'p1'});
      expect(m.type, PushType.pactCheckIn);
      expect(m.targetId, 'p1');
      expect(m.canOpen, isTrue);
    });

    test('cannot open an unknown type or a message without target', () {
      expect(PushMessage.fromData({'type': 'promo', 'targetId': 'x'}).canOpen, isFalse);
      expect(PushMessage.fromData({'type': 'session_join'}).canOpen, isFalse);
      expect(PushMessage.fromData({'type': 'session_join', 'targetId': ''}).canOpen, isFalse);
    });
  });

  group('PushMessage.fromLink', () {
    test('reads the target from the web link of the notification', () {
      final m = PushMessage.fromLink(Uri.parse('https://codo.test/?push=session_join&id=s1'));
      expect(m.type, PushType.sessionJoin);
      expect(m.targetId, 's1');
    });

    test('a normal link without push data opens nothing', () {
      expect(PushMessage.fromLink(Uri.parse('https://codo.test/')).canOpen, isFalse);
    });
  });

  group('mapPermission', () {
    test('maps each system status to the app permission', () {
      expect(mapPermission(AuthorizationStatus.authorized), PushPermission.granted);
      expect(mapPermission(AuthorizationStatus.provisional), PushPermission.granted);
      expect(mapPermission(AuthorizationStatus.denied), PushPermission.denied);
      expect(mapPermission(AuthorizationStatus.deniedPermanently), PushPermission.denied);
      expect(mapPermission(AuthorizationStatus.notDetermined), PushPermission.notAsked);
    });
  });
}

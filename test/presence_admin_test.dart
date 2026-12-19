import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:codo/admins/presence_admin.dart';
import 'package:codo/models/presence_member.dart';
import 'package:flutter_test/flutter_test.dart';

// Servidor WebSocket mínimo para la prueba: guarda lo que recibe y deja
// cerrar las conexiones como si se cayera la red
class FakeServer {
  late HttpServer _http;
  final sockets = <WebSocket>[];
  final received = <Map<String, dynamic>>[];
  final _onJoin = StreamController<void>.broadcast();

  String get url => 'ws://localhost:${_http.port}/ws';
  Future<void> get nextJoin => _onJoin.stream.first.timeout(const Duration(seconds: 5));

  Future<void> start() async {
    _http = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _http.listen((request) async {
      final socket = await WebSocketTransformer.upgrade(request);
      sockets.add(socket);
      socket.listen((m) {
        final data = jsonDecode(m as String) as Map<String, dynamic>;
        received.add(data);
        if (data['type'] == 'join') {
          socket.add(jsonEncode({
            'type': 'presence',
            'members': [
              {'uid': data['uid'], 'name': data['name'], 'state': 'focus'},
            ],
          }));
          _onJoin.add(null);
        }
      });
    });
  }

  Future<void> dropAll() async {
    for (final s in sockets) {
      await s.close();
    }
    sockets.clear();
  }

  Future<void> stop() => _http.close(force: true);
}

Future<LinkStatus> waitFor(PresenceAdmin admin, LinkStatus wanted) async {
  if (admin.currentStatus == wanted) return wanted;
  return admin.status.firstWhere((s) => s == wanted).timeout(const Duration(seconds: 5));
}

void main() {
  late FakeServer server;

  setUp(() async {
    server = FakeServer();
    await server.start();
  });
  tearDown(() => server.stop());

  test('without a configured url it says so and never connects', () async {
    final admin = PresenceAdmin(url: '');
    admin.open(sessionId: 's1', uid: 'ana', name: 'Ana');
    expect(admin.currentStatus, LinkStatus.notConfigured);
    await admin.close();
  });

  test('connects, sends join and publishes the members it receives', () async {
    final admin = PresenceAdmin(url: server.url);
    final members = admin.members.first.timeout(const Duration(seconds: 5));
    admin.open(sessionId: 's1', uid: 'ana', name: 'Ana');

    final list = await members;
    expect(list.single.name, 'Ana');
    expect(list.single.state, PresenceState.focus);
    expect(server.received.first, {'type': 'join', 'sessionId': 's1', 'uid': 'ana', 'name': 'Ana'});
    await admin.close();
  });

  test('reconnects by itself after the server drops it and joins again with its state', () async {
    final admin = PresenceAdmin(url: server.url, retryUnit: const Duration(milliseconds: 50));
    admin.open(sessionId: 's1', uid: 'ana', name: 'Ana');
    await server.nextJoin;
    admin.setState(PresenceState.pause);

    final reconnecting = waitFor(admin, LinkStatus.reconnecting);
    final rejoined = server.nextJoin;
    await server.dropAll(); // se cae la conexión
    await reconnecting;
    await rejoined; // vuelve a entrar sin que nadie toque nada
    await waitFor(admin, LinkStatus.connected);

    final joins = server.received.where((m) => m['type'] == 'join');
    expect(joins, hasLength(2));
    // El descanso que tenía antes de caerse se vuelve a mandar
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(server.received.last, {'type': 'state', 'state': 'pause'});
    await admin.close();
  });

  test('a server that is down leaves it reconnecting, not stuck connecting', () async {
    final url = server.url; // el puerto se lee antes de apagarlo
    await server.stop();
    final admin = PresenceAdmin(url: url, retryUnit: const Duration(milliseconds: 50));
    admin.open(sessionId: 's1', uid: 'ana', name: 'Ana');
    expect(await waitFor(admin, LinkStatus.reconnecting), LinkStatus.reconnecting);
    await admin.close();
  });

  test('a corrupt member falls back to safe defaults', () {
    final m = PresenceMember.fromJson({'uid': 42, 'state': 'hacking'});
    expect(m.uid, '');
    expect(m.name, '');
    expect(m.state, PresenceState.focus);
  });
}

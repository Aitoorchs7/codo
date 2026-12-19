import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:codo_server/codo_server.dart';
import 'package:codo_server/rooms.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:test/test.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

// Un cliente de prueba: guarda lo que recibe y deja esperar al siguiente mensaje
class TestClient {
  TestClient(this.channel) {
    channel.stream.listen((m) => _inbox.add(jsonDecode(m as String) as Map<String, dynamic>));
  }

  final WebSocketChannel channel;
  final _inbox = StreamController<Map<String, dynamic>>.broadcast();

  void send(Map<String, Object?> data) => channel.sink.add(jsonEncode(data));

  Future<Map<String, dynamic>> next() => _inbox.stream.first.timeout(const Duration(seconds: 3));

  // Espera a la lista de presencia que cumpla la condición
  Future<List<dynamic>> membersWhere(bool Function(List<dynamic>) test) async {
    final msg = await _inbox.stream
        .where((m) => m['type'] == 'presence' && test(m['members'] as List))
        .first
        .timeout(const Duration(seconds: 3));
    return msg['members'] as List;
  }
}

void main() {
  late HttpServer server;
  late Rooms rooms;

  setUp(() async {
    rooms = Rooms();
    server = await io.serve(buildHandler(rooms), InternetAddress.loopbackIPv4, 0);
  });
  tearDown(() => server.close(force: true));

  Future<TestClient> connect() async {
    final channel = WebSocketChannel.connect(Uri.parse('ws://localhost:${server.port}/ws'));
    await channel.ready;
    return TestClient(channel);
  }

  test('health route answers ok with the number of clients', () async {
    final client = HttpClient();
    final req = await client.get('localhost', server.port, '/health');
    final res = await req.close();
    final body = jsonDecode(await res.transform(utf8.decoder).join());
    client.close();
    expect(res.statusCode, 200);
    expect(body['status'], 'ok');
    expect(body['clients'], 0);
  });

  test('two clients in the same session see each other and each state change', () async {
    final ana = await connect();
    final leo = await connect();
    ana.send({'type': 'join', 'sessionId': 's1', 'uid': 'ana', 'name': 'Ana'});
    await ana.membersWhere((m) => m.length == 1);
    leo.send({'type': 'join', 'sessionId': 's1', 'uid': 'leo', 'name': 'Leo'});

    // Los dos reciben la lista con los dos dentro
    expect(await ana.membersWhere((m) => m.length == 2), hasLength(2));
    await leo.membersWhere((m) => m.length == 2);

    // Leo se toma un descanso y Ana lo ve
    leo.send({'type': 'state', 'state': 'pause'});
    final members = await ana.membersWhere(
      (m) => m.any((x) => x['uid'] == 'leo' && x['state'] == 'pause'),
    );
    expect(members, hasLength(2));
  });

  test('sessions are isolated: a client only hears its own room', () async {
    final ana = await connect();
    final eva = await connect();
    ana.send({'type': 'join', 'sessionId': 's1', 'uid': 'ana', 'name': 'Ana'});
    eva.send({'type': 'join', 'sessionId': 's2', 'uid': 'eva', 'name': 'Eva'});
    final members = await ana.membersWhere((m) => m.isNotEmpty);
    expect(members.map((m) => m['uid']), ['ana']);
  });

  test('when a client drops, the others get the list without it', () async {
    final ana = await connect();
    final leo = await connect();
    ana.send({'type': 'join', 'sessionId': 's1', 'uid': 'ana', 'name': 'Ana'});
    leo.send({'type': 'join', 'sessionId': 's1', 'uid': 'leo', 'name': 'Leo'});
    await ana.membersWhere((m) => m.length == 2);

    await leo.channel.sink.close(); // Leo pierde la conexión
    final members = await ana.membersWhere((m) => m.length == 1);
    expect(members.single['uid'], 'ana');
    expect(rooms.clientCount, 1);
  });

  test('a client that lies gets an error and the server keeps working', () async {
    final bad = await connect();
    bad.channel.sink.add('this is not json');
    expect((await bad.next())['code'], 'bad_json');
    bad.send({'type': 'state', 'state': 'pause'}); // sin haberse unido
    expect((await bad.next())['code'], 'not_joined');
    bad.send({'type': 'join', 'sessionId': 's1', 'uid': 'x' * 500, 'name': 'X'});
    expect((await bad.next())['code'], 'bad_join');
    bad.send({'type': 'join', 'sessionId': 's1', 'uid': 'bad', 'name': 'Bad'});
    await bad.membersWhere((m) => m.length == 1);
    bad.send({'type': 'state', 'state': 'hacking'});
    expect((await bad.next())['code'], 'bad_state');

    // Otro cliente sigue entrando sin problema
    final ana = await connect();
    ana.send({'type': 'join', 'sessionId': 's1', 'uid': 'ana', 'name': 'Ana'});
    expect(await ana.membersWhere((m) => m.length == 2), hasLength(2));
  });
}

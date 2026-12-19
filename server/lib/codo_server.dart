import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf_web_socket/shelf_web_socket.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'rooms.dart';

/// Límites para que un cliente que miente no llene la memoria
const maxIdLength = 128;
const maxNameLength = 64;
const maxRoomSize = 20;

/// Registro con hora: es lo que se ve en la consola (o en Cloud Run)
void log(String message) => stdout.writeln('${DateTime.now().toIso8601String()} $message');

/// Construye todo el servidor: `/health` y `/ws`. Se separa de `main` para
/// arrancarlo en las pruebas en un puerto libre.
Handler buildHandler(Rooms rooms, {DateTime? startedAt}) {
  final started = startedAt ?? DateTime.now();
  final ws = webSocketHandler(
    (WebSocketChannel channel, String? protocol) => _onConnect(channel, rooms),
    // Cada 10 s un ping: si el otro lado no contesta, se cierra y sale de la sala
    pingInterval: const Duration(seconds: 10),
  );
  return (Request request) {
    switch (request.url.path) {
      case 'health':
        // Ruta de salud (B7): responde aunque no haya nadie conectado
        return Response.ok(
          jsonEncode({
            'status': 'ok',
            'rooms': rooms.roomCount,
            'clients': rooms.clientCount,
            'uptimeSeconds': DateTime.now().difference(started).inSeconds,
          }),
          headers: {'content-type': 'application/json'},
        );
      case 'ws':
        return ws(request);
      default:
        return Response.notFound('Not found');
    }
  };
}

void _onConnect(WebSocketChannel channel, Rooms rooms) {
  final client = Client(channel.sink.add);
  log('connect clients=${rooms.clientCount}');
  channel.stream.listen(
    (message) => _onMessage(client, rooms, message),
    // Se cierre bien o mal, el cliente sale de la sala y los demás se enteran
    onDone: () => _disconnect(client, rooms),
    onError: (_) => _disconnect(client, rooms),
    cancelOnError: true,
  );
}

void _onMessage(Client client, Rooms rooms, Object? message) {
  final Map<String, dynamic> data;
  try {
    data = jsonDecode(message as String) as Map<String, dynamic>;
  } catch (_) {
    // JSON roto o binario: se avisa y se sigue, el servidor no se cae
    return _error(client, 'bad_json');
  }
  switch (data['type']) {
    case 'join':
      final room = data['sessionId'];
      final uid = data['uid'];
      final name = data['name'];
      if (!_validText(room, maxIdLength) ||
          !_validText(uid, maxIdLength) ||
          !_validText(name, maxNameLength)) {
        return _error(client, 'bad_join');
      }
      if (rooms.members(room as String).length >= maxRoomSize) {
        return _error(client, 'room_full');
      }
      final previous = client.room;
      rooms.join(client, room, uid as String, name as String);
      log('join room=$room uid=$uid clients=${rooms.clientCount}');
      if (previous != null && previous != room) _broadcast(rooms, previous);
      _broadcast(rooms, room);
    case 'state':
      final state = data['state'];
      if (client.room == null) return _error(client, 'not_joined');
      if (!allowedStates.contains(state)) return _error(client, 'bad_state');
      client.state = state as String;
      log('state room=${client.room} uid=${client.uid} state=$state');
      _broadcast(rooms, client.room!);
    default:
      _error(client, 'unknown_type');
  }
}

void _disconnect(Client client, Rooms rooms) {
  final room = rooms.leave(client);
  log('disconnect room=$room uid=${client.uid} clients=${rooms.clientCount}');
  if (room != null) _broadcast(rooms, room);
}

/// Manda a todos los de la sala la lista completa: así un cliente que se
/// reconecta no necesita saber qué se perdió mientras estaba fuera
void _broadcast(Rooms rooms, String room) {
  final members = rooms.members(room);
  final message = jsonEncode({
    'type': 'presence',
    'sessionId': room,
    'members': [for (final m in members) m.toJson()],
  });
  for (final member in members) {
    member.send(message);
  }
}

void _error(Client client, String code) {
  log('error uid=${client.uid} code=$code');
  client.send(jsonEncode({'type': 'error', 'code': code}));
}

bool _validText(Object? value, int max) =>
    value is String && value.isNotEmpty && value.length <= max;

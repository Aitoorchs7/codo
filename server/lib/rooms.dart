// Salas del canal en directo: una por sesión de «Ahora».
// Solo lógica (sin red), para poder probarla sin abrir sockets.

/// Estados que un participante puede anunciar.
const allowedStates = {'focus', 'pause'};

/// Un cliente conectado. `send` es la forma de escribirle (en el servidor,
/// el sink del WebSocket; en las pruebas, una lista).
class Client {
  Client(this.send);

  final void Function(String message) send;
  String? room;
  String uid = '';
  String name = '';
  String state = 'focus';

  Map<String, String> toJson() => {'uid': uid, 'name': name, 'state': state};
}

class Rooms {
  final _rooms = <String, Set<Client>>{};

  int get roomCount => _rooms.length;
  int get clientCount => _rooms.values.fold(0, (sum, room) => sum + room.length);

  /// Mete al cliente en la sala (si estaba en otra, sale de ella antes).
  void join(Client client, String room, String uid, String name) {
    leave(client);
    client
      ..room = room
      ..uid = uid
      ..name = name;
    _rooms.putIfAbsent(room, () => {}).add(client);
  }

  /// Saca al cliente de su sala; la sala vacía se borra para no acumular memoria.
  /// Devuelve la sala de la que salió, o null si no estaba en ninguna.
  String? leave(Client client) {
    final room = client.room;
    if (room == null) return null;
    final members = _rooms[room];
    members?.remove(client);
    if (members != null && members.isEmpty) _rooms.remove(room);
    client.room = null;
    return room;
  }

  /// Quién hay en la sala ahora mismo.
  List<Client> members(String room) => List.unmodifiable(_rooms[room] ?? const {});
}

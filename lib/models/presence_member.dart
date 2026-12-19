// Quién está ahora mismo en una sesión de «Ahora» y qué está haciendo.
// Llega del servidor WebSocket propio (fase 3 B6), no de Firestore.
enum PresenceState { focus, pause }

class PresenceMember {
  const PresenceMember({required this.uid, required this.name, required this.state});

  final String uid;
  final String name;
  final PresenceState state;

  // Datos corruptos: texto vacío y «concentrado» por defecto, nunca un null suelto
  factory PresenceMember.fromJson(Map<String, dynamic> json) {
    final state = json['state'];
    return PresenceMember(
      uid: json['uid'] is String ? json['uid'] as String : '',
      name: json['name'] is String ? json['name'] as String : '',
      state: state == 'pause' ? PresenceState.pause : PresenceState.focus,
    );
  }
}

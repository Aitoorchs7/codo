// A qué pantalla lleva un aviso al pulsarlo
enum PushType { sessionJoin, pactCheckIn, unknown }

class PushMessage {
  const PushMessage({
    required this.type,
    this.targetId,
    this.title,
    this.body,
  });

  final PushType type;
  final String? targetId; // id de la sesión o del pacto
  final String? title;
  final String? body;

  // Se puede abrir solo si sabemos qué es y a qué documento apunta
  bool get canOpen => type != PushType.unknown && targetId != null;

  // Web: el aviso abre la app con ?push=pact_check_in&id=… (notify.py)
  factory PushMessage.fromLink(Uri link) => PushMessage.fromData({
    'type': link.queryParameters['push'],
    'targetId': link.queryParameters['id'],
  });

  // Los datos los pone el servidor (notify.py); si algo no cuadra, unknown
  factory PushMessage.fromData(
    Map<String, dynamic> data, {
    String? title,
    String? body,
  }) {
    final id = data['targetId'];
    return PushMessage(
      type: switch (data['type']) {
        'session_join' => PushType.sessionJoin,
        'pact_check_in' => PushType.pactCheckIn,
        _ => PushType.unknown,
      },
      targetId: id is String && id.isNotEmpty ? id : null,
      title: title,
      body: body,
    );
  }
}

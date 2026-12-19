import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:codo/models/presence_member.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

// Estado del canal; la pantalla decide el texto
enum LinkStatus { notConfigured, connecting, connected, reconnecting }

// Cómo se abre un canal: en la app, WebSocketChannel.connect; en pruebas, otro
typedef ChannelFactory = WebSocketChannel Function(Uri uri);

// Cliente del servidor WebSocket propio (server/). Si la conexión se cae,
// vuelve a intentarlo solo esperando 1, 2, 4, 8… s (máximo 16 unidades)
class PresenceAdmin {
  PresenceAdmin({String? url, ChannelFactory? connect, this.retryUnit = const Duration(seconds: 1)})
    : _url = url ?? _envUrl,
      _connectChannel = connect ?? WebSocketChannel.connect;

  // Llega con --dart-define-from-file=env.json; no hay ninguna URL en el código
  static const _envUrl = String.fromEnvironment('PRESENCE_WS_URL');

  final String _url;
  final ChannelFactory _connectChannel;
  final Duration retryUnit; // espera base entre reintentos (en las pruebas, ms)

  final _status = StreamController<LinkStatus>.broadcast();
  final _members = StreamController<List<PresenceMember>>.broadcast();
  LinkStatus _current = LinkStatus.connecting;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _retry;
  int _attempt = 0;
  bool _closed = false;
  Map<String, String>? _join; // se vuelve a mandar en cada reconexión
  PresenceState _state = PresenceState.focus;

  Stream<LinkStatus> get status => _status.stream;
  Stream<List<PresenceMember>> get members => _members.stream;
  LinkStatus get currentStatus => _current;
  // La última lista recibida, para quien empieza a escuchar tarde
  List<PresenceMember> get currentMembers => _lastMembers;
  List<PresenceMember> _lastMembers = const [];

  void open({required String sessionId, required String uid, required String name}) {
    if (_url.isEmpty) return _setStatus(LinkStatus.notConfigured);
    _join = {'type': 'join', 'sessionId': sessionId, 'uid': uid, 'name': name};
    _connect();
  }

  // Cambia mi estado; si ahora no hay conexión, se manda al reconectar
  void setState(PresenceState state) {
    _state = state;
    if (_current == LinkStatus.connected) _send({'type': 'state', 'state': state.name});
  }

  // Botón «Reintentar ahora»: no espera a que venza la espera
  void retryNow() {
    if (_closed || _join == null || _current == LinkStatus.connected) return;
    _retry?.cancel();
    _attempt = 0;
    _connect();
  }

  Future<void> close() async {
    _closed = true;
    _retry?.cancel();
    await _subscription?.cancel();
    await _channel?.sink.close();
    await _status.close();
    await _members.close();
  }

  Future<void> _connect() async {
    _setStatus(_attempt == 0 ? LinkStatus.connecting : LinkStatus.reconnecting);
    final channel = _connectChannel(Uri.parse(_url));
    _channel = channel;
    try {
      // Servidor apagado o sin red: no se queda colgado, a los 5 s lo reintenta
      await channel.ready.timeout(const Duration(seconds: 5));
    } catch (_) {
      return _scheduleRetry(channel);
    }
    if (_closed) {
      await channel.sink.close();
      return;
    }
    _attempt = 0;
    _subscription = channel.stream.listen(
      _onMessage,
      onDone: () => _scheduleRetry(channel),
      onError: (_) => _scheduleRetry(channel),
      cancelOnError: true,
    );
    _setStatus(LinkStatus.connected);
    _send(_join!);
    if (_state != PresenceState.focus) _send({'type': 'state', 'state': _state.name});
  }

  void _scheduleRetry(WebSocketChannel failed) {
    // Solo reacciona el canal actual, y una vez: evita dos reintentos a la vez
    if (_closed || failed != _channel) return;
    _channel = null;
    _subscription?.cancel();
    _subscription = null;
    _setStatus(LinkStatus.reconnecting);
    final wait = retryUnit * (1 << min(_attempt, 4)); // 1, 2, 4, 8, 16
    _attempt++;
    _retry?.cancel();
    _retry = Timer(wait, _connect);
  }

  void _onMessage(dynamic message) {
    try {
      final data = jsonDecode(message as String) as Map<String, dynamic>;
      if (data['type'] != 'presence') return; // los errores del servidor no rompen nada
      final list = (data['members'] as List).whereType<Map<String, dynamic>>();
      _lastMembers = [for (final m in list) PresenceMember.fromJson(m)];
      if (!_members.isClosed) _members.add(_lastMembers);
    } catch (_) {
      // Mensaje corrupto: se ignora y se espera al siguiente
    }
  }

  void _send(Map<String, String> data) => _channel?.sink.add(jsonEncode(data));

  void _setStatus(LinkStatus status) {
    _current = status;
    if (!_status.isClosed) _status.add(status);
  }
}

import 'package:codo/admins/auth_service.dart';
import 'package:codo/admins/presence_admin.dart';
import 'package:codo/models/presence_member.dart';

// Quién está en directo en una sesión. Une el canal WebSocket con el usuario
// actual, para que la pantalla no sepa de dónde sale cada cosa
class PresenceRepository {
  PresenceRepository({PresenceAdmin? admin, AuthService? auth})
    : _admin = admin ?? PresenceAdmin(),
      _auth = auth ?? AuthService();

  final PresenceAdmin _admin;
  final AuthService _auth;

  Stream<LinkStatus> get status => _admin.status;
  LinkStatus get currentStatus => _admin.currentStatus;
  Stream<List<PresenceMember>> get members => _admin.members;
  List<PresenceMember> get currentMembers => _admin.currentMembers;

  Future<String?> open(String sessionId) async {
    final user = await _auth.currentUser();
    if (user == null) return null;
    final name = user.displayName?.trim() ?? '';
    _admin.open(
      sessionId: sessionId,
      uid: user.uid,
      name: name.isEmpty ? 'Participante' : name,
    );
    return user.uid;
  }

  void setState(PresenceState state) => _admin.setState(state);
  void retryNow() => _admin.retryNow();
  Future<void> close() => _admin.close();
}

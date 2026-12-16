import 'package:codo/admins/auth_service.dart';
import 'package:codo/admins/firestore_admin.dart';
import 'package:codo/admins/pact_functions_admin.dart';
import 'package:codo/models/pact.dart';

class PactRepository {
  PactRepository({
    FirestoreAdmin? admin,
    AuthService? auth,
    PactFunctionsAdmin? functions,
  }) : _admin = admin ?? FirestoreAdmin(),
       _auth = auth ?? AuthService(),
       _functions = functions ?? PactFunctionsAdmin();

  final FirestoreAdmin _admin;
  final AuthService _auth;
  final PactFunctionsAdmin _functions;

  // Solo los pactos en los que estoy; sin sesión, lista vacía
  Stream<List<Pact>> watchPacts() => _auth.authStateChanges.asyncExpand((user) {
    if (user == null) return Stream.value(const <Pact>[]);
    return _admin.pacts
        .where('memberIds', arrayContains: user.uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((doc) => doc.data().forViewer(user.uid)).toList(),
        );
  });

  // Un pacto por id (para abrirlo desde una notificación); null si no existe
  Future<Pact?> getPact(String id) async {
    final uid = (await _auth.currentUser())?.uid;
    final pact = (await _admin.pacts.doc(id).get()).data();
    return uid == null ? pact : pact?.forViewer(uid);
  }

  // El servidor apunta el día; aquí no se manda ninguna fecha
  Future<String> checkIn(String pactId) => _functions.checkIn(pactId);
}

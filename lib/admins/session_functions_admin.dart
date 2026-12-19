import 'package:cloud_functions/cloud_functions.dart';
import 'package:codo/admins/join_failure.dart';

// Sin red la llamada podría esperar 70 s: a los 15 s se da por perdida
// (llega como 'deadline-exceeded' → network)
final _options = HttpsCallableOptions(timeout: const Duration(seconds: 15));

// Envuelve la Cloud Function de sesiones (región europe-west1, como en main.py)
class SessionFunctionsAdmin {
  SessionFunctionsAdmin({FirebaseFunctions? functions})
    : _functions =
          functions ?? FirebaseFunctions.instanceFor(region: 'europe-west1');

  final FirebaseFunctions _functions;

  // Solo manda el id: quién se une lo saca el servidor del token
  Future<void> join(String sessionId) async {
    try {
      await _functions.httpsCallable('join_session', options: _options).call<Object?>({
        'sessionId': sessionId,
      });
    } on FirebaseFunctionsException catch (e) {
      throw JoinFailure(mapJoinError(e.code));
    } on Exception {
      // Cualquier otro fallo del SDK: nunca sale un error crudo hacia la pantalla
      throw const JoinFailure(JoinError.unknown);
    }
  }
}

// Código del servidor → fallo de dominio. Pública para probarla sin Firebase
JoinError mapJoinError(String code) => switch (code) {
  'resource-exhausted' => JoinError.full,
  'failed-precondition' => JoinError.ended,
  'not-found' => JoinError.notFound,
  'permission-denied' => JoinError.friendsOnly,
  'unauthenticated' => JoinError.signedOut,
  'aborted' => JoinError.tooBusy,
  'unavailable' || 'deadline-exceeded' => JoinError.network,
  _ => JoinError.unknown,
};

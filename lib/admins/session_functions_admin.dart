import 'package:cloud_functions/cloud_functions.dart';
import 'package:codo/admins/join_failure.dart';

// Envuelve la Cloud Function de sesiones (región europe-west1, como en main.py)
class SessionFunctionsAdmin {
  SessionFunctionsAdmin({FirebaseFunctions? functions})
    : _functions =
          functions ?? FirebaseFunctions.instanceFor(region: 'europe-west1');

  final FirebaseFunctions _functions;

  // Solo manda el id: quién se une lo saca el servidor del token
  Future<void> join(String sessionId) async {
    try {
      await _functions.httpsCallable('join_session').call<Object?>({
        'sessionId': sessionId,
      });
    } on FirebaseFunctionsException catch (e) {
      throw JoinFailure(mapJoinError(e.code));
    }
  }
}

// Código del servidor → fallo de dominio. Pública para probarla sin Firebase
JoinError mapJoinError(String code) => switch (code) {
  'resource-exhausted' => JoinError.full,
  'failed-precondition' => JoinError.ended,
  'not-found' => JoinError.notFound,
  'unauthenticated' => JoinError.signedOut,
  'aborted' => JoinError.tooBusy,
  'unavailable' || 'deadline-exceeded' => JoinError.network,
  _ => JoinError.unknown,
};

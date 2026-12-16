import 'package:cloud_functions/cloud_functions.dart';
import 'package:codo/admins/pact_failure.dart';

// Sin red la llamada podría esperar 70 s: a los 15 s se da por perdida
// (llega como 'deadline-exceeded' → network)
final _options = HttpsCallableOptions(timeout: const Duration(seconds: 15));

// Envuelve las Cloud Functions de pactos (región europe-west1, como en main.py)
class PactFunctionsAdmin {
  PactFunctionsAdmin({FirebaseFunctions? functions})
    : _functions =
          functions ?? FirebaseFunctions.instanceFor(region: 'europe-west1');

  final FirebaseFunctions _functions;

  // Marca el día de hoy; el día lo decide el servidor y lo devuelve ('AAAA-MM-DD')
  Future<String> checkIn(String pactId) async {
    try {
      final result = await _functions
          .httpsCallable('pact_check_in', options: _options)
          .call<Object?>({'pactId': pactId});
      final data = result.data;
      final day = data is Map ? data['day'] : null;
      if (day is! String) throw const PactFailure(PactError.unknown);
      return day;
    } on FirebaseFunctionsException catch (e) {
      throw PactFailure(mapPactError(e.code));
    } on PactFailure {
      rethrow;
    } on Exception {
      // Cualquier otro fallo del SDK: nunca sale un error crudo hacia la pantalla
      throw const PactFailure(PactError.unknown);
    }
  }
}

// Código del servidor → fallo de dominio. Pública para probarla sin Firebase
PactError mapPactError(String code) => switch (code) {
  'already-exists' => PactError.alreadyDone,
  'permission-denied' => PactError.notMember,
  'failed-precondition' => PactError.notActive,
  'not-found' => PactError.notFound,
  'unauthenticated' => PactError.signedOut,
  'unavailable' || 'deadline-exceeded' => PactError.network,
  _ => PactError.unknown,
};

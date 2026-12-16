import 'package:cloud_functions/cloud_functions.dart';
import 'package:codo/admins/donation_failure.dart';
import 'package:url_launcher/url_launcher.dart';

// Sin red la llamada podría esperar 70 s: a los 15 s se da por perdida
// (llega como 'deadline-exceeded' → network)
final _options = HttpsCallableOptions(timeout: const Duration(seconds: 15));

// Donación de prueba: la función crea el pago en Stripe y el navegador lo abre
class DonationsAdmin {
  DonationsAdmin({FirebaseFunctions? functions})
    : _functions =
          functions ?? FirebaseFunctions.instanceFor(region: 'europe-west1');

  final FirebaseFunctions _functions;

  // Solo manda el importe (de una lista que el servidor vuelve a comprobar).
  // La clave de Stripe nunca está en la app: la usa la función
  Future<({String id, Uri url})> create(int amountCents) async {
    try {
      final result = await _functions
          .httpsCallable('create_donation', options: _options)
          .call<Object?>({'amount': amountCents});
      final data = result.data;
      final id = data is Map ? data['donationId'] : null;
      final url = data is Map ? Uri.tryParse('${data['url']}') : null;
      if (id is! String || url == null || !url.isScheme('https')) {
        throw const DonationFailure(DonationError.unknown);
      }
      return (id: id, url: url);
    } on FirebaseFunctionsException catch (e) {
      throw DonationFailure(mapDonationError(e.code));
    } on DonationFailure {
      rethrow;
    } on Exception {
      throw const DonationFailure(DonationError.unknown);
    }
  }

  // Página de pago de Stripe Checkout: en el móvil, el navegador; en la web, otra pestaña
  Future<void> openCheckout(Uri url) async {
    bool opened;
    try {
      opened = await launchUrl(
        url,
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: '_blank',
      );
    } on Exception {
      opened = false; // sin navegador o el sistema no deja abrirlo
    }
    if (!opened) throw const DonationFailure(DonationError.cannotOpen);
  }
}

// Código del servidor → fallo de dominio. Pública para probarla sin Firebase
DonationError mapDonationError(String code) => switch (code) {
  'invalid-argument' => DonationError.notAllowed,
  'unauthenticated' => DonationError.signedOut,
  'unavailable' => DonationError.unavailable,
  'deadline-exceeded' => DonationError.network,
  _ => DonationError.unknown,
};

// Fallos al iniciar una donación; la pantalla decide el texto
enum DonationError { notAllowed, signedOut, unavailable, cannotOpen, network, unknown }

class DonationFailure implements Exception {
  const DonationFailure(this.error);
  final DonationError error;
}

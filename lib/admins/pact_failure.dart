// Fallos del check-in de un pacto; la pantalla decide el texto
enum PactError {
  alreadyDone,
  notMember,
  notActive,
  notFound,
  signedOut,
  network,
  unknown,
}

class PactFailure implements Exception {
  const PactFailure(this.error);
  final PactError error;
}

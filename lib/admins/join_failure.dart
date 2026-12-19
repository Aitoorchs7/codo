// Fallos al unirse a una sesión; la pantalla decide el texto
enum JoinError { full, ended, notFound, friendsOnly, signedOut, tooBusy, network, unknown }

class JoinFailure implements Exception {
  const JoinFailure(this.error);
  final JoinError error;
}

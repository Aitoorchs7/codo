import 'dart:io';

import 'package:codo_server/codo_server.dart';
import 'package:codo_server/rooms.dart';
import 'package:shelf/shelf_io.dart' as io;

// Arranque: `dart run bin/server.dart`. El puerto llega por la variable PORT
// (la que pone Cloud Run); en local, 8081.
Future<void> main() async {
  final port = int.tryParse(Platform.environment['PORT'] ?? '') ?? 8081;
  // 0.0.0.0: escucha en todas las interfaces, para que entren el emulador
  // de Android (10.0.2.2) y otros equipos de la red, no solo este
  final server = await io.serve(buildHandler(Rooms()), InternetAddress.anyIPv4, port);
  log('listening on ${server.address.host}:${server.port}');
}

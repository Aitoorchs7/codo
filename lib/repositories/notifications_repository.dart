import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:codo/admins/auth_service.dart';
import 'package:codo/admins/firestore_admin.dart';
import 'package:codo/admins/messaging_admin.dart';
import 'package:codo/models/push_message.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class NotificationsRepository {
  NotificationsRepository({
    MessagingAdmin? messaging,
    FirestoreAdmin? admin,
    AuthService? auth,
  }) : _messaging = messaging ?? MessagingAdmin(),
       _admin = admin ?? FirestoreAdmin(),
       _auth = auth ?? AuthService();

  final MessagingAdmin _messaging;
  final FirestoreAdmin _admin;
  final AuthService _auth;
  StreamSubscription<String>? _refreshSub;

  Future<PushPermission> permission() => _messaging.currentPermission();

  // Pide permiso. Solo se llama cuando la pantalla explica para qué sirve
  Future<PushPermission> enable() async {
    final permission = await _messaging.requestPermission();
    if (permission == PushPermission.granted) await sync();
    return permission;
  }

  // Si ya hay permiso, guarda el token y escucha sus cambios. Nunca pregunta
  Future<void> sync() async {
    final uid = (await _auth.currentUser())?.uid;
    if (uid == null) return;
    if (await _messaging.currentPermission() != PushPermission.granted) return;
    final token = await _messaging.getToken();
    if (token != null) await _save(uid, token);
    // FCM cambia el token a veces (reinstalar, borrar datos…): se vuelve a guardar
    _refreshSub ??= _messaging.onTokenRefresh.listen((t) => _save(uid, t));
  }

  // En una lista: un mismo usuario puede tener móvil y navegador.
  // Los tokens caducados los quita el servidor al ver que fallan
  Future<void> _save(String uid, String token) async {
    try {
      await _admin.profiles.doc(uid).update({
        'fcmTokens': FieldValue.arrayUnion([token]),
      });
    } on FirebaseException {
      // Sin perfil o sin red: se reintenta en el próximo arranque
    }
  }

  Stream<PushMessage> get foregroundMessages =>
      _messaging.onForeground.map(_toPush);

  Stream<PushMessage> get openedMessages => _messaging.onOpened.map(_toPush);

  Future<PushMessage?> launchMessage() async {
    final message = await _messaging.initialMessage();
    return message == null ? null : _toPush(message);
  }

  PushMessage _toPush(RemoteMessage m) => PushMessage.fromData(
    m.data,
    title: m.notification?.title,
    body: m.notification?.body,
  );

  void dispose() => _refreshSub?.cancel();
}

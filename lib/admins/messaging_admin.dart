import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

// Permiso de notificaciones en términos de la app
enum PushPermission { granted, denied, notAsked }

// Envuelve Firebase Cloud Messaging (FCM)
class MessagingAdmin {
  MessagingAdmin({FirebaseMessaging? messaging})
    : _messaging = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _messaging;

  // Clave pública de Web Push: solo hace falta en el navegador. Sale de env.json
  static const _vapidKey = String.fromEnvironment('FCM_VAPID_KEY');

  Future<PushPermission> currentPermission() async =>
      mapPermission((await _messaging.getNotificationSettings()).authorizationStatus);

  // Android 13+ y el navegador enseñan su diálogo del sistema
  Future<PushPermission> requestPermission() async =>
      mapPermission((await _messaging.requestPermission()).authorizationStatus);

  // null si no se puede (navegador sin soporte, falta la clave VAPID, sin red)
  Future<String?> getToken() async {
    if (kIsWeb && _vapidKey.isEmpty) return null;
    try {
      return await _messaging.getToken(vapidKey: kIsWeb ? _vapidKey : null);
    } on FirebaseException {
      return null;
    }
  }

  Stream<String> get onTokenRefresh => _messaging.onTokenRefresh;

  // App abierta: el sistema no enseña nada, la app decide
  Stream<RemoteMessage> get onForeground => FirebaseMessaging.onMessage;

  // Se pulsó la notificación con la app en segundo plano
  Stream<RemoteMessage> get onOpened => FirebaseMessaging.onMessageOpenedApp;

  // Se pulsó con la app cerrada: es el mensaje que la abrió
  Future<RemoteMessage?> initialMessage() => _messaging.getInitialMessage();
}

// Pública para probarla sin Firebase
PushPermission mapPermission(AuthorizationStatus status) => switch (status) {
  AuthorizationStatus.authorized ||
  AuthorizationStatus.provisional => PushPermission.granted,
  AuthorizationStatus.denied ||
  AuthorizationStatus.deniedPermanently => PushPermission.denied,
  AuthorizationStatus.notDetermined => PushPermission.notAsked,
};

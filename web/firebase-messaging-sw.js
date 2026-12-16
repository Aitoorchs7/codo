// Service worker de FCM: recibe los avisos con la pestaña cerrada o en segundo plano.
// La configuración del proyecto la sirve Firebase Hosting en /__/firebase/init.js,
// así que aquí no hay ninguna clave. Solo funciona servido por Hosting
// (desplegado o con el emulador de Hosting), no con «flutter run -d chrome».
importScripts('/__/firebase/10.12.2/firebase-app-compat.js');
importScripts('/__/firebase/10.12.2/firebase-messaging-compat.js');
importScripts('/__/firebase/init.js');

firebase.messaging();

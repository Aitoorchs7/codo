import logging

from firebase_admin import exceptions as fa_exceptions
from firebase_admin import firestore, messaging
from firebase_functions.params import StringParam

# Web de la app: al pulsar el aviso en el navegador se abre aquí con el destino
APP_URL = StringParam("APP_URL", default="https://codo-941ac.web.app")

# Errores que significan «este token ya no sirve»: se borra del perfil
_DEAD_TOKEN = (messaging.UnregisteredError, messaging.SenderIdMismatchError,
               fa_exceptions.InvalidArgumentError)


def notify_user(db, uid: str, title: str, body: str, data: dict[str, str]) -> int:
    """Manda un aviso a los dispositivos de UN usuario (nunca a todos).
    Devuelve cuántos lo recibieron. Si falla, lo apunta en el registro y sigue:
    un aviso perdido no debe deshacer el check-in ni la unión a la sesión."""
    try:
        user_ref = db.collection("users").document(uid)
        snap = user_ref.get()
        tokens = (snap.to_dict() or {}).get("fcmTokens") or [] if snap.exists else []
        if not tokens:
            return 0  # no ha dado permiso: no se le molesta
        result = messaging.send_each_for_multicast(messaging.MulticastMessage(
            tokens=tokens,
            notification=messaging.Notification(title=title, body=body),
            data=data,  # type + targetId: la app abre la pantalla con esto
            android=messaging.AndroidConfig(priority="high"),
            # En el navegador no hay onMessageOpenedApp: el enlace lleva el destino
            webpush=messaging.WebpushConfig(fcm_options=messaging.WebpushFCMOptions(
                link=f"{APP_URL.value}/?push={data['type']}&id={data['targetId']}")),
        ))
        dead = [t for t, r in zip(tokens, result.responses)
                if not r.success and isinstance(r.exception, _DEAD_TOKEN)]
        if dead:
            user_ref.update({"fcmTokens": firestore.ArrayRemove(dead)})
        logging.info("Aviso a %s: %d enviados, %d tokens caducados",
                     uid, result.success_count, len(dead))
        return result.success_count
    except Exception:  # noqa: BLE001 — a propósito: el aviso nunca rompe la operación
        logging.exception("No se pudo mandar el aviso a %s", uid)
        return 0


def display_name(db, uid: str) -> str:
    snap = db.collection("users").document(uid).get()
    return (snap.to_dict() or {}).get("displayName") or "Alguien" if snap.exists else "Alguien"

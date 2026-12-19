import os
import random
import time

from firebase_admin import firestore
from firebase_functions import https_fn
from google.api_core import exceptions as gexc

from notify import display_name, notify_user

Code = https_fn.FunctionsErrorCode
DEFAULT_SEATS = 4  # sesiones creadas antes de que existiera maxParticipants
ROUNDS = 10  # intentos antes de rendirse cuando hay mucha gente a la vez


# ── HTTP (on_call): unirse a una sesión de «Ahora» con plazas limitadas ──
@https_fn.on_call()
def join_session(req: https_fn.CallableRequest) -> dict:
    if req.auth is None:
        raise https_fn.HttpsError(Code.UNAUTHENTICATED, "Inicia sesión")
    data = req.data if isinstance(req.data, dict) else {}
    session_id = data.get("sessionId")
    if not isinstance(session_id, str) or not session_id:
        raise https_fn.HttpsError(Code.INVALID_ARGUMENT, "Falta sessionId")

    db = firestore.client()
    ref = db.collection("live_sessions").document(session_id)
    uid = req.auth.uid  # del token, nunca del cuerpo

    # Modo sin transacción: solo existe en el emulador, para que el script
    # de 50 llamadas enseñe qué falla. Desplegado, este if nunca se cumple
    if data.get("unsafe") is True and os.environ.get("FUNCTIONS_EMULATOR") == "true":
        return _join_unsafe(ref, uid)
    added, session = _join_with_retry(db, ref, uid)
    # El aviso va después de la transacción: dentro se mandaría una vez por reintento
    creator = session.get("creatorId")
    if added and creator and creator != uid:
        notify_user(db, creator, "Alguien se ha unido",
                    f"{display_name(db, uid)} se ha unido a «{session.get('description', '')}»",
                    {"type": "session_join", "targetId": session_id})
    return {"joined": True}


def _join_with_retry(db, ref, uid: str) -> tuple[bool, dict]:
    """Devuelve (si se ha añadido ahora, datos de la sesión)."""
    for attempt in range(ROUNDS):
        # Lectura rápida sin transacción: si ya estás dentro o está llena, se
        # responde sin pelear por el documento (la transacción lo vuelve a mirar)
        snap = ref.get()
        if _new_participants(snap, uid) is None:
            return False, snap.to_dict()
        try:
            return _join(db.transaction(max_attempts=1), ref, uid)
        except (ValueError, gexc.Aborted):
            # Otro ha escrito antes: espera al azar, cada vez más (0,1 s, 0,2 s, 0,4 s…)
            # para que los que chocaron no vuelvan a chocar entre ellos
            time.sleep(random.uniform(0, 0.1 * 2 ** attempt))
    raise https_fn.HttpsError(Code.ABORTED, "Mucha gente a la vez, inténtalo de nuevo")


def _new_participants(snap, uid: str) -> list[str] | None:
    """Comprueba la sesión y devuelve la lista con el nuevo participante,
    o None si ya estaba dentro (unirse dos veces no es un error)."""
    if not snap.exists:
        raise https_fn.HttpsError(Code.NOT_FOUND, "La sesión no existe")
    session = snap.to_dict()
    participants = list(session.get("participantIds") or [])
    if uid in participants:
        return None
    # Aún no hay amistades guardadas: las sesiones de «solo amigos» no admiten a
    # nadie más hasta que existan (V-01). Sin campo cuenta como «solo amigos»,
    # igual que en la app (LiveSession.fromFirestore)
    if session.get("visibility") != "public":
        raise https_fn.HttpsError(Code.PERMISSION_DENIED, "Solo para amigos")
    if session.get("status") != "active":
        raise https_fn.HttpsError(Code.FAILED_PRECONDITION, "La sesión ya terminó")
    if len(participants) >= session.get("maxParticipants", DEFAULT_SEATS):
        raise https_fn.HttpsError(Code.RESOURCE_EXHAUSTED, "La sesión está llena")
    return participants + [uid]


@firestore.transactional
def _join(transaction, ref, uid: str) -> tuple[bool, dict]:
    # Si otra llamada cambia la sesión entre la lectura y la escritura,
    # Firestore aborta y repite esta función con los datos nuevos
    snap = ref.get(transaction=transaction)
    new = _new_participants(snap, uid)
    if new is not None:
        transaction.update(ref, {"participantIds": new})
    return new is not None, snap.to_dict()


def _join_unsafe(ref, uid: str) -> dict:
    new = _new_participants(ref.get(), uid)
    time.sleep(0.05)  # hueco entre leer y escribir, como la latencia de red real
    if new is not None:
        ref.update({"participantIds": new})  # pisa lo que otros escribieron mientras
    return {"joined": True}

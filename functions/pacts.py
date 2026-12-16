from datetime import date, datetime, timedelta
from zoneinfo import ZoneInfo

from firebase_admin import firestore
from firebase_functions import https_fn, scheduler_fn
from google.cloud.firestore_v1.base_query import FieldFilter

from holidays import holidays_of
from notify import notify_user

MADRID = ZoneInfo("Europe/Madrid")
Code = https_fn.FunctionsErrorCode


def _today() -> date:
    # El reloj del servidor, nunca la fecha del móvil
    return datetime.now(MADRID).date()


# ── HTTP (on_call): check-in del día ──────────────────────────────
@https_fn.on_call()
def pact_check_in(req: https_fn.CallableRequest) -> dict:
    if req.auth is None:
        raise https_fn.HttpsError(Code.UNAUTHENTICATED, "Inicia sesión")
    pact_id = req.data.get("pactId") if isinstance(req.data, dict) else None
    if not isinstance(pact_id, str) or not pact_id:
        raise https_fn.HttpsError(Code.INVALID_ARGUMENT, "Falta pactId")

    db = firestore.client()
    today = _today().isoformat()
    pact_ref = db.collection("pacts").document(pact_id)
    uid = req.auth.uid  # del token, no del cuerpo
    pact = _check_in(db.transaction(), pact_ref, uid, today)
    # Aviso al compañero, después de la transacción (dentro se repetiría al reintentar)
    names = pact.get("memberNames") or {}
    for member in pact.get("memberIds", []):
        if member != uid:
            notify_user(db, member, "¡Te toca!",
                        f"{names.get(uid, 'Tu compañero')} ya ha hecho su check-in de «{pact.get('title', '')}»",
                        {"type": "pact_check_in", "targetId": pact_id})
    return {"day": today}


@firestore.transactional
def _check_in(transaction, pact_ref, uid: str, today: str) -> dict:
    checkin_ref = pact_ref.collection("checkins").document(f"{uid}_{today}")
    # En una transacción se lee todo antes de escribir
    pact_snap = pact_ref.get(transaction=transaction)
    checkin_snap = checkin_ref.get(transaction=transaction)

    if not pact_snap.exists:
        raise https_fn.HttpsError(Code.NOT_FOUND, "El pacto no existe")
    pact = pact_snap.to_dict()
    if uid not in pact.get("memberIds", []):
        raise https_fn.HttpsError(Code.PERMISSION_DENIED, "No eres miembro de este pacto")
    if pact.get("status") != "active":
        raise https_fn.HttpsError(Code.FAILED_PRECONDITION, "El pacto ya no está activo")
    if checkin_snap.exists:
        raise https_fn.HttpsError(Code.ALREADY_EXISTS, "Ya hiciste el check-in de hoy")

    transaction.set(checkin_ref, {"uid": uid, "day": today,
                                  "createdAt": firestore.SERVER_TIMESTAMP})
    transaction.update(pact_ref, {f"lastCheckIn.{uid}": today})
    return pact


# ── Programada: cada noche cierra el día anterior ────────────────
@scheduler_fn.on_schedule(schedule="5 0 * * *",
                          timezone=scheduler_fn.Timezone("Europe/Madrid"))
def close_pact_days(event: scheduler_fn.ScheduledEvent) -> None:
    close_day(firestore.client(), _today() - timedelta(days=1))


def close_day(db, day: date) -> None:
    """Separada del disparador para poder lanzarla a mano en el emulador."""
    holiday = day.isoformat() in holidays_of(db, day.year)
    active = db.collection("pacts").where(filter=FieldFilter("status", "==", "active"))
    for snap in active.stream():
        _close_pact(db.transaction(), snap.reference, day.isoformat(), holiday)


@firestore.transactional
def _close_pact(transaction, pact_ref, day: str, holiday: bool) -> None:
    pact = pact_ref.get(transaction=transaction).to_dict()
    members = pact.get("memberIds") or []
    # Sin miembros, ya cerrado (la programada se repitió) o empezó después: nada
    if not members or pact.get("lastClosedDay", "") >= day or pact.get("startDay", "") > day:
        return

    # Festivo: nadie tiene que hacer check-in y el día cuenta igual
    done = holiday or all(
        pact_ref.collection("checkins").document(f"{uid}_{day}")
        .get(transaction=transaction).exists
        for uid in members
    )
    if not done:  # uno falló: pierden los dos
        transaction.update(pact_ref, {"status": "broken", "lastClosedDay": day})
        return

    days_done = pact.get("daysDone", 0) + 1
    transaction.update(pact_ref, {
        "daysDone": days_done,
        "lastClosedDay": day,
        "status": "completed" if days_done >= pact.get("daysTotal", 0) else "active",
    })
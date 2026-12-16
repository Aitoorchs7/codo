# B4: 50 usuarios intentan unirse A LA VEZ a una sesión de 10 plazas.
# Se lanza dos veces: con transacción y sin ella.
#
# Uso (emuladores encendidos y venv activo):
#   python scripts/join_50.py          50 hilos ejecutan el código de sessions.py
#                                      contra el emulador de Firestore
#   python scripts/join_50.py --http   50 peticiones HTTP a join_session (JOIN_URL)
#
# Por qué el modo directo: el emulador de Functions arranca un proceso de Python
# por petición simultánea y con 50 a la vez se queda colgado. Desplegado no pasa.
import os
import sys
import threading
from collections import Counter
from concurrent.futures import ThreadPoolExecutor

import requests

sys.stdout.reconfigure(encoding="utf-8")  # la consola de Windows no es UTF-8
BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, BASE)
os.environ.setdefault("FIRESTORE_EMULATOR_HOST", "127.0.0.1:8080")

from firebase_functions import https_fn  # noqa: E402
from google.cloud import firestore  # noqa: E402

from sessions import _join_unsafe, _join_with_retry  # noqa: E402

PROJECT = "codo-941ac"
AUTH = "http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts"
JOIN_URL = os.environ.get("JOIN_URL", f"http://127.0.0.1:5001/{PROJECT}/europe-west1/join_session")
USERS, SEATS, SESSION_ID = 50, 10, "load_test"

db = firestore.Client(project=PROJECT)
ref = db.collection("live_sessions").document(SESSION_ID)


def reset_session() -> None:
    # El creador ocupa una plaza: quedan SEATS - 1 libres
    ref.set({
        "creatorId": "creator", "creatorName": "Prueba", "description": "Prueba de carga",
        "category": "study", "visibility": "public", "status": "active",
        "durationMinutes": 30, "startedAt": firestore.SERVER_TIMESTAMP,
        "participantIds": ["creator"], "maxParticipants": SEATS,
    })


def direct_call(uid: str, unsafe: bool) -> str:
    try:
        (_join_unsafe(ref, uid) if unsafe else _join_with_retry(db, ref, uid))
        return "dentro"
    except https_fn.HttpsError as e:
        return e.code.value  # 'resource-exhausted' = llena


def token(i: int) -> str:
    """Crea (o reutiliza) el usuario i en el emulador de Auth y devuelve su token."""
    body = {"email": f"load{i}@codo.test", "password": "codo1234", "returnSecureToken": True}
    res = requests.post(f"{AUTH}:signUp?key=demo", json=body)
    if res.status_code != 200:  # ya existía de otra ejecución
        res = requests.post(f"{AUTH}:signInWithPassword?key=demo", json=body)
    return res.json()["idToken"]


def http_call(tok: str, unsafe: bool) -> str:
    res = requests.post(JOIN_URL, json={"data": {"sessionId": SESSION_ID, "unsafe": unsafe}},
                        headers={"Authorization": f"Bearer {tok}"}, timeout=120)
    return "dentro" if res.status_code == 200 else str(res.status_code)


def run(callers: list, unsafe: bool) -> None:
    reset_session()
    barrier = threading.Barrier(len(callers))  # todos salen a la vez

    def go(call):
        barrier.wait()
        return call(unsafe)

    with ThreadPoolExecutor(max_workers=len(callers)) as pool:
        results = Counter(pool.map(go, callers))

    participants = ref.get().get("participantIds")
    inside, believed = len(participants) - 1, results.get("dentro", 0)
    print(f"\n-- {'SIN' if unsafe else 'CON'} transacción --")
    print(f"Respuestas: {dict(results)}")
    print(f"Creen estar dentro: {believed} | dentro de verdad: {inside} | "
          f"plazas libres: {SEATS - 1} | duplicados: {len(participants) - len(set(participants))}")
    if believed == inside <= SEATS - 1 and len(set(participants)) == len(participants):
        print("OK: ni se pierde ni sobra nadie")
    else:
        print(f"FALLO: {believed - inside} usuarios creen estar dentro y no lo están")


if "--http" in sys.argv:
    tokens = [token(i) for i in range(USERS)]
    callers = [lambda u, t=t: http_call(t, u) for t in tokens]
else:
    callers = [lambda u, i=i: direct_call(f"user{i}", u) for i in range(USERS)]

run(callers, unsafe=False)
run(callers, unsafe=True)

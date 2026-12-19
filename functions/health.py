import json
import time

from firebase_admin import firestore
from firebase_functions import https_fn

# ── HTTP (on_request): ruta de salud (B7) ──────────────────────────
# Sirve para saber, sin la app ni un usuario, si las funciones están vivas y
# llegan a Firestore. No lee ni devuelve datos de nadie.
@https_fn.on_request()
def health(req: https_fn.Request) -> https_fn.Response:
    if req.method != "GET":
        return https_fn.Response("Method not allowed", status=405)
    started = time.perf_counter()
    try:
        # Una lectura de un documento que no tiene por qué existir: prueba la
        # conexión con Firestore sin tocar datos de usuarios
        firestore.client().collection("health").document("ping").get()
        firestore_ok = True
    except Exception as e:  # noqa: BLE001 — cualquier fallo es «no disponible»
        print(f"health: Firestore no responde: {type(e).__name__}")
        firestore_ok = False
    body = {
        "status": "ok" if firestore_ok else "degraded",
        "firestore": firestore_ok,
        "latencyMs": round((time.perf_counter() - started) * 1000),
    }
    print(f"health: {body}")  # queda en los registros de Cloud Logging
    return https_fn.Response(json.dumps(body), status=200 if firestore_ok else 503,
                             content_type="application/json")

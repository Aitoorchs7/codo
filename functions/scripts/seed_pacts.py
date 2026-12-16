# Crea pactos de prueba en el emulador con los usuarios de emulator-data.
# La app ya no puede escribir pactos (reglas), así que el seed va por el servidor.
# Uso (con los emuladores encendidos y el venv activo):
#   python scripts/seed_pacts.py
import json
import os
from datetime import datetime, timedelta
from zoneinfo import ZoneInfo

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
os.environ.setdefault("FIRESTORE_EMULATOR_HOST", "127.0.0.1:8080")

from google.cloud import firestore  # noqa: E402

# uid de cada email, sacado de la exportación del emulador de Auth
with open(os.path.join(ROOT, "emulator-data", "auth_export", "accounts.json"), encoding="utf-8") as f:
    UIDS = {u["email"].split("@")[0]: u["localId"] for u in json.load(f)["users"]}

today = datetime.now(ZoneInfo("Europe/Madrid")).date()


def day(offset: int) -> str:
    return (today + timedelta(days=offset)).isoformat()


# (id, título, miembros, estado, días hechos, días totales, empezó hace N días)
PACTS = [
    ("pact_ana_leo", "Estudiar 1 h al día", ["ana", "leo"], "active", 3, 30, 3),
    ("pact_marta_iker", "Leer 20 páginas cada noche", ["marta", "iker"], "active", 0, 14, 0),
    ("pact_ana_marta", "Correr 5 km, 3 días por semana", ["ana", "marta"], "broken", 4, 21, 6),
    ("pact_leo_iker", "Practicar guitarra 30 min", ["leo", "iker"], "completed", 21, 21, 22),
]

db = firestore.Client(project="codo-941ac")
for pact_id, title, names, status, done, total, ago in PACTS:
    ref = db.collection("pacts").document(pact_id)
    for checkin in ref.collection("checkins").stream():  # se puede repetir el seed
        checkin.reference.delete()
    ref.set({
        "title": title,
        "partnerName": names[1].capitalize(),
        "memberIds": [UIDS[n] for n in names],
        "memberNames": {UIDS[n]: n.capitalize() for n in names},
        "status": status,
        "daysDone": done,
        "daysTotal": total,
        "startDay": day(-ago),
        "lastCheckIn": {},
        "createdAt": datetime.now(ZoneInfo("UTC")) - timedelta(days=ago),
    })
    print(f"{pact_id}: {status}")

# Crea pactos de prueba. La app ya no puede escribir pactos (reglas), así que el
# seed va por el servidor con el Admin SDK.
#
# Emulador (emuladores encendidos, venv activo), con los usuarios de emulator-data:
#   python scripts/seed_pacts.py
# Producción, entre dos cuentas que ya existen (lo ejecuta Aitor, con sus
# credenciales: gcloud auth application-default login):
#   python scripts/seed_pacts.py --prod correo1@x.com correo2@x.com
import json
import os
import sys
from datetime import datetime, timedelta
from zoneinfo import ZoneInfo

PROJECT = "codo-941ac"
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PROD = "--prod" in sys.argv
if not PROD:
    os.environ.setdefault("FIRESTORE_EMULATOR_HOST", "127.0.0.1:8080")

from google.cloud import firestore  # noqa: E402


def emulator_people() -> dict[str, str]:
    """nombre → uid, sacado de la exportación del emulador de Auth."""
    with open(os.path.join(ROOT, "emulator-data", "auth_export", "accounts.json"), encoding="utf-8") as f:
        return {u["email"].split("@")[0]: u["localId"] for u in json.load(f)["users"]}


def prod_people(emails: list[str]) -> dict[str, str]:
    """nombre → uid de cuentas reales, buscadas por correo en Firebase Auth."""
    import firebase_admin
    from firebase_admin import auth
    firebase_admin.initialize_app(options={"projectId": PROJECT})
    people = {}
    for email in emails:
        user = auth.get_user_by_email(email)  # falla si la cuenta no existe
        people[(user.display_name or email.split("@")[0]).split()[0].lower()] = user.uid
    return people


if PROD:
    emails = [a for a in sys.argv[1:] if a != "--prod"]
    if len(emails) != 2:
        sys.exit("Uso: python scripts/seed_pacts.py --prod correo1 correo2")
    PEOPLE = prod_people(emails)
    a, b = list(PEOPLE)
    PAIRS = [[a, b]] * 4  # en producción los 4 pactos son entre esas dos cuentas
    PREFIX = "demo"
else:
    PEOPLE = emulator_people()
    PAIRS = [["ana", "leo"], ["marta", "iker"], ["ana", "marta"], ["leo", "iker"]]
    PREFIX = "pact"

today = datetime.now(ZoneInfo("Europe/Madrid")).date()


def day(offset: int) -> str:
    return (today + timedelta(days=offset)).isoformat()


# (título, estado, días hechos, días totales, empezó hace N días)
PACTS = [
    ("Estudiar 1 h al día", "active", 3, 30, 3),
    ("Leer 20 páginas cada noche", "active", 0, 14, 0),
    ("Correr 5 km, 3 días por semana", "broken", 4, 21, 6),
    ("Practicar guitarra 30 min", "completed", 21, 21, 22),
]

db = firestore.Client(project=PROJECT)
for i, ((title, status, done, total, ago), names) in enumerate(zip(PACTS, PAIRS), start=1):
    ref = db.collection("pacts").document(f"{PREFIX}_{'_'.join(names)}_{i}")
    for checkin in ref.collection("checkins").stream():  # se puede repetir el seed
        checkin.reference.delete()
    ref.set({
        "title": title,
        "partnerName": names[1].capitalize(),
        "memberIds": [PEOPLE[n] for n in names],
        "memberNames": {PEOPLE[n]: n.capitalize() for n in names},
        "status": status,
        "daysDone": done,
        "daysTotal": total,
        "startDay": day(-ago),
        "lastCheckIn": {},
        "createdAt": datetime.now(ZoneInfo("UTC")) - timedelta(days=ago),
    })
    print(f"{ref.id}: {status}")

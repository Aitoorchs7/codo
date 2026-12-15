# Uso (con los emuladores encendidos y el venv activo):
#   python scripts/run_close_day.py 2026-12-25
import os
import sys
from datetime import date

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, BASE)
os.environ.setdefault("FIRESTORE_EMULATOR_HOST", "127.0.0.1:8080")
for line in open(os.path.join(BASE, ".env"), encoding="utf-8"):  # lee functions/.env
    key, _, value = line.strip().partition("=")
    if key and not key.startswith("#"):
        os.environ.setdefault(key, value)

# Cliente de Firestore directo: con FIRESTORE_EMULATOR_HOST va al emulador sin
# credenciales (firebase_admin.firestore.client() las pide aunque sea el emulador)
from google.cloud import firestore  # noqa: E402

from pacts import close_day  # noqa: E402

day = date.fromisoformat(sys.argv[1])
close_day(firestore.Client(project="codo-941ac"), day)
print(f"Día {day} cerrado")
# Festivos nacionales de España. Se piden a Nager.Date una vez al año y se
# guardan en Firestore (holidays/ES_2026): así la API no se llama cada noche.
import time

import requests
from firebase_admin import firestore
from firebase_functions.params import StringParam

HOLIDAYS_API_URL = StringParam("HOLIDAYS_API_URL")  # en functions/.env, fuera del repo
COUNTRY = "ES"


def holidays_of(db, year: int) -> set[str]:
    """Días festivos del año como texto 'AAAA-MM-DD'."""
    ref = db.collection("holidays").document(f"{COUNTRY}_{year}")
    snap = ref.get()
    if snap.exists:
        return set(snap.get("days"))
    days = _fetch(year)
    ref.set({"days": sorted(days), "fetchedAt": firestore.SERVER_TIMESTAMP})
    return days


def _fetch(year: int) -> set[str]:
    url = f"{HOLIDAYS_API_URL.value}/PublicHolidays/{year}/{COUNTRY}"
    for attempt in range(2):  # un reintento si falla la red o el servidor
        try:
            response = requests.get(url, timeout=10)
            response.raise_for_status()
            break
        except requests.RequestException:
            if attempt == 1:
                raise
            time.sleep(1)
    data = response.json()
    if not isinstance(data, list):
        raise ValueError("Nager.Date no devolvió una lista")
    # Solo nacionales: los miembros del pacto pueden vivir en comunidades distintas
    return {h["date"] for h in data if isinstance(h, dict) and h.get("global")}
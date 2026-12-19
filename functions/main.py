# Punto de entrada: Firebase solo mira este fichero.
# Cada módulo define sus funciones; aquí se configuran y se importan.
from firebase_admin import initialize_app
from firebase_functions.options import set_global_options

# Control de gasto: como mucho 3 instancias por función, y en Europa
set_global_options(max_instances=3, region="europe-west1")
initialize_app()

from pacts import pact_check_in, close_pact_days  # noqa: E402,F401
from sessions import join_session  # noqa: E402,F401
from xp import on_proof_created  # noqa: E402,F401
from donations import create_donation, stripe_webhook  # noqa: E402,F401
from health import health  # noqa: E402,F401

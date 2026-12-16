import json
import logging

import stripe
from firebase_admin import firestore
from firebase_functions import https_fn
from firebase_functions.params import SecretParam, StringParam

Code = https_fn.FunctionsErrorCode

# Claves de Stripe como SECRETOS de Functions (Secret Manager), nunca en el código
# ni en .env. En el emulador se leen de functions/.secret.local (fuera de git)
STRIPE_SECRET_KEY = SecretParam("STRIPE_SECRET_KEY")
STRIPE_WEBHOOK_SECRET = SecretParam("STRIPE_WEBHOOK_SECRET")
# A dónde vuelve el navegador al pagar o cancelar. No es secreto: la web pública
# por defecto, y se puede cambiar en functions/.env
RETURN_URL = StringParam("DONATION_RETURN_URL", default="https://codo-941ac.web.app")

# Importes permitidos en céntimos. El precio lo decide el servidor:
# si la app mandara la cantidad libre, podría pedir 0,01 €
AMOUNTS = {100, 300, 500}


# ── HTTP (on_call): crea la donación y la sesión de Stripe Checkout ──
@https_fn.on_call(secrets=[STRIPE_SECRET_KEY])
def create_donation(req: https_fn.CallableRequest) -> dict:
    if req.auth is None:
        raise https_fn.HttpsError(Code.UNAUTHENTICATED, "Inicia sesión")
    amount = req.data.get("amount") if isinstance(req.data, dict) else None
    if amount not in AMOUNTS:
        raise https_fn.HttpsError(Code.INVALID_ARGUMENT, "Importe no permitido")

    db = firestore.client()
    uid = req.auth.uid
    # Primero el pedido en Firestore, en «pendiente»: la app lo escucha
    ref = db.collection("donations").document()
    ref.set({"uid": uid, "amount": amount, "currency": "eur", "status": "pending",
             "createdAt": firestore.SERVER_TIMESTAMP})
    try:
        session = stripe.checkout.Session.create(
            api_key=STRIPE_SECRET_KEY.value,
            mode="payment",
            line_items=[{
                "price_data": {"currency": "eur", "unit_amount": amount,
                               "product_data": {"name": "Donación a Codo (prueba)"}},
                "quantity": 1,
            }],
            client_reference_id=ref.id,
            # El id del pedido viaja con el pago: el webhook lo usa para encontrarlo
            metadata={"donationId": ref.id, "uid": uid},
            payment_intent_data={"metadata": {"donationId": ref.id, "uid": uid}},
            success_url=f"{RETURN_URL.value}?donation={ref.id}",
            cancel_url=f"{RETURN_URL.value}?donation={ref.id}&cancelled=1",
        )
    except stripe.StripeError:
        logging.exception("Stripe no creó la sesión de pago")
        ref.update({"status": "failed", "reason": "checkout_error"})
        raise https_fn.HttpsError(Code.UNAVAILABLE, "No se pudo iniciar el pago")
    ref.update({"stripeSessionId": session.id})
    return {"donationId": ref.id, "url": session.url}


# ── HTTP (on_request): Stripe avisa de lo que ha pasado con el pago ──
@https_fn.on_request(secrets=[STRIPE_WEBHOOK_SECRET])
def stripe_webhook(req: https_fn.Request) -> https_fn.Response:
    payload = req.get_data()
    try:
        # Sin firma válida no se hace NADA: cualquiera puede llamar a esta URL
        stripe.Webhook.construct_event(payload, req.headers.get("Stripe-Signature"),
                                       STRIPE_WEBHOOK_SECRET.value)
    except (ValueError, stripe.SignatureVerificationError):
        logging.warning("Webhook con firma no válida rechazado")
        return https_fn.Response("Firma no válida", status=400)
    event = json.loads(payload)  # ya verificado: se lee como JSON normal
    handle_event(firestore.client(), event)
    return https_fn.Response("ok", status=200)  # 200: Stripe deja de reintentar


# Qué estado deja cada evento de Stripe
_STATUS_BY_EVENT = {
    "checkout.session.completed": "paid",
    "checkout.session.async_payment_succeeded": "paid",
    "checkout.session.async_payment_failed": "failed",
    "checkout.session.expired": "expired",
    "payment_intent.payment_failed": "failed",
}


def handle_event(db, event: dict) -> str | None:
    """Aplica el evento al pedido. Devuelve el estado nuevo o None si no cambia nada."""
    status = _STATUS_BY_EVENT.get(event.get("type"))
    obj = (event.get("data") or {}).get("object") or {}
    donation_id = (obj.get("metadata") or {}).get("donationId")
    if status is None or not donation_id:
        return None  # evento que no nos interesa o pago que no es nuestro
    # «completed» con pago aún no cobrado (transferencia, etc.): se espera al siguiente
    if event["type"] == "checkout.session.completed" and obj.get("payment_status") != "paid":
        return None
    ref = db.collection("donations").document(donation_id)
    return _apply(db.transaction(), ref, status, event)


@firestore.transactional
def _apply(transaction, ref, status: str, event: dict) -> str | None:
    snap = ref.get(transaction=transaction)
    if not snap.exists:
        return None
    current = snap.get("status")
    # Stripe puede mandar el mismo evento varias veces y en cualquier orden:
    # un pedido pagado ya no cambia, y el mismo evento no se aplica dos veces
    if current == "paid" or snap.to_dict().get("lastEventId") == event.get("id"):
        return None
    update = {"status": status, "lastEventId": event.get("id"),
              "updatedAt": firestore.SERVER_TIMESTAMP}
    if status == "paid":
        update["paidAt"] = firestore.SERVER_TIMESTAMP
    if status == "failed":
        error = ((event["data"]["object"].get("last_payment_error")) or {})
        update["reason"] = error.get("decline_code") or error.get("code") or "failed"
    transaction.update(ref, update)
    return status

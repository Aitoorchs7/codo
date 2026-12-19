from firebase_admin import firestore
from firebase_functions import firestore_fn

XP_PER_PROOF = 20  # XP por terminar una sesión con su foto de prueba


# ── Disparador de Firestore: alguien sube la prueba de una sesión ──
@firestore_fn.on_document_created(document="live_sessions/{session_id}/proofs/{uid}")
def on_proof_created(event: firestore_fn.Event[firestore_fn.DocumentSnapshot | None]) -> None:
    # El id de la prueba es el uid de quien la sube (las reglas lo obligan)
    award_proof_xp(firestore.client(), event.params["session_id"], event.params["uid"])


def award_proof_xp(db, session_id: str, uid: str) -> bool:
    """Suma la XP una sola vez por sesión y usuario. Devuelve si la ha dado."""
    award_ref = db.collection("xp_awards").document(f"{session_id}_{uid}")
    user_ref = db.collection("users").document(uid)
    session_ref = db.collection("live_sessions").document(session_id)
    return _award(db.transaction(), award_ref, user_ref, session_ref, session_id, uid)


@firestore.transactional
def _award(transaction, award_ref, user_ref, session_ref, session_id: str, uid: str) -> bool:
    award = award_ref.get(transaction=transaction)
    user = user_ref.get(transaction=transaction)
    session = session_ref.get(transaction=transaction)
    # Ya dada: el disparador puede llegar dos veces, o la prueba se borra y se
    # vuelve a subir. La marca evita sumar XP otra vez
    if award.exists or not user.exists or not session.exists:
        return False
    # Codo es hacer la tarea acompañado: sin al menos otra persona no hay XP.
    # Así no se suma XP creando sesiones propias en bucle (V-03)
    participants = session.to_dict().get("participantIds") or []
    if uid not in participants or len(participants) < 2:
        return False
    transaction.update(user_ref, {"xp": firestore.Increment(XP_PER_PROOF)})
    transaction.set(award_ref, {"uid": uid, "sessionId": session_id, "xp": XP_PER_PROOF,
                                "createdAt": firestore.SERVER_TIMESTAMP})
    return True

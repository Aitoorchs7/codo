"""Colección de peticiones del servidor de Codo (fase 3 · B7).

Lanza una petición a cada función (y al servidor WebSocket) con un caso bueno
y casos malos, y compara el código HTTP con el esperado.

Uso, desde functions/ y con los emuladores encendidos:
    venv\\Scripts\\python scripts\\check_requests.py
Contra la nube:
    venv\\Scripts\\python scripts\\check_requests.py --base https://europe-west1-codo-941ac.cloudfunctions.net --ws http://<servidor>:8081
    (las peticiones con usuario se saltan salvo que pases --token <ID token>)
"""
import argparse
import json
import urllib.error
import urllib.request

EMULATOR_BASE = "http://127.0.0.1:5001/codo-941ac/europe-west1"
AUTH_EMULATOR = "http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=fake"


def request(method: str, url: str, body=None, token: str | None = None, headers=None):
    """Devuelve (código HTTP, cuerpo como texto). Nunca lanza por un 4xx/5xx."""
    data = None if body is None else json.dumps(body).encode()
    h = {"Content-Type": "application/json", **(headers or {})}
    if token:
        h["Authorization"] = f"Bearer {token}"
    req = urllib.request.Request(url, data=data, method=method, headers=h)
    try:
        with urllib.request.urlopen(req, timeout=20) as r:
            return r.status, r.read().decode()
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode()
    except urllib.error.URLError as e:
        return 0, f"sin conexión: {e.reason}"


def emulator_token() -> str | None:
    """Crea un usuario de prueba en el emulador de Auth y devuelve su ID token."""
    status, body = request("POST", AUTH_EMULATOR, {"returnSecureToken": True})
    return json.loads(body)["idToken"] if status == 200 else None


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--base", default=EMULATOR_BASE, help="URL base de las funciones")
    p.add_argument("--ws", default="http://localhost:8081", help="URL del servidor WebSocket")
    p.add_argument("--token", help="ID token de Firebase (contra la nube)")
    args = p.parse_args()

    token = args.token or (emulator_token() if args.base == EMULATOR_BASE else None)
    call = lambda name: f"{args.base}/{name}"  # noqa: E731

    # (nombre, método, url, cuerpo, necesita usuario, cabeceras, código esperado)
    checks = [
        ("health responde", "GET", call("health"), None, False, None, 200),
        ("health solo acepta GET", "POST", call("health"), {}, False, None, 405),
        ("servidor WebSocket: /health", "GET", f"{args.ws}/health", None, False, None, 200),
        ("join_session sin usuario", "POST", call("join_session"),
         {"data": {"sessionId": "x"}}, False, None, 401),
        ("join_session sin sessionId", "POST", call("join_session"),
         {"data": {}}, True, None, 400),
        # El 404 tiene que venir de la función (NOT_FOUND), no de que no exista
        ("join_session a una sesión que no existe", "POST", call("join_session"),
         {"data": {"sessionId": "no-existe"}}, True, None, (404, "NOT_FOUND")),
        ("pact_check_in a un pacto que no existe", "POST", call("pact_check_in"),
         {"data": {"pactId": "no-existe"}}, True, None, (404, "NOT_FOUND")),
        ("create_donation con un importe inventado", "POST", call("create_donation"),
         {"data": {"amount": 7}}, True, None, 400),
        ("stripe_webhook sin firma", "POST", call("stripe_webhook"),
         {"type": "checkout.session.completed"}, False, None, 400),
        ("stripe_webhook con firma falsa", "POST", call("stripe_webhook"),
         {"type": "checkout.session.completed"}, False,
         {"Stripe-Signature": "t=1,v1=falsa"}, 400),
    ]

    fails = 0
    for name, method, url, body, needs_user, headers, want in checks:
        if needs_user and not token:
            print(f"--  {name}: saltada (sin --token)")
            continue
        got, text = request(method, url, body, token if needs_user else None, headers)
        want, must_contain = want if isinstance(want, tuple) else (want, "")
        ok = got == want and must_contain in text
        fails += not ok
        print(f"{'OK ' if ok else 'MAL'} {name}: {got} (esperado {want}) {text[:90]}")
    print("TODO BIEN" if not fails else f"{fails} FALLOS")


if __name__ == "__main__":
    main()

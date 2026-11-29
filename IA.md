# IA.md — Bitácora de uso de IA

Registro de cómo uso asistentes, agentes y skills en Codo. Solo apunto **lo que decidió algo**: una arquitectura, una corrección, una idea aceptada o descartada. Las sesiones parecidas van juntas.

**Herramientas:** Claude (chat del proyecto y Claude Code en el repositorio), con los agentes y skills de `.claude/`.
**Regla personal:** no acepto código que no sepa explicar. Si la IA propone algo, lo entiendo, lo adapto y lo escribo yo.
**Formato:** qué pedí · qué me dio · qué corregí o descarté y por qué · qué aprendí.

---

### 001 · 2026-10-03 · Organizar el proyecto y la parte agéntica
- **Pedí:** estudiar los documentos del proyecto y organizar cómo trabajar con IA (`CLAUDE.md`, `IA.md`, `README.md`, `.claude/`).
- **Me dio:** resúmenes de requisitos por fase, unas instrucciones de trabajo (yo escribo el código; la IA revisa, explica y propone el cambio mínimo) y un borrador de decisiones de producto.
- **Descarté:** un **límite de puntos por día** contra las trampas, porque castiga al que un día se levanta productivo. Me quedé con la verificación social del compañero, la foto en el momento y que **en un pacto pierdan los dos**.

### 002–003 · 2026-10-08/10 · Rutas, «onboarding visto» y diseño en cristal
- **Pedí:** cómo pasar de página y guardar que el onboarding ya se vio; luego replicar el diseño con un cristal «más natural».
- **Me dio:** explicación de `PageController`, `routes` frente a `onGenerateRoute`, `shared_preferences`, `async`/`await`/`mounted` y `Theme`; los widgets `GlassSurface` y `GlassButton`.
- **Corregí:** mi primer `_finish` no guardaba nada; lo pasé a `PreferencesAdmin`. Moví todo a `admins/` (lo pide el profesor) y mantengo `screens/`. Pasé la luz del cristal al borde, elegí yo el fondo azul marino, bajé `google_fonts` a 6.3.3 por un error de tipos y sustituí el `outlinedButtonTheme` de «Saltar» por `GlassButton`.

### 004–005 · 2026-10-12/14 · Perfil, modelos, barra inferior, pactos y medallas
- **Pedí:** guardar el perfil al registrarme, los modelos con sus repositorios, la barra de 5 secciones, la lista de pactos, la cuadrícula de medallas y el detalle con rutas con argumentos. Siempre «paso a paso».
- **Me dio:** `withConverter`, `Future`/`Stream`, `StreamBuilder` con 4 estados, `IndexedStack`, `onGenerateRoute` con una clase de argumentos y revisiones de mi código.
- **Corregí:** mi `saveProfile` no escribía (faltaba `.set`) y usaba otra colección; la barra no compilaba (`setState` en un `StatelessWidget`) y la rehíce con `NavigationBar`; añadí yo `imageUrl` a `Medal`. Descarté `go_router` (dependencia no aprobada) y no amplié la fecha del «modo prueba» de las reglas. Una vez pedí que la IA terminara el final del `build` del Perfil.

### 006–007 · 2026-10-16 · Auditoría de la fase 1 y primer uso de tres agentes
- **Pedí:** un seguimiento de lo hecho para el PDF, y ejecutar `revisor-codo`, `auditor-rubrica` y `tester-codo`.
- **Me dio:** la estructura de carpetas de capturas; y que el registro no es atómico, que usa `currentUser!` y que faltan pruebas de `AuthService`, `Pact.fromFirestore` y `PactsScreen`.
- **Resultado:** capturas en `assets/images/capturas/`, `flutter analyze` limpio y 16 pruebas en verde.

### 008–009 · 2026-10-28 · Fase 1b: merge de la UI y emuladores con `--dart-define`
- **Pedí:** qué faltaba para la 1b, un plan por bloques, si fusionar `feat/ui-fondos`, y conectar los emuladores sin un booleano a mano.
- **Me dio:** un plan en 7 pasos, la recomendación de fusionar ya, `bool.fromEnvironment('USE_EMULATORS')`, `10.0.2.2` en Android y `usesCleartextTraffic` solo en `src/debug`.
- **Corregí:** hice el merge yo y recuperé `ESTADO.md` de master, que había perdido la 1b. El comando de `firebase init` que dio la IA fallaba; borré las 13 skills de terceros que instaló; ella me corrigió a mí al mover la conexión antes de `runApp`.
- **Aprendí:** `--dart-define` fija una constante al compilar y los emuladores se conectan antes del primer uso de Auth o Firestore.

### 010 · 2026-10-29 · Inicio de sesión con Google
- **Pedí / me dio:** Google en web (`signInWithPopup`) y Android (`google_sign_in`), con la cancelación como caso propio y perfil creado o recuperado.
- **Corregí:** en Android faltaba el cliente OAuth en `google-services.json`; lo resolví volviéndolo a descargar y descarté escribir el id en el código.
- **Aprendí:** Google identifica la app Android por su firma (SHA) y la web por su dominio.

### 011–012 · 2026-11-01/04 · Consultas de sesiones, edición y reglas de Firestore
- **Pedí:** mostrar las 4 consultas de `live_sessions`, un historial, y editar y borrar solo mis sesiones, con reglas que lo impidan a otros.
- **Me dio:** reutilizar `LiveSessionRepository`, `HistoryScreen` con «Cargar más», las reglas `update` (solo creador y campos permitidos con `affectedKeys`) y `delete`, `SessionFailure`, y pruebas REST al emulador.
- **Corregí:** quité `provider` (ninguna pantalla lo usaba), arreglé la barra de estado con `SafeArea` en `HomeScreen`, corregí dos fallos míos en los chips y resolví un 500 por un token de PowerShell vacío. Hice B3 antes que el mapa para seguir la rúbrica.
- **Aprendí:** el stream se crea en `initState`, no en `build`; `resource` es lo guardado y `request.resource` cómo quedaría.

### 013–015 · 2026-11-07 · Foto de prueba en isolate, crear sesión y pruebas
- **Pedí:** hacer o elegir una foto, comprimirla sin congelar la app y que solo la vean los participantes; poder probarlo en la nube.
- **Me dio:** `image_picker` + `image`, `PhotoAdmin`, compresión con `Isolate.spawn` (descartó `compute`: no da progreso), subcolección `proofs` con reglas, y un test con ruido puro.
- **Corregí:** la rúbrica pide cámara **y** galería. Hice deshacer las dependencias que la IA añadió por su cuenta y las añadí yo. El test falló a 800 px y se añadieron reintentos a 600 y 400. Descarté los documentos a mano por una pantalla de crear sesión. El fallo del botón atrás lo encontré yo usando la app.
- **Aprendí:** un isolate solo habla por mensajes; sin red, Firestore guarda en local pero el `Future` no termina, por eso va un `.timeout`.

### 016–018 · 2026-11-10/12 · Ubicación, mapa, «Cerca de mí» y Hosting
- **Pedí:** posición con geolocator, mapa con `flutter_map`, lista ordenada en un isolate, borrar el EXIF y preparar Hosting.
- **Me dio:** `LocationAdmin` con un mensaje por error, redondeo a 2 decimales, `NearbySorter` con el patrón de `PhotoCompressor` y la prueba que falla sin el arreglo del EXIF.
- **Corregí:** mis `throw` dentro de un `try` convertían `deniedForever` en `denied`; el esqueleto usaba parámetros anteriores a geolocator 14; con `LocationAccuracy.low` salía California y pasé a `medium`; medí con `elapsedMicroseconds` y lo etiqueté como ms. Descarté Google Maps y el clustering. Elegí `COARSE`.
- **Aprendí:** con 7 sesiones el isolate tarda más (57–73 ms) que sin él (17–22 ms); solo compensa si el cálculo pasa de un fotograma.

### 019–020 · 2026-11-14/16 · Pruebas de la fase 1b y plan de la fase 3
- **Pedí:** ir prueba a prueba en Android y Chrome, y comprobar si da tiempo a la fase 3 y cómo pasar a Blaze.
- **Me dio:** la tabla unificada y el PDF de entrega; la tabla de 8 bloques, el calendario y los pasos de Blaze.
- **Corregí:** B1–B3 nunca se habían anotado y los probé todos. Elegí Blaze con presupuesto de 5 € y dejé el bloqueo de abusos para la fase 4. Cambié `max_instances=10` por 3 y fijé `europe-west1`.
- **Aprendí:** un presupuesto de Google Cloud avisa pero no corta el gasto; lo limita `max_instances`.

### 021 · 2026-11-24/25 · AI2 PSP UT02: laboratorio de red (bloques 1 a 4)
- **Lo hice yo:** [RELLENA: p. ej. las medidas en mi PC, los recuentos del bloque 3 y las predicciones y trazas del bloque 4].
- **Con IA:** [RELLENA: herramienta y parte, p. ej. el andamiaje de `RequestPool` y `PriorityScheduler`].
- **Pedí (literal):** [RELLENA: la instrucción exacta, copiada del historial de la herramienta].
- **Devolvió y cambié:** medir el hueco con `endOfFrame` o `whenComplete` en vez de `then`.

### 022 · 2026-11-29 · AI2 PSP UT02: cierre del bloque 3 e informe
- **Herramienta:** Claude Code (Claude Sonnet 5.5).
- **Pedí (literal):** «estamos realizando la actividad del pdf en una rama del proyecto, vamos por el bloque 3, acabalo y empieza por el 4, lo que tenga que hacer por una persona dejalo para el final pero debemos ir rapido porque se tiene que entregar hoy».
- **Devolvió:** vio los bloques 3 y 4 ya hechos; añadió `shareInFlight` y un test que mide el antes (100 duplicadas) y el después (0); generó el informe y la sección del README. Los 44 tests pasaron a la primera.
- **Cambié:** corregí el informe (nombre de la clase del isolate y número de tests) y los commits los hice yo. [RELLENA si cambias algo más; y «No entendí»: o «nada»].

---

## Agentes y skills propios
| Nombre | Tipo | Creado | Qué tarea repetida resuelve | ¿Usado? | Trabajo ahorrado (medido) |
|---|---|---|---|---|---|
| `revisor-codo` | Agente | 05/10/2026 | Revisar los cambios antes de un commit y ordenar los hallazgos | Sí, 16/10/2026 (~1 min) | Por estimar |
| `auditor-rubrica` | Agente | 05/10/2026 | Comprobar el repositorio contra el checklist y la rúbrica de la fase | Sí, 16/10/2026 (~1 min) | Por estimar |
| `tester-codo` | Agente | 05/10/2026 | Proponer casos de prueba (también los malos) y ejecutar `analyze` y `test` | Sí, 16/10/2026 (~35 s; no pudo ejecutar Flutter) | Por estimar |
| `auditor-ui` | Agente | 05/10/2026 | Revisar pantallas contra la paleta, los 4 estados, claro/oscuro y accesibilidad | No, todavía | — |
| `tribunal-defensa` | Agente | 05/10/2026 | Simular las preguntas del tribunal sobre código real | No, todavía | — |
| `commits` | Skill | 05/10/2026 | Agrupar los cambios en commits pequeños y proponer los mensajes | No, todavía | — |
| `tabla-pruebas` | Skill | 05/10/2026 | Preparar la tabla de pruebas Android/web para el PDF | No, todavía | — |
| `bitacora-ia` | Skill | 05/10/2026 | Redactar las entradas de este fichero | No, todavía | — |
| `/cierre` | Comando | 05/10/2026 | Cerrar la sesión: actualizar `docs/ESTADO.md` y proponer la entrada de `IA.md` | No, todavía | — |

Los tres agentes usados se ejecutaron desde Claude con las instrucciones de `.claude/agents`. Los tiempos son aproximados. «Creado» es la fecha del commit que los añadió.

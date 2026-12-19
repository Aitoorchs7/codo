<p align="center">
  <img src="assets/images/logo.png" alt="Logo de Codo" width="140"/>
</p>

<h1 align="center">Codo</h1>
<p align="center"><b>Cumple tus objetivos acompañado.</b><br/>
Hazlo ahora con quien está haciendo lo mismo, o comprométete con un amigo en un pacto.</p>

<p align="center">
Flutter · Firebase · Drift · Dart shelf · Supabase · Google Play
</p>

---

## 🎯 El problema
Las apps de organización se abandonan: apuntar tareas es fácil, pero cumplirlas solo cuesta. En compañía cuesta menos. Por eso estudiamos en biblioteca y quedamos para ir al gimnasio.

**Codo convierte tus objetivos en algo compartido.**

## ✨ Cómo funciona

### ⏱️ Ahora — haz tareas acompañado en directo
Publicas lo que vas a hacer y tus amigos se unen haciendo lo mismo. Ves en tiempo real quién está y cuánto le queda.

```mermaid
flowchart LR
    A[Publico: Estudiar 1 h] --> B[Mis amigos lo ven en directo]
    B --> C[Se unen y lo hacen también]
    C --> D[Al terminar: foto en el momento]
    D --> E[+XP y, si fue larga, medalla]
```

### 🤝 Pacto — un reto con alguien que no te deja tirar la toalla
Eliges un objetivo y una duración, y lo haces con un amigo o con alguien del tablón de pactos abiertos. Cada día los dos hacéis check-in con una prueba de avance, y el compañero la valida. **Si uno falla, pierden los dos.**

```mermaid
stateDiagram-v2
    [*] --> Propuesto: creo el pacto
    Propuesto --> Activo: el otro acepta
    Activo --> Activo: los dos hacen check-in
    Activo --> Activo: uno usa un comodín
    Activo --> Roto: alguien no hace check-in
    Activo --> Completado: se llega al final
    Completado --> [*]: XP + medalla para los dos
    Roto --> [*]: nadie gana XP
```

### 📱 Secciones
| Hoy | Ahora | Pactos | Amigos | Perfil |
|:---:|:---:|:---:|:---:|:---:|
| Tus objetivos del día, check-ins pendientes y quién está activo | Sesiones en directo de tus amigos | Tus pactos, invitaciones, tablón y plantillas | Ranking entre amigos y solicitudes | Nivel, medallas, ajustes y Codo Plus |
| _captura pendiente_ | _captura pendiente_ | _captura pendiente_ | _captura pendiente_ | _captura pendiente_ |

> **En la fase 1** están hechas **Pactos** (lista y detalle) y **Perfil** (medallas y cerrar sesión). Hoy, Ahora y Amigos ya tienen su sitio en la barra inferior, pero son pantallas vacías hasta las fases siguientes.

### 🏅 Progreso
- **XP → niveles** con nombre propio.
- **Medallas** por objetivos cumplidos: pactos completados, sesiones largas…
- El ranking es **entre amigos** y los puntos **no se compran**. Así hacer trampa no tiene premio.

### 💎 Codo Plus y comodines
| Producto | Tipo | Qué da |
|---|---|---|
| Comodín | Consumible | Saltarte un día de check-in sin romper el pacto |
| Codo Plus | Pago único | Sin anuncios, pactos ilimitados y estadísticas |

---

## 🏗️ Arquitectura

```mermaid
flowchart TB
    UI[Pantallas y widgets] --> R[Repositorios]
    R --> L[(Drift · local, offline)]
    R --> S[Admins]
    S --> FB[Firebase: Auth · Firestore · FCM · Remote Config]
    S --> API[Servicio propio Dart shelf · REST + WebSocket]
    API --> SQL[(Supabase · compras, XP, catálogo)]
    API --> GP[Google Play Developer API]
```

### Estructura de carpetas y por qué está dividida así
```
lib/
├── app/           # MaterialApp, rutas con nombre, tema
├── l10n/          # Textos ES/EN
├── models/        # Clases de dominio y sus conversores
├── admins/        # Hablan con fuentes externas: Firebase, almacenamiento, preferencias del móvil, API, Billing…
├── repositories/  # Única puerta de datos para la UI
├── screens/       # Las pantallas, una carpeta por sección o flujo
├── widgets/       # Piezas reutilizables
└── utils/         # Funciones sueltas sin pantalla (p. ej. a qué ruta ir al arrancar) y datos de ejemplo
```
Cada capa tiene una única responsabilidad. **Las pantallas no saben de dónde vienen los datos**: se los pide al repositorio, que decide si los lee de la base de datos local o de la nube. Así puedo cambiar Firestore por otra fuente, o probar la lógica con una base de datos en memoria, sin tocar la interfaz. Los **modelos** están separados para que la app trabaje con objetos tipados y no con mapas sueltos.

### Navegación y pantallas
- El onboarding solo sale la primera vez: «visto» se guarda con `shared_preferences` (clave `onboarding_seen`) en `PreferencesAdmin`, y el splash lo lee y decide el destino con `startupRoute()`.
- `HomeScreen` es la carcasa de la app: una barra inferior (`CodoNavBar`, el `NavigationBar` de Material 3) y un `IndexedStack` con las 5 secciones, que conserva el estado de cada una al cambiar de pestaña.
- Las rutas con nombre están en un único sitio (`AppRoutes`) y se resuelven con `onGenerateRoute`. Los argumentos viajan en una clase tipada (`PactDetailArgs`); si llegan mal o la ruta no existe, se muestra una pantalla de error en vez de romper.
- Toda pantalla que pide datos pinta cuatro casos: cargando, vacío, error con «Reintentar» y datos (por ejemplo `PactsScreen` y `MedalGrid`). Las listas escuchan un `Stream` del repositorio con `StreamBuilder`, que cancela la suscripción al cerrar la pantalla.

### Datos en Firestore
Un único admin (`FirestoreAdmin`) conoce Firestore y entrega cada colección con su conversor (`withConverter`), de modo que de ahí salen siempre modelos y nunca mapas. Los modelos leen cada campo con funciones seguras (`field_readers.dart`): si un dato falta o tiene otro tipo, usan un valor por defecto en vez de romper la pantalla.

| Colección | Documento | Campos | Modelo |
|---|---|---|---|
| `users` | id = `uid` de la cuenta (se crea al registrarse) | `displayName`, `xp`, `badges`, `createdAt`, `photoUrl?`, `bio?` | `Profile` |
| `pacts` | un pacto | `title`, `partnerName`, `daysDone`, `daysTotal`, `createdAt` | `Pact` |
| `badges` | una medalla del catálogo | `name`, `description`, `xpReward`, `imageUrl` | `Medal` |
| `live_sessions` | una sesión de «Ahora» | `creatorId`, `creatorName`, `category`, `description`, `visibility`, `startedAt`, `durationMinutes`, `status`, `participantIds`, `location?` (`GeoPoint`), `locationAt?`, `endedAt?` | `LiveSession` |
| `live_sessions/{id}/proofs` | id = `uid` del participante (una prueba por persona y sesión) | `image` (JPEG en base64, < 300 KB), `createdAt` | `Proof` |

En el código el concepto se llama **medalla** (`Medal`, `MedalRepository`, `Profile.medals`), pero la colección y la clave del perfil se guardan como `badges`: el conversor del modelo es el único sitio que conoce ese nombre.

**Reglas de Firestore:** están en [`firestore.rules`](firestore.rules), que carga el emulador y se despliega con `firebase deploy --only firestore:rules`. Resumen:

| Ruta | Leer | Crear | Editar | Borrar |
|---|---|---|---|---|
| `users/{uid}` | solo el dueño | solo el dueño | solo el dueño | solo el dueño |
| `pacts`, `badges` | cualquier usuario con sesión (temporal, para el seed) | — | — | — |
| `live_sessions/{id}` | cualquier usuario con sesión | solo a tu nombre (`creatorId`), con campos cerrados, `status` `active`, sin `endedAt` y `startedAt` a ±5 min de la hora del servidor | solo el creador; solo `description` (≤ 140 car.), `durationMinutes` (1–480), `status` (solo de `active` a `finished`) y `endedAt` (hora del servidor) | solo el creador y si nadie más se ha unido |
| `live_sessions/{id}/proofs/{uid}` | solo los participantes de la sesión | solo la tuya, siendo participante; solo `image` (< 300 KB) y `createdAt` (hora del servidor) | igual que crear | solo la tuya |

Las reglas se probaron por REST contra el emulador: Ana edita su sesión (200); Leo intenta editarla, borrarla o cambiarle el `creatorId` y recibe 403.
### Consultas: escuchar o leer una vez
Las sesiones (`live_sessions`) se consultan de cuatro maneras, todas en `LiveSessionRepository`:

| Consulta | Pantalla | Cómo se pide | Modo |
|---|---|---|---|
| `where` con dos condiciones: públicas de una categoría | Ahora (chip de categoría) | `category ==` y `visibility ==`, ordenadas por `startedAt` | `snapshots` |
| `orderBy` + `limit`: las 10 públicas más recientes | Ahora (chip «Recientes») | `visibility ==`, `orderBy startedAt` y `limit(10)` | `snapshots` |
| Rango sobre una fecha: mi historial entre dos días | Perfil → Mi historial (calendario) | `creatorId ==`, `startedAt >=` y `startedAt <` | `get` |
| Paginación: mi historial de 4 en 4 | Perfil → Mi historial («Cargar más») | `startAfterDocument` del último documento leído | `get` |

**Por qué cada una:**
- **Ahora escucha (`snapshots`)**: son sesiones en directo. Mientras miras la lista alguien empieza o termina una tarea, y la lista tiene que cambiar sola sin recargar. El stream se abre al entrar y al cambiar de chip, nunca en cada `build`, para no abrir una consulta nueva en cada repintado.
- **El historial lee una vez (`get`)**: son sesiones terminadas que ya no cambian. Escucharlas gastaría lecturas y batería para nada. Además, la paginación encaja con `get`: cada página se pide solo cuando el usuario pulsa «Cargar más».

**Índices compuestos:** las consultas que combinan un `where` con un `orderBy` sobre otro campo necesitan índice. Los tres están declarados en `firestore.indexes.json` (no creados a mano en la consola) y se despliegan con `firebase deploy --only firestore:indexes`. El emulador no los exige, pero el Firestore real sí.

### Fotos de prueba
Al terminar una sesión se puede añadir una foto como prueba (Perfil → Mi historial → ⋮ → «Añadir prueba»), hecha con la cámara o elegida de la galería.

**Flujo:** `PhotoAdmin` abre la cámara o la galería (`image_picker`) → `PhotoCompressor` la reduce en un isolate mientras la pantalla muestra una barra de progreso → vista previa con el peso antes y después → `LiveSessionRepository.saveProof` la guarda en base64 en `live_sessions/{id}/proofs/{uid}`. El Historial enseña una miniatura en cada fila y, al tocarla, la pantalla de detalle muestra la foto en grande.

**Por qué se comprime antes de guardar:**
- Firestore no admite documentos de más de **1 MiB** (1.048.576 bytes). Una foto de cámara de un móvil actual ocupa entre 2 y 5 MB: ni siquiera cabe.
- El base64 ocupa **4/3** de los bytes originales (cada 3 bytes se escriben como 4 caracteres). Por eso el límite de 300 KB se mide sobre el texto base64 y no sobre el JPEG: deja margen de sobra hasta el 1 MiB.
- Cada vez que alguien lee el documento se descarga entera. Cuanto más pequeña, menos datos móviles y menos espera.
- Pesos medidos: foto de la cámara virtual del emulador Android, **133 KB → 62 KB**; foto 4K elegida en Chrome, **2401 KB → 94 KB** (25 veces menos).

**Cómo se comprime (`lib/utils/photo_compressor.dart`):** se decodifica la imagen con el paquete `image`, se endereza según su EXIF (las fotos de cámara vienen giradas), se reduce para que el lado mayor mida como mucho 800 px y se codifica en JPEG probando calidades 85, 70, 55 y 40 hasta que el base64 baja de 300 KB. Si ni con calidad 40 lo consigue, repite con 600 px y después con 400 px; solo si tampoco así baja, la pantalla avisa de que pruebe con otra foto. La prueba `test/photo_compressor_test.dart` lo comprueba con el peor caso para JPEG, una imagen de ruido puro: con 800 px se queda en 404 KB incluso a calidad 40, y la compresión la deja en 600 px y unos 295 KB.

**Por qué en un isolate y con `Isolate.spawn`:** decodificar y recomprimir una foto de 12 megapíxeles tarda lo bastante como para congelar la interfaz si se hace en el hilo principal. El isolate tiene su propia memoria y se comunica solo por mensajes: recibe los bytes y un `SendPort`, y envía números (`0.3`, `0.5`…) para el progreso y al final el JPEG. `compute` o `Isolate.run` serían más cortos, pero solo devuelven el resultado al final, sin mensajes intermedios para la barra.

**En el navegador no hay isolates reales:** en web, Dart no puede crear hilos con memoria propia, así que la compresión se hace en el hilo principal (`kIsWeb`) y la barra solo avanza a saltos. La lógica es la misma función (`compressSync`), que además se puede probar sin isolate.

**Por qué en `proofs` y no en el documento de la sesión:** el documento de la sesión lo lee todo el mundo en «Ahora»; si llevara la foto, cada fila de esa lista descargaría hasta 300 KB. En una subcolección aparte solo se descarga cuando hace falta verla, y las reglas pueden decidir quién la lee: **solo los participantes**, mientras que la sesión es pública.

**Permisos y denegación:**
- Android: `CAMERA` en `AndroidManifest.xml`. La galería usa el selector de fotos del sistema y no necesita permiso.
- iOS: `NSCameraUsageDescription` y `NSPhotoLibraryUsageDescription` en `ios/Runner/Info.plist`.
- Navegador: `image_picker` abre el selector de archivos; en el móvil ofrece también la cámara.
- Si se deniega el permiso, el SnackBar dice qué hacer: «Actívalo en Ajustes > Aplicaciones > Codo > Permisos, o elige una foto de la galería». Tras dos negativas Android ya no vuelve a preguntar, así que Ajustes es la única salida.

**Costes y límites conocidos:**
- Cada página del Historial hace 4 lecturas más, una por miniatura, y la regla de `proofs` hace otra (`get` de la sesión para comprobar los participantes). Con páginas de 4 es asumible.
- Borrar un documento en Firestore no borra sus subcolecciones: `deleteSession` borra primero la prueba y después la sesión. No son atómicas; cuando en la fase 2 la gente pueda unirse a sesiones se cambiará a un `WriteBatch`.

### Ubicación
Al crear una sesión se puede activar «Compartir ubicación aproximada» (apagado por defecto). Solo entonces se pide el permiso: en el momento en que el usuario decide compartir, no al abrir la app.

**Flujo:** `CreateSessionScreen` → `LocationAdmin.currentPosition()` (paquete `geolocator`), que comprueba en orden: servicio de ubicación encendido → permiso (lo pide si aún no se ha decidido) → lectura de la posición con 10 s como máximo. Cada fallo sale como `LocationFailure` con su `LocationError` y la pantalla decide el texto; ninguno deja el botón bloqueado:

| Caso | Qué ve el usuario |
|---|---|
| `denied` | Que lo permita o desactive la opción |
| `deniedForever` (Android tras dos negativas) | Que lo active en Ajustes, con botón que los abre |
| `serviceDisabled` (GPS apagado, también si se apaga durante la lectura) | Que active la ubicación |
| `timeout` | Que lo intente de nuevo |

**Qué se guarda:** `location` (`GeoPoint`) y `locationAt` (`Timestamp` del momento en que se midió la posición, que no es lo mismo que `startedAt`, el inicio de la sesión). Las coordenadas se redondean a **2 decimales** en `LiveSession.toFirestore`, así que ningún camino de escritura puede guardar la posición exacta: 0,01° son unos 1,1 km, suficiente para «cerca de mí» sin revelar dónde vive nadie. La posición exacta solo vive en el móvil (para centrar el mapa y calcular distancias) y nunca se guarda en el perfil. Al leer, `fromFirestore` la devuelve tipada en `latitude`, `longitude` y `locationAt`.

**Tecnologías de localización:**

| | GPS (satélites) | Red (wifi y antenas) | Proveedor combinado (*fused*) |
|---|---|---|---|
| Precisión | 3–10 m al aire libre; mala o nula en interiores | Wifi: 20–100 m; antenas: de cientos de metros a varios km | La mejor disponible según la prioridad pedida |
| Consumo | Alto (receptor encendido); el primer fijo puede tardar 30 s o más | Bajo; casi inmediato | Ajustable: usa solo lo necesario |
| Requisitos | Cielo visible | Wifi o cobertura, y datos | Google Play Services en Android |
| Cuándo usarla | Navegación, rutas, deporte | Ciudad o barrio, en interiores | Casi siempre: es la recomendada |

En Android, `geolocator` usa el proveedor combinado de Google Play Services (y `LocationManager` si no los hay); en iOS, Core Location ya mezcla las fuentes; en el navegador, la API de geolocalización decide el navegador (y solo funciona con HTTPS o en `localhost`).

**Lo que usa Codo y por qué:** permiso `ACCESS_COARSE_LOCATION` (no `FINE`) y `LocationAccuracy.medium`. Con el permiso aproximado Android ya limita la posición a un radio de 1,6 km, y como además se redondea a ~1 km, pedir el GPS solo gastaría batería y tiempo sin dar nada que se vaya a guardar. Que el usuario solo tenga que conceder la ubicación aproximada también hace más fácil que diga que sí. Al principio se usaba `LocationAccuracy.low`, pero en las pruebas Android devolvía la última posición guardada en vez de medir una nueva: varias sesiones creadas en sitios distintos salieron en el mismo punto, con un `locationAt` anterior a `startedAt`. `medium` pide una posición reciente sin encender el GPS.

**Probarlo en el emulador:** el emulador no tiene GPS ni antenas reales y, hasta que se le da una posición, todas las lecturas acaban en `timeout`. Se fija en ⋯ (Extended controls) → Location → *Set location*.

**Permisos declarados:** Android, `ACCESS_COARSE_LOCATION` en `AndroidManifest.xml`; iOS, `NSLocationWhenInUseUsageDescription` en `Info.plist`; en web no hay que declarar nada, el navegador pregunta solo.

### Mapa y «Cerca de mí»
Desde Ahora, el icono del mapa abre `SessionsMapScreen`: un mapa de **`flutter_map` sobre teselas de OpenStreetMap**, con la atribución «OpenStreetMap contributors» visible y `userAgentPackageName` puesto (la política de uso de los servidores de OSM exige que cada app se identifique). No se usa Google Maps porque necesita clave de API y cuenta de facturación; OSM es gratuito y solo pide identificarse y citar la fuente.

**Qué muestra:** un marcador por cada sesión pública con ubicación (las 50 más recientes; las que no tienen ubicación se filtran en el móvil) y, aparte, el marcador del usuario. Tocar un marcador abre el detalle de la sesión. Al abrir el mapa se pide la posición: si llega, el mapa se mueve hasta ella con un `MapController`; si falla (permiso denegado, GPS apagado…), se queda centrado en Madrid con un aviso y el mapa sigue siendo útil.

**«Cerca de mí»:** el botón del mapa (desactivado si no se sabe dónde está el usuario) abre una lista de esas sesiones ordenada por distancia, con «≈ 3,2 km» en cada fila: aproximada porque las posiciones guardadas están redondeadas a ~1 km.

**Qué se hace en un isolate y qué no:**
- **En isolate (`lib/utils/nearby_isolate.dart`):** calcular la distancia de cada sesión al usuario (fórmula del círculo máximo de `latlong2`, Dart puro, sin plugins) y ordenarlas. Al isolate solo viajan coordenadas (`LatLng`); devuelve pares `(índice, metros)` y la pantalla recupera cada sesión por su índice. Tras cada sesión envía el progreso (`1/7`, `2/7`…), que la pantalla pinta en una barra.
- **Fuera del isolate:** leer las sesiones de Firestore y pedir la posición. Son esperas de red o del sistema, no cálculo: no bloquean la interfaz (son asíncronas) y además usan plugins, que un isolate no puede llamar.
- **Por qué, si no hace falta:** ordenar unas decenas de sesiones no congela nada; el isolate se usa aquí para medirlo y saberlo. Tiempos medidos con un `Stopwatch` alrededor de todo el proceso (en modo debug, 7 sesiones, tres veces cada uno):

| | 1.ª vez | 2.ª | 3.ª |
|---|---|---|---|
| Android (emulador, con isolate) | 73 ms | 61 ms | 57 ms |
| Chrome (sin isolate, hilo principal) | 22 ms | 17 ms | 17 ms |

  Android tarda **más** con isolate que Chrome sin él: casi todo el tiempo es arrancar el isolate y copiar los mensajes, no calcular siete distancias. Con pocos datos, un isolate cuesta más de lo que ahorra; compensa cuando el cálculo dura lo bastante como para notarse en la interfaz (más de un fotograma, ~16 ms), como al comprimir una foto. Por eso en web, donde no hay isolates reales, la misma función `sortSync` corre directamente en el hilo principal.

**Límite conocido:** dos sesiones a menos de ~1 km acaban en el mismo punto redondeado y sus marcadores se apilan; se agruparán (*clustering*) en la fase 2.

---

### Funciones como valores (fase 3 · B1)

En Dart una función es un valor más: se guarda en una variable, se pasa como parámetro y se devuelve desde otra función. En Codo se usa así:

| Qué | Dónde | Para qué |
|---|---|---|
| `typedef` de función propio | `lib/utils/progress_callback.dart` → `ProgressCallback` | Da nombre al tipo «función que recibe el avance (0.0–1.0)». Lo usan `PhotoCompressor.compress` y `NearbySorter.sort` |
| Callback de hijo a padre | `lib/widgets/codo_nav_bar.dart` → `onSelected` | La barra (hijo) no sabe qué pantalla mostrar: avisa a `HomeScreen` (padre) del índice pulsado y el padre hace `setState` |
| Closure con estado | `lib/screens/profile/history_screen.dart` → `byCategory(category)` | Devuelve una función filtro que «recuerda» la categoría elegida aunque `byCategory` ya haya terminado |
| `where` | `history_screen.dart` → `_sessions.where(byCategory(_category))` | Se queda solo con las sesiones de la categoría elegida |
| `fold` | `history_screen.dart` → `visible.fold(0, (sum, s) => sum + s.durationMinutes)` | Suma los minutos de las sesiones visibles |
| `map` | `lib/repositories/*_repository.dart` → `snap.docs.map((doc) => doc.data())` | Convierte cada documento de Firestore en un objeto del modelo |
| `sort` con comparador | `lib/utils/nearby_isolate.dart` → `result.sort((a, b) => a.$2.compareTo(b.$2))` | Ordena las sesiones cercanas de menor a mayor distancia |

### Festivos desde una API pública (fase 3 · B2)

La tarjeta «Próximos festivos» de Pactos lee [Nager.Date](https://date.nager.at) (`GET /api/v3/PublicHolidays/{año}/ES`, sin clave). Solo se muestran los nacionales (`global: true`): en un festivo nacional el pacto no se rompe.

- **Capas:** `HolidaysAdmin` hace la petición `http` con 8 s de límite y traduce los fallos al enum `HolidaysError`. `HolidaysRepository` convierte el JSON con `Holiday.fromJson`, filtra los festivos desde hoy y reintenta **una** vez, salvo si los datos vienen mal o falta la URL, porque reintentar no lo arregla. `HolidaysCard` pinta los cuatro estados: cargando, error con Reintentar, vacío y datos.
- **La URL no está en el código:** sale de `String.fromEnvironment('HOLIDAYS_API_URL')`, que se rellena con `--dart-define-from-file=env.json` (ver «Ejecutar»).
- **Quién decide si hoy es festivo:** el servidor, no la app. La tarjeta solo informa; la racha la cierra `close_pact_days` con su propio reloj, así que cambiar la fecha del móvil no sirve de nada.

### El servidor: Cloud Functions en Python (fase 3 · B3)

**Qué es FaaS.** *Function as a Service*: se sube solo el código de cada función y el proveedor se encarga del resto. Arranca una instancia cuando llega una petición o un evento, la escala si hay muchas a la vez, la apaga cuando no hay trabajo y cobra por ejecución. No hay ningún servidor encendido que mantener ni que actualizar. A cambio, cada función debe ser corta y **sin estado** (lo que tenga que durar va a Firestore), y la primera llamada tras un rato parado tarda más (arranque en frío).

**Por qué FaaS (Cloud Functions de Firebase):** Firebase ya está en la app (Auth y Firestore). Las funciones reciben el usuario verificado sin código extra, escriben en Firestore con el Admin SDK y no hay ningún servidor que mantener. Solo cuestan cuando se ejecutan. Están en **Python 3.14**, en `europe-west1` y con `max_instances=3` para limitar el gasto (plan Blaze con alerta de 5 €).

| Función | Tipo | Qué hace | Cliente → servidor | Fichero |
|---|---|---|---|---|
| `pact_check_in` | HTTP (`on_call`) | Marca «hecho hoy» en un pacto. El **día lo pone el servidor** (Europe/Madrid), la app solo manda el `pactId`. Comprueba que eres miembro, que el pacto sigue activo y que no lo has marcado ya, todo en una transacción | La app (móvil o web) llama; la función responde | `functions/pacts.py` |
| `join_session` | HTTP (`on_call`) | Te une a una sesión de «Ahora» si quedan plazas (ver B4) | La app llama; la función responde | `functions/sessions.py` |
| `on_proof_created` | Disparador de Firestore | Al subir la foto de prueba (`live_sessions/{id}/proofs/{uid}`) suma 20 XP al perfil, una sola vez por sesión y usuario | No hay cliente HTTP: Firestore invoca la función al crearse el documento | `functions/xp.py` |
| `close_pact_days` | Programada (00:05, Europe/Madrid) | Cierra el día anterior de cada pacto activo: si los dos hicieron check-in o fue **festivo nacional**, suma el día; si no, el pacto se rompe | No hay cliente: Cloud Scheduler la lanza a su hora | `functions/pacts.py` |
| `create_donation` | HTTP (`on_call`) | Crea el pedido y la sesión de pago de Stripe Checkout (ver B5b) | La app llama a la función, y la función es **cliente** de la API de Stripe | `functions/donations.py` |
| `stripe_webhook` | HTTP (`on_request`) | Recibe de Stripe el resultado del pago, comprueba la firma y marca el pedido | **Stripe** es el cliente; la función es el servidor | `functions/donations.py` |
| `health` | HTTP (`on_request`, solo `GET`) | Ruta de salud: comprueba que la función arranca y llega a Firestore, y responde `ok` (200) o `degraded` (503) con la latencia. No lee datos de nadie (ver B7) | Cualquiera (navegador, script, monitor); la función responde | `functions/health.py` |

- **Seguridad:** todas exigen sesión iniciada y sacan el uid del token, nunca del cuerpo de la petición. Las reglas de Firestore impiden que la app escriba pactos, se meta en `participantIds` o se cambie la XP y las medallas: eso solo lo hace el servidor.
- **XP idempotente:** Firestore puede entregar el mismo evento dos veces, y una prueba se puede borrar y volver a subir. La función guarda la marca `xp_awards/{sesión}_{uid}` en la misma transacción que suma la XP; si la marca existe, no suma.
- **XP solo acompañado:** en la misma transacción lee la sesión y solo da XP si quien sube la prueba es participante y hay **al menos otra persona**. Sin eso, bastaba crear sesiones propias en bucle para sumar XP sin límite (V-03). Dos cuentas de la misma persona aún podrían hacerlo; el límite por usuario y App Check llegan en la fase 4.
- **Festivos cacheados:** `holidays.py` pide el año a Nager.Date una vez (10 s de límite y un reintento) y lo guarda en `holidays/ES_{año}`. El resto de noches lo lee de Firestore.
- **Errores:** la función responde con códigos de `HttpsError` (`already-exists`, `resource-exhausted`…). La app los traduce a un enum (`PactError`, `JoinError`, `DonationError`) y la pantalla decide el texto. Cada llamada tiene 15 s como máximo: sin red, el botón vuelve a estar disponible y la pantalla dice «Sin conexión», en lugar de quedarse esperando.
- **Avisos push:** `pact_check_in` y `join_session` son además **clientes de FCM**. Después de su transacción le piden a FCM que entregue un aviso, y FCM lo lleva al móvil sin que la app lo haya pedido (ver B5).

**Comparación con otras plataformas FaaS:**
| | Cloud Functions (Firebase) | AWS Lambda | Supabase Edge Functions |
|---|---|---|---|
| Lenguajes | Python, Node.js | Casi cualquiera (Python, Node, Java, Go…) | TypeScript (Deno) |
| Disparadores | HTTP, Firestore, Auth, programadas, Pub/Sub | HTTP (API Gateway), S3, DynamoDB, colas, programadas | HTTP; los eventos de la base de datos van por webhooks |
| Usuario identificado | Automático con `on_call` (token de Firebase Auth) | Hay que montarlo (Cognito y API Gateway) | Automático con el JWT de Supabase Auth |
| Base de datos | Firestore con Admin SDK | DynamoDB, RDS… se configura aparte | PostgreSQL de Supabase |
| Para Codo | **Elegida**: Auth y Firestore ya son de Firebase y los disparadores de Firestore no necesitan nada más | Más potente, pero habría que conectar Auth, base de datos y permisos a mano | Encajaría si los datos estuvieran en Supabase; no tiene disparadores de Firestore ni Python |


### Transacción en el servidor: unirse a una sesión con plazas (fase 3 · B4)

Cada sesión tiene `maxParticipants` (de 2 a 10, el creador incluido). `join_session` lee la sesión y añade al usuario **dentro de una transacción** (`@firestore.transactional`): si otra llamada cambia la sesión entre la lectura y la escritura, Firestore aborta y la función lo vuelve a intentar con los datos nuevos. Si hay mucha gente a la vez, cada reintento espera un tiempo al azar que se duplica (0,1 s, 0,2 s, 0,4 s…) para que los que chocaron no vuelvan a chocar; tras 10 intentos responde «inténtalo de nuevo» (`aborted`). Unirse dos veces no duplica: la segunda llamada responde que ya estás dentro.

**Solo sesiones públicas:** las amistades aún no se guardan, así que `join_session` rechaza con `permission-denied` las sesiones «solo amigos» (y las que no tienen `visibility`, que la app trata igual). Cuando exista `friendships` se cambiará por «es amigo del creador» (V-01 de la auditoría).

**Prueba de carga** (`functions/scripts/join_50.py`): 50 usuarios a la vez contra una sesión de 10 plazas (9 libres), con transacción y sin ella:

| | Respuestas | Creen estar dentro | Dentro de verdad | Resultado |
|---|---|---|---|---|
| Con transacción | 9 dentro · 21 llena · 20 reintentar | 9 | 9 | Correcto: ni se pierde ni sobra nadie |
| Sin transacción | 50 dentro | 50 | 1 | Fallo: cada escritura pisa la anterior |

El modo sin transacción solo existe con `FUNCTIONS_EMULATOR == "true"`; desplegado no se puede activar.

**Por qué en el servidor y no en el móvil:**
- El móvil no es de fiar: puede saltarse la comprobación de plazas, mandar el uid de otro o cambiar la hora. En el servidor el uid sale del token y la fecha del reloj del servidor.
- La regla está en un solo sitio. Si mañana cambia (lista de espera, solo amigos), se cambia la función sin publicar otra versión de la app.
- Las reglas de Firestore dicen *quién* puede escribir, pero no pueden reintentar, esperar ni contar con lo que otro cliente está escribiendo en ese momento.

**Firestore frente a una base de datos relacional para esta operación:**
- **Lo que da Firestore:** transacciones con reintento automático, escuchas en tiempo real (la lista de participantes se actualiza sola en todos los móviles) y escalado sin administrar nada.
- **Lo que no da:** no hay `CHECK`, `UNIQUE` ni claves ajenas, así que «no más de N» y «sin duplicados» los tiene que comprobar el código. Tampoco hay un `UPDATE … WHERE ocupadas < max` atómico en una sola orden: hay que leer y luego escribir. Además, un único documento que todos escriben a la vez es un punto caliente: con 50 a la vez muchas transacciones chocan, como se ve en la tabla.
- **En una relacional (PostgreSQL)** bastaría `UPDATE sesiones SET ocupadas = ocupadas + 1 WHERE id = $1 AND ocupadas < max`, que es atómico, y una tabla `participantes` con `UNIQUE (sesion_id, usuario_id)` para impedir duplicados. El bloqueo de fila (`SELECT … FOR UPDATE`) pone en cola a los demás en vez de abortarlos.

### Notificaciones push con FCM (fase 3 · B5)

Avisan de lo que le importa a **una persona**, nunca a todos: cuando alguien se une a **tu** sesión de «Ahora» y cuando **tu** compañero de pacto hace su check-in.

| Paso | Dónde | Cómo |
|---|---|---|
| Pedir permiso **en el momento adecuado** | `lib/widgets/push_prompt.dart` | Nunca al abrir la app: se pregunta al publicar una sesión («te avisamos cuando alguien se una») y tras tu check-in («te avisamos cuando tu compañero haga el suyo»). Entonces sale el diálogo del sistema (Android 13+ y navegador). Si ya respondió, no se le vuelve a preguntar |
| Token en el perfil | `NotificationsRepository.sync()` | Se guarda en `users/{uid}.fcmTokens`, una lista porque puede haber móvil y navegador. Las reglas solo dejan escribir los tuyos (10 como máximo) |
| Token actualizado | `onTokenRefresh` | FCM cambia el token a veces (reinstalar, borrar datos…); se vuelve a guardar. Los tokens que FCM rechaza los borra el servidor |
| App **abierta** | `HomeScreen` → `onMessage` | El sistema no enseña nada: la app muestra un aviso con el botón «Ver» |
| App **en segundo plano** | `onMessageOpenedApp` | Lo enseña el sistema; al pulsarlo se abre la pantalla del aviso |
| App **cerrada** | `getInitialMessage` | El aviso que abrió la app: al terminar de arrancar se abre su pantalla, no la de inicio |
| Navegador | `web/firebase-messaging-sw.js` y el enlace del aviso | El service worker recibe el aviso con la pestaña cerrada; al pulsarlo se abre `/?push=…&id=…` y la app va a esa pantalla |

- **Quién lo manda:** `functions/notify.py`, desde `pact_check_in` y `join_session`, **después** de su transacción (dentro se mandaría una vez por cada reintento). Si el envío falla, se apunta en el registro y la operación sigue: perder un aviso no deshace el check-in.
- **Qué lleva:** título, texto y `data` con `type` y `targetId`. La app abre la pantalla con esos datos y carga el documento actual, porque el aviso solo trae el id.
- **Claves:** la clave pública de Web Push (VAPID) va en `env.json`. El service worker coge la configuración del proyecto de `/__/firebase/init.js`, que sirve Firebase Hosting, así que no hay ninguna clave en el repositorio. Por eso, en la web los avisos solo funcionan servidos por Hosting, no con `flutter run -d chrome`.

### Pago de prueba con Stripe (fase 3 · B5b)

**Qué se cobra y por qué una donación:** Codo no vende nada físico. El Comodín y Codo Plus son contenido digital dentro de la app, y Google Play obliga a cobrarlos con Play Billing (fase 4). Por eso el caso de Stripe es una **donación voluntaria** («invítanos a un café»), que sí puede ir fuera de la tienda. Está en **modo de prueba**: no se cobra dinero real.

1. En Perfil → **Apoyar Codo**, eliges 1, 3 o 5 €.
2. La app llama a `create_donation`. El servidor comprueba el importe (la app no puede inventarse el precio), guarda el pedido en `donations/{id}` como `pending` y crea una sesión de **Stripe Checkout** con la clave secreta. Esa clave es un **secreto de Functions** (Secret Manager): no está en el código, ni en `.env`, ni en la app.
3. La app abre la página de pago de Stripe: en el móvil, el navegador; en la web, otra pestaña. Así se usa la misma página en las dos plataformas.
4. Stripe avisa a `stripe_webhook`. Lo primero que hace la función es **comprobar la firma** (`Stripe-Signature` con el secreto del webhook). Sin firma válida responde 400 y no toca nada, porque cualquiera puede llamar a esa URL.
5. Con la firma bien, una **transacción** marca el pedido como `paid`, `failed` (con el motivo, p. ej. `card_declined`) o `expired`. Un pedido ya pagado no cambia y el mismo evento no se aplica dos veces: Stripe reintenta y puede mandar los eventos desordenados.
6. La pantalla escucha `donations/{id}` y solo dice «¡Gracias!» cuando el **servidor** escribe `paid`. **La app nunca da nada por pagado por su cuenta.** Las reglas dejan leer solo tus donaciones y no dejan escribirlas desde la app.

Tarjetas de prueba: `4242 4242 4242 4242` paga; `4000 0000 0000 0002` se **rechaza**. Las dos con fecha futura y cualquier CVC.

### Tiempo real con WebSocket (fase 3 · B6)

**Qué hace:** en el detalle de una sesión en curso, los participantes ven la tarjeta **«En directo»**: quién está conectado ahora y si está *Concentrado* o *En descanso*. Si uno cambia su estado, los demás lo ven al instante.

**Por qué un servidor propio y no Firestore:** estar conectado es algo que solo vale mientras dura la conexión. Guardarlo en Firestore costaría una escritura por cambio y dejaría «conectado» a quien se queda sin batería. El socket sabe cuándo se corta y avisa a los demás.

| Pieza | Rol | Dónde |
|---|---|---|
| Servidor Dart (`shelf` + `shelf_web_socket`) | **Servidor**: una sala por sesión, reenvía la lista a todos los de la sala | `server/lib/codo_server.dart`, `server/lib/rooms.dart` |
| App (`web_socket_channel`) | **Cliente**: se une, manda su estado y escucha la lista | `lib/admins/presence_admin.dart`, `lib/screens/profile/live_presence_card.dart` |

**Mensajes (JSON):**
- Cliente → servidor: `{"type":"join","sessionId","uid","name"}` y `{"type":"state","state":"focus"|"pause"}`
- Servidor → cliente: `{"type":"presence","sessionId","members":[{"uid","name","state"}]}`, o `{"type":"error","code"}` si el mensaje no es válido
- El servidor siempre manda **la lista entera**: quien se reconecta no tiene que saber qué se perdió.

**Varios clientes y caídas:**
- Cada conexión es un cliente en la sala. Al entrar, salir o cambiar de estado, el servidor reenvía la lista a todos los de esa sala (y solo a ellos).
- Si un cliente se cae, el servidor lo saca de la sala y avisa al resto. Un ping cada 10 s detecta las conexiones muertas que no se cerraron bien.
- Si el servidor se cae, la app pasa a **«Reconectando…»** y lo intenta sola esperando 1, 2, 4, 8 y 16 s (con un botón «Reintentar ahora»). Al volver, se une otra vez y reenvía su estado. Nunca se queda en «Conectando…»: a los 5 s sin respuesta lo da por fallido.
- **Cliente que miente:** JSON roto, mensajes de un tipo desconocido, ids de más de 128 caracteres, estados inventados o mandar el estado sin haberse unido reciben un `error` y el servidor sigue funcionando. Como máximo 20 conexiones por sala.

**Límite conocido (fase 4):** el servidor se fía del `uid` que manda la app. En la fase 4 la app mandará su token de Firebase y el servidor lo verificará antes de dejarla entrar en la sala.

**Arrancarlo y probarlo:**

```powershell
cd server
dart pub get
dart run bin/server.dart     # escucha en el 8081 (o en $env:PORT)
```

- En `env.json`, `PRESENCE_WS_URL` es `ws://localhost:8081/ws` para Chrome. El emulador de Android llega al PC por `ws://10.0.2.2:8081/ws`.
- **Ruta de salud:** `http://localhost:8081/health` → `{"status":"ok","rooms":…,"clients":…,"uptimeSeconds":…}`
- **Dos clientes:** abre la misma sesión en Chrome y en el emulador de Android con dos cuentas que participen. Cambia el estado en uno y míralo en el otro; cierra el servidor (Ctrl+C) y vuelve a arrancarlo: los dos pasan a «Reconectando…» y vuelven solos.
- **Pruebas automáticas:** `cd server; dart test` (dos clientes que se ven, salas separadas, caída de un cliente y cliente que miente) y `flutter test test/presence_admin_test.dart` (reconexión sola y servidor apagado).
- Cada evento se registra con la hora en la consola del servidor: `connect`, `join`, `state`, `disconnect` y `error`.

### Desplegado y comprobado (fase 3 · B7)

**Dónde corre cada pieza y por qué:**
| Pieza | Dónde | Por qué |
|---|---|---|
| Cloud Functions (Python) | **Plan Blaze** de Firebase, `europe-west1`, `max_instances=3`, presupuesto con alerta de 5 € | Es la opción real: el profesor puede llamarlas sin arrancar nada, y el disparador de Firestore y la programada funcionan de verdad (el emulador no ejecuta la programada) |
| Servidor WebSocket (Dart) | En local (`dart run bin/server.dart`, puerto 8081) | Un socket necesita un proceso encendido todo el rato, que FaaS no da. Para la defensa basta con la red local; en la fase 4 irá a Cloud Run (ya lee el puerto de `PORT`) |

**Rutas de salud:**
- Funciones: `GET https://europe-west1-codo-941ac.cloudfunctions.net/health` (en el emulador, `http://127.0.0.1:5001/codo-941ac/europe-west1/health`) → `{"status":"ok","firestore":true,"latencyMs":…}`. Si Firestore no responde, `503` con `"degraded"`.
- WebSocket: `GET http://localhost:8081/health` → `{"status":"ok","rooms":…,"clients":…,"uptimeSeconds":…}`.

**Colección de peticiones** ([`functions/scripts/check_requests.py`](functions/scripts/check_requests.py)): lanza una petición a cada función con el caso bueno y los malos, y compara el código HTTP:

| Petición | Esperado |
|---|---|
| `GET health` / `POST health` | 200 / 405 |
| `GET /health` del servidor WebSocket | 200 |
| `join_session` sin usuario / sin `sessionId` / a una sesión que no existe | 401 / 400 / 404 `NOT_FOUND` |
| `pact_check_in` a un pacto que no existe | 404 `NOT_FOUND` |
| `create_donation` con un importe inventado (7 €) | 400 |
| `stripe_webhook` sin firma / con firma falsa | 400 / 400 |

```powershell
cd functions
venv\Scripts\python scripts\check_requests.py                       # contra los emuladores (crea un usuario de prueba)
venv\Scripts\python scripts\check_requests.py --base https://europe-west1-codo-941ac.cloudfunctions.net --token <ID token>   # contra la nube
```

**Registros:** cada función escribe con `print` lo importante (y `health` su resultado), y aparece en **Cloud Logging** (consola de Firebase → Functions → Registros, o `firebase functions:log`). Captura de una ejecución real: `docs/capturas/fase3/b7_registros.png`. El servidor WebSocket escribe sus eventos con la hora en su consola.

### Modelos de comunicación (fase 3 · B8)

```mermaid
flowchart LR
    App([App Codo<br/>móvil y web])

    subgraph RR [1 · Petición-respuesta]
        API[Nager.Date<br/>festivos]
        CF[Cloud Functions on_call<br/>pact_check_in · join_session · create_donation]
    end
    subgraph PUSH [2 · Push]
        FCM[Firebase Cloud Messaging]
    end
    subgraph WS [3 · Canal bidireccional]
        SRV[Servidor WebSocket Dart<br/>salas «En directo»]
    end
    subgraph TRG [4 · Disparador]
        FS[(Firestore)]
        TR[on_proof_created<br/>close_pact_days]
        ST[Stripe] -->|webhook firmado| WH[stripe_webhook]
    end

    App -->|HTTPS GET| API
    App -->|HTTPS + token| CF
    CF -->|pide el envío| FCM
    FCM -.->|aviso con la app cerrada| App
    App <-->|mensajes JSON en los dos sentidos| SRV
    App -->|sube la prueba| FS
    FS -->|documento creado| TR
    TR -->|suma XP / cierra el día| FS
    WH -->|pedido pagado| FS
```

| Modelo | Dónde en Codo | Cuándo conviene |
|---|---|---|
| **Petición-respuesta** | Festivos de Nager.Date; funciones `on_call` | Cuando el cliente pregunta algo y espera la respuesta en ese momento, y si no hay red puede reintentar |
| **Push** | FCM avisa al compañero de pacto y al creador de la sesión | Cuando el servidor tiene que avisar a alguien que no está mirando la app (incluso cerrada); no sirve para datos continuos |
| **Canal bidireccional** | WebSocket «En directo» | Cuando varios clientes deben ver cambios al instante y en los dos sentidos mientras están conectados; cuesta un proceso siempre encendido |
| **Disparador** | `on_proof_created` (al crear un documento), `close_pact_days` (a una hora), webhook de Stripe (cuando otro sistema avisa) | Cuando algo tiene que pasar como reacción a un evento, sin que ningún cliente lo pida ni pueda saltárselo |

## 🚀 Guía de arranque (en un equipo limpio)

### Requisitos
- Flutter SDK estable (Dart ^3.13). Compruébalo con `flutter doctor`.
- Android Studio con un emulador Android (API 34 o superior) o un móvil con depuración USB.
- Google Chrome (para la versión web).

### Pasos
```bash
git clone https://github.com/Aitoorchs7/codo.git
cd codo
flutter pub get
```

### Configuración de Firebase
La app necesita dos ficheros que **no están en el repositorio** (ver la tabla de abajo): `android/app/google-services.json` y `lib/firebase_options.dart`. Hay dos maneras de tenerlos:

**A. Usar el proyecto de Firebase de Codo (recomendada para corregir).** El autor entrega los dos ficheros por separado. Cópialos en sus rutas y la app se conecta al proyecto de Codo, que ya tiene los datos de ejemplo (6 pactos y 6 medallas).

**B. Usar tu propio proyecto de Firebase.**
1. En la [consola de Firebase](https://console.firebase.google.com) crea un proyecto.
2. **Authentication** → Método de acceso → activa **Correo electrónico/contraseña**.
3. **Firestore Database** → crea la base de datos y pega las reglas de la sección «Datos en Firestore».
4. Instala la CLI de Firebase y FlutterFire, inicia sesión y configura el proyecto desde la carpeta del repositorio. Esto genera los dos ficheros:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
5. Sube los datos de ejemplo con `seedSampleData()` (`lib/utils/example_data.dart`). Es seguro repetirlo: usa ids fijos y no duplica. Mientras lo haces, las reglas deben permitir `write` en `pacts` y `badges`; vuelve a dejarlas solo en lectura al terminar.
### Inicio de sesión con Google
- **Web:** usa la ventana emergente de Firebase (`signInWithPopup`). Solo necesita que el dominio esté en *Authentication → Settings → Dominios autorizados* (`localhost` y el de Hosting vienen por defecto).
- **Android:** usa `google_sign_in`, que muestra el selector de cuentas del móvil. Google solo acepta la petición si la app está firmada con una clave registrada, así que hay que añadir sus **huellas SHA-1 y SHA-256**:
  ```bash
  keytool -list -v -keystore "%USERPROFILE%\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android
  
### Ejecutar
```bash
flutter run --dart-define-from-file=env.json              # emulador o móvil Android
flutter run -d chrome --dart-define-from-file=env.json    # navegador
flutter test                                              # pruebas
```
`env.json` lleva las URLs de las APIs públicas (festivos y, en el laboratorio de AI2, el tiempo) y la clave pública de Web Push (`FCM_VAPID_KEY`, de la consola de Firebase → Configuración → Cloud Messaging → Certificados web push). No está en el repositorio: cópialo de la plantilla con `cp env.example.json env.json` y pon tu clave. Sin él la app funciona, pero la tarjeta de festivos avisa de que falta la URL y en la web no hay avisos push.
**Primer arranque:** en la pantalla de acceso, regístrate con un correo y una contraseña. Se crea tu perfil en `users/{uid}` y entras en la app.

### Ejecutar contra los emuladores de Firebase (sin tocar la nube)
Requisitos: [Firebase CLI](https://firebase.google.com/docs/cli) (`npm install -g firebase-tools`) y Java 11 o superior, que necesitan los emuladores.

```bash
# 0. Una vez: entorno de Python de las funciones y su configuración
cd functions
py -3.14 -m venv venv
venv\Scripts\pip install -r requirements.txt
copy .env.example .env
cd ..

# 1. Arranca Auth (9099), Firestore (8080) y Functions (5001) con los datos de prueba
firebase emulators:start --import=emulator-data

# 2. En otra terminal, la app conectada a los emuladores
flutter run --dart-define-from-file=env.json --dart-define=USE_EMULATORS=true              # Android
flutter run -d chrome --dart-define-from-file=env.json --dart-define=USE_EMULATORS=true    # navegador
```

**Scripts del servidor** (con los emuladores encendidos, desde `functions/`):
| Script | Para qué |
|---|---|
| `venv\Scripts\python scripts\seed_pacts.py` | Crea 4 pactos de prueba entre los usuarios de `emulator-data` (la app ya no puede escribir pactos). Se puede repetir. Con `--prod correo1 correo2` los crea en la nube entre dos cuentas reales (necesita `gcloud auth application-default login`) |
| `venv\Scripts\python scripts\run_close_day.py 2026-12-25` | Ejecuta a mano el cierre de un día. **El emulador no ejecuta funciones programadas** (no tiene Pub/Sub), así que `close_pact_days` se prueba así |
| `venv\Scripts\python scripts\check_requests.py` | Colección de peticiones del B7: una por función, con casos buenos y malos, comparando el código HTTP |
| `venv\Scripts\python scripts\join_50.py` | Prueba de carga del B4. Por defecto 50 hilos ejecutan el código de `sessions.py` contra el emulador de Firestore, porque el emulador de Functions arranca un proceso por petición y con 50 a la vez se queda colgado. Con `--http` hace 50 peticiones HTTP reales a la función; contra la desplegada: `$env:JOIN_URL="<url de join_session>"` antes de ejecutarlo |

**Stripe en local** (B5b):
1. Cuenta de Stripe en **modo de prueba**; la clave `sk_test_…` está en Developers → API keys.
2. [Stripe CLI](https://docs.stripe.com/stripe-cli): `stripe login`, y con los emuladores encendidos deja corriendo `stripe listen --forward-to http://127.0.0.1:5001/codo-941ac/europe-west1/stripe_webhook`. Al arrancar te da un `whsec_…`.
3. Crea `functions/.secret.local` (ignorado por git) con `STRIPE_SECRET_KEY=sk_test_…` y `STRIPE_WEBHOOK_SECRET=whsec_…`.
4. Al desplegar: `firebase functions:secrets:set STRIPE_SECRET_KEY` y `firebase functions:secrets:set STRIPE_WEBHOOK_SECRET`. Después, en Stripe → Webhooks, añade la URL de `stripe_webhook` con los eventos `checkout.session.completed`, `checkout.session.async_payment_succeeded`, `checkout.session.async_payment_failed`, `checkout.session.expired` y `payment_intent.payment_failed`. Ese webhook tiene su propio `whsec_…`.

**Avisos push en local:** FCM no tiene emulador. Con los emuladores encendidos, el envío va a FCM de verdad con las credenciales de `firebase login`. En Android hace falta un emulador **con Google Play**.

- **Cómo se elige el entorno:** `main.dart` lee la bandera de compilación con `bool.fromEnvironment('USE_EMULATORS')`. Sin la bandera, la app va a la nube; nunca hay un booleano que cambiar a mano en el código. En Android usa `10.0.2.2` (la dirección del ordenador visto desde el emulador) y en web `localhost`.
- **Datos de prueba:** `emulator-data/` (en el repositorio) trae usuarios de Auth y las sesiones de Firestore. Se cargan con el `--import` del paso 1, un solo comando.
- **Ver los datos:** la interfaz de los emuladores está en <http://localhost:4000>.
- **Guardar cambios en los datos de prueba:** `firebase emulators:start --import=emulator-data --export-on-exit=emulator-data`. Al parar con Ctrl+C se vuelven a exportar.

### Versión web en Firebase Hosting
**URL pública:** <https://codo-941ac.web.app>

Se publica la compilación web de la app (contra la nube, sin la bandera de emuladores):
```bash
flutter build web --release
firebase deploy --only hosting
```
`firebase.json` sirve la carpeta `build/web` y redirige todas las rutas a `index.html`, para que al recargar una pantalla interna no salga un 404. El inicio de sesión con Google funciona en esa URL porque los dominios de Hosting (`*.web.app` y `*.firebaseapp.com`) están autorizados por defecto en Authentication.

### Ficheros que NO están en el repositorio (y por qué)
| Fichero | Para qué sirve | Por qué no se sube |
|---|---|---|
| `android/app/google-services.json` | Conectar Android con Firebase | Identifica el proyecto de Firebase; se mantiene fuera por seguridad |
| `lib/firebase_options.dart` | Datos del proyecto Firebase para todas las plataformas (lo genera `flutterfire configure`) | Identifica el proyecto de Firebase; se mantiene fuera por seguridad |
| `android/key.properties`, `*.jks` | Firmar el .aab de release | Quien tenga la clave podría publicar versiones en mi nombre |
| `env.json` | URLs de las APIs públicas y clave VAPID para `--dart-define-from-file` (plantilla: `env.example.json`) | La configuración se separa del código; cada entorno pone la suya |
| `functions/.env` | Configuración de las funciones (plantilla: `functions/.env.example`) | Mismo motivo; las claves secretas no van aquí |
| `functions/.secret.local` | Claves de Stripe para el emulador | Son secretas; desplegadas van en Secret Manager (`firebase functions:secrets:set`) |
| `functions/venv/` | Entorno de Python local | Se recrea con `pip install -r requirements.txt` |
| `*-firebase-adminsdk-*.json`, `service-account*.json` | Cuenta de servicio para scripts contra la nube | Da acceso de administrador al proyecto; los scripts usan `gcloud auth application-default login` en su lugar |

**Comprobado con `git check-ignore -v`:** `google-services.json`, `firebase_options.dart`, `key.properties`, `*.jks`, `env.json`, `functions/.env`, `functions/.secret.local`, las cuentas de servicio, `functions/venv/` y `server/.dart_tool/` salen como ignorados; `env.example.json` y `functions/.env.example` (plantillas sin secretos) sí se suben.

---

## 🧪 Pruebas
**Automáticas** (26 pruebas con `flutter test`, sin Firebase real): ruta de arranque según sesión y onboarding, preferencias con valor corrupto, un mensaje por cada error de acceso, lectores seguros de campos, progreso de un pacto con datos extremos, compresión de fotos (también ruido puro, bytes que no son imagen y que se borra el GPS del EXIF) y orden por distancia de «Cerca de mí».

**Manuales de la fase 1b** (Android y navegador, con permisos denegados y sin conexión): [`docs/pruebas_fase1b.md`](docs/pruebas_fase1b.md).

**Manuales de la fase 1** en Android y web. Registro completo (26 pruebas, 14/10/2026) en [`docs/pruebas.md`](docs/pruebas.md). Resumen:

| Qué se probó | Esperado | Resultado Android | Resultado web |
|---|---|---|---|
| Splash con imagen y con URL rota | Imagen o estado de error, y sigue navegando | Correcto | Correcto (más rápido) |
| Onboarding: primera vez, no se repite, «Saltar» | 3 páginas solo la primera vez | Correcto | Correcto |
| Registro: correo usado, contraseña débil, correo inválido | Un mensaje concreto por error | Correcto | Correcto |
| Acceso, sesión persistente y cerrar sesión | Entra, conserva la sesión y «atrás» no vuelve a Home | Correcto | Correcto |
| Barra inferior | Cambia de sección y conserva el estado | Correcto | Correcto |
| Pactos y medallas: datos, vacío, error, imagen rota | 4 estados sin romper | Correcto (la carga no llega a verse, va muy rápido) | Correcto |
| Detalle de pacto | Abre el pacto correcto y vuelve | Correcto | Correcto |
| Tema claro/oscuro, letra grande, ancho de ventana | Todo legible, sin desbordes | Correcto | Correcto |

**Diferencias:** tras cerrar sesión, Android muestra dos avisos `PERMISSION_DENIED` en el log y el navegador ninguno (no se ven en pantalla; ver hallazgo 1 de `docs/pruebas.md`). «Atrás» sale de la app en Android y no hace nada en web.

## 🤖 Trabajo con IA
Este proyecto se desarrolla con asistentes de IA, de forma documentada:
- [`CLAUDE.md`](CLAUDE.md): arquitectura, normas y lo que el agente no debe tocar.
- [`.claude/`](.claude): agentes, skills y comandos propios.
- [`IA.md`](IA.md): bitácora de qué pedí, qué me dio y qué corregí.

## 🗺️ Estado del proyecto
- [X] **Fase 1** · Arranque: splash, onboarding, cuenta, Firestore, navegación (18/10/2026). Hecho: splash, onboarding, acceso, Firestore, barra inferior, pactos, medallas y rutas con argumentos. Pruebas Android/web hechas. Falta: PDF de entrega y envío
- [ ] **Fase 2** · Datos que duran: Drift, sincronización, copias (17/01/2027)
- [ ] **Fase 3** · El servicio: API pública, Cloud Functions, transacciones, push, Stripe de prueba y WebSocket (20/12/2026)
- [ ] **Fase 4** · Cobrar y publicar: Billing, AdMob, seguridad, Google Play (19/02/2027)

---
<p align="center">Proyecto integrado de 2.º DAM · IES Newton-Salas · 2026/27 · Aitor</p>

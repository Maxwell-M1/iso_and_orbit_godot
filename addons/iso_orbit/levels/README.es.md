<!-- translation of addons/iso_orbit/levels/README.md @ d415bdfa2e10 -->
# Niveles

[← Índice de documentación (repositorio de la demo)](../../../docs/es/index.md)

[English](README.md) · **Español** · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Esta es una traducción del [original en inglés](README.md).
> Si hay diferencias, la versión en inglés es la correcta.

Transiciones persistentes de nivel detrás de una pantalla de carga mientras el personaje del jugador, la cámara y la
interfaz siguen activos: un anfitrión de niveles que carga el siguiente nivel de forma asíncrona, intercambia escenas
e informa de cada fase mediante señales; portales con confirmación opcional; puntos de aparición
conscientes de las colisiones; alojamiento multimundo en servidor; y una pantalla de carga con captura desenfocada del
último fotograma, título del nivel, barra de progreso monótona y consejos.

Parte de Iso & Orbit. Probado en Godot 4.7.2 y 4.8. Licencia MIT (consulta `LICENSE`).

## Contenido

| Archivo | Clase | Responsabilidad |
|---|---|---|
| `level_host.gd` | `LevelHost` (`Node3D`) | Posee el nivel activo; `change_level(path, spawn_name, title, held)` carga de forma asíncrona, intercambia escenas y emite señales de ciclo de vida; los cambios retenidos se pausan en `level_built` hasta `release_change()`, y `cancel_change()` aborta en cualquier fase; reenvía entradas/salidas de portales (incluidos los añadidos dinámicamente) como `portal_entered` y `portal_exited` |
| `level_set.gd` | `LevelSet` (`Node`) | Aloja varios niveles a la vez, cada uno en un mundo aislado de física y navegación (`SubViewport`), para servidores cuyos jugadores ocupan distintos niveles: carga en segundo plano, eliminación, señales de ciclo de vida, traslados preposicionados (`move_into()`) y búsqueda de nivel a partir de un nodo |
| `level_portal.gd` | `LevelPortal` (`Area3D`) | Activador de salida de nivel: detecta viajeros, viaja con `travel()` o de inmediato cuando `auto_travel` es `true`, muestra `title` en un letrero opcional y expone `has_body()` e `is_traveller()` |
| `spawn_point.gd` | `SpawnPoint` (`Marker3D`) | Punto de llegada con nombre orientado según el eje −Z del marcador; `find_free_place()` y `find_free_place_around()` colocan varios personajes separados por `spacing` fuera de cuerpos solapados y áreas en monitorización (`keep_out_of_areas`) |
| `loading_screen.gd`, `loading_screen.tscn`, `loading_background.gdshader`, `loading_screen_theme.tres` | `LoadingScreen` (`CanvasLayer`) | Capa de transición: instantánea desenfocada, oscurecida y con acercamiento lento del último fotograma, título del nivel, barra de progreso sin retrocesos y consejos; bloquea la entrada de juego mientras es visible salvo controles registrados con `let_input_through()` |

Independiente: no requiere ningún otro addon. `LevelHost` no depende de personajes, cámaras ni interfaz; tu escena
principal los conecta mediante sus señales.

## Configuración

1. Copia esta carpeta en `res://addons/iso_orbit/levels/`.
2. En tu escena principal persistente, añade un `Node3D` con `level_host.gd` e instancia el nivel inicial como su hijo.
   El anfitrión usa `initial_level` si está asignado en el **Inspector** (Inspector), o su primer hijo `Node3D` si no.
   Si el anfitrión tiene otros hijos `Node3D` (como marcadores o luces), asigna `initial_level` explícitamente para
   evitar una advertencia. Coloca el personaje, la cámara y la interfaz junto a `LevelHost`, nunca dentro de una escena
   de nivel.
3. Instancia `loading_screen.tscn` en la escena principal y asígnalo a `LevelHost.loading_screen` en el **Inspector**
   (Inspector) (o déjalo vacío para cambiar de nivel sin pantalla de carga).
4. En cada escena de nivel, añade un `Marker3D` con `spawn_point.gd` en el suelo y establece `spawn_name` en `default`,
   más puntos de aparición con nombre adicionales para llegadas de portales.
5. Para cada portal, añade un `Area3D` con `level_portal.gd` y un `CollisionShape3D`. Asegúrate de que su
   `collision_mask` incluya la capa de colisión del personaje, y configura `target_level` (ruta del archivo de escena),
   `target_spawn` y `title` en el **Inspector** (Inspector). Añade el cuerpo del personaje al grupo `player` (o cambia
   `traveller_group` para que coincida).
6. Conecta las señales de `LevelHost` en el script de tu escena principal:
   - `level_change_started`: oculta elementos que no deben aparecer en la captura de carga (como avisos de acción o
     marcadores de depuración) y desactiva la entrada de juego;
   - `level_loaded(level, spawn)`: mueve el personaje a `spawn` (usa `GroundCharacter.teleport()` para evitar arrastre
     de interpolación) y orienta la cámara;
   - `level_change_finished`: restaura la entrada de juego;
   - `level_change_failed(path, error)`: restaura la entrada de juego y la interfaz oculta; el nivel actual permanece
     activo. En caso de fallo solo se emite esta señal, nunca `level_change_finished`;
   - `level_change_cancelled(path)` (si llamas a `cancel_change()`): trátala igual que un fallo;
   - `portal_entered(portal)` y `portal_exited(portal)`: muestra y oculta tu aviso de acción de viaje, llamando a
     `portal.travel()` al confirmar.

`LevelHost` no emite señales para el nivel inicial; inicialízalo en `_ready()` de tu escena principal usando
`get_current_level()` y `find_spawn_point()`.

### Transiciones, cancelación y comportamiento de pausa

Por defecto, los portales esperan confirmación: tu juego muestra un aviso de acción y llama a `portal.travel()`. Cuando
`auto_travel` es `true`, el portal se activa en cuanto entra un viajero válido (útil para puertas o bordes de mapa).
Las transiciones comienzan en diferido justo tras la solicitud para que los portales puedan activarse de forma segura
desde llamadas de solapamiento físico.

Durante una transición estándar, `LevelHost` pausa el árbol de escenas para cargar e intercambiar escenas, espera en
pausa a que el mapa de navegación incorpore el nuevo nivel, despausa y renderiza algunos fotogramas detrás de la
pantalla de carga para que los shaders se compilen fuera de la vista antes de desvanecer la pantalla. Ajustes clave:
`min_loading_time` (0.6 s de duración mínima de pantalla), `warmup_frames` (3 fotogramas renderizados detrás de la
pantalla) y `navigation_timeout` (2 s de espera máxima para que el mapa de navegación esté listo). Consulta
transiciones activas con `is_changing()`.

`change_level()` devuelve `ERR_BUSY` si ya hay una transición o una salida del árbol del anfitrión en curso, o
`ERR_FILE_NOT_FOUND` / `ERR_INVALID_PARAMETER` ante una ruta de escena inválida. Los fallos asíncronos conservan el
nivel actual, emiten `level_change_failed` y permiten que las siguientes solicitudes carguen la escena de nuevo.
`LevelHost` solo libera la pausa que posee: abre cualquier ventana modal que pause solo después de
`level_change_finished`. Todas las animaciones y esperas de la pantalla usan tiempo real, independiente de
`Engine.time_scale`.

Una solicitud aceptada mientras `LevelHost` está fuera del árbol de escenas espera hasta que el anfitrión entre (o
vuelva a entrar) al árbol y arranca tras la inicialización. Salir de nuevo del árbol cancela la reanudación encolada, y
liberar un anfitrión en espera recoge su carga pendiente. Al completarse una solicitud, un anfitrión retenido queda
listo de inmediato para la siguiente transición.

`LevelHost` avanza su máquina de estados en `SceneTree.process_frame` sin corrutinas. Dos señales adicionales enmarcan
el intercambio de escenas: `level_built(level)` se emite una vez instanciado el nuevo nivel (antes de entrar al árbol),
y `level_leaving(level)` se emite justo antes de que salga el nivel anterior. Pasar `held = true` a
`change_level(path, spawn_name, title, true)` pausa la transición en `level_built` hasta llamar a `release_change()`
(usado en juego en red mientras se espera a que el servidor termine de sincronizar el nivel). Llamar a `cancel_change()`
aborta en cualquier fase y emite `level_change_cancelled(path)`: antes de `level_leaving`, se conserva el nivel anterior
y se libera el recién construido; después de `level_leaving`, se conserva el nivel nuevo y las esperas restantes acaban
al instante; una cancelación pedida en medio del intercambio se dispara justo tras `level_loaded`. En todos los casos
termina la pausa propia, la pantalla de carga se cierra y puede iniciarse una transición nueva directamente desde el
manejador de señal. Sin transición activa (o sin transición retenida), `cancel_change()` y `release_change()` devuelven
`ERR_DOES_NOT_EXIST`.

### Servidores multimundo, colocación al aparecer y casos límite

Para juegos en red, establece `pause_game` en `false` para que la partida continúe detrás de la pantalla de carga para
los demás jugadores, y pon `portals_change_level` en `false` para que los portales emitan
`portal_travel_requested(portal)` en lugar de cambiar localmente (permitiendo que el cliente solicite al servidor).

En un servidor, `LevelSet` aloja cada nivel en su propio mundo aislado: `initial_level` entra de inmediato,
`add_level(path)` carga niveles adicionales de forma asíncrona (emitiendo `level_made` antes de que el nivel entre en
su mundo para que el servidor lo registre y luego `level_added`), `remove_level()` retira un nivel y su contenido tras
`level_leaving`, y `move_into(node, level, at)` traslada un cuerpo a otro nivel con la transformación `at` antes de
entrar en el mundo destino. Los niveles se emparejan por archivo de escena canónico sin importar la sintaxis de ruta
(`LevelSet.file_of()` normaliza rutas `uid://` y `..`).

`SpawnPoint.find_free_place(body)` encuentra el punto despejado más cercano para un personaje que llega. Las llegadas
pendientes reservan sus formas de colisión activas hasta el siguiente tick de física entre todos los puntos de
aparición del mismo mundo, impidiendo que llegadas simultáneas solapen cuerpos grandes. Para un cuerpo que rotará al
llegar, `find_free_place_with_basis(body, body_basis, ignored = [])` comprueba y reserva su futura base global
(incluida escala) sin mutar el cuerpo; la consulta estándar usa su base actual (orientación global en el árbol incluido
cualquier padre rotado, o base local si aún no está en el árbol). Cuando `keep_out_of_areas` es `true` (por defecto),
se rechazan puntos que solapen áreas en monitorización cuya máscara coincida con la capa del cuerpo —como portales,
zonas de interacción o zonas de descubrimiento. `SpawnPoint.find_free_place_around(near, origin, body, body_basis)`
ejecuta la misma búsqueda alrededor de cualquier transformación en el mundo de `near` usando reservas compartidas,
devolviendo `NAN` si no hay hueco libre para que quien llama decida cómo tratar la saturación.

`LevelPortal.has_body(body)` comprueba el solapamiento real de formas en la transformación actual, funcionando incluso
en el mismo fotograma en que se mueve un personaje y devolviendo `false` de inmediato cuando el cuerpo pasa a otro
nivel. Las suscripciones de portales siguen al nivel activo: un portal reemparentado solo informa a su nuevo anfitrión,
y un portal ocupado que sale de su nivel descarta su aviso de acción de viaje.

Liberar un `LevelHost` o `LevelSet` mientras hay una carga en segundo plano activa (también al salir) espera a que
termine para que los hilos en segundo plano no dejen errores al cerrar. Cuando un anfitrión sale del árbol, cancela su
transición activa, libera su pausa, desconecta esperas de navegación inconclusas y libera su pantalla de carga y captura
de entrada. La cancelación apunta a la instancia de pantalla abierta realmente, conserva operaciones más nuevas de
pantalla, llama al método público `close()` de una pantalla personalizada sin esperar un `open()` desfasado y evita
enviar cierres duplicados. Si una pantalla de carga opcional se libera a mitad de transición, el anfitrión superviviente
completa la transición sin ella.

### Personalización de la pantalla de carga

`LoadingScreen.open(title)` y `close()` arrancan de forma asíncrona y vuelven de inmediato. `LevelHost` sigue el
progreso con `is_covering()` (señal `covered`) e `is_open()` (señal `gone`); las subclases personalizadas que
sobrescriban `open()` o `close()` deben conservar este contrato. La pantalla captura el viewport dos fotogramas después
de `open()`. Volver a abrirla mientras ya es visible o se está desvaneciendo conserva la instantánea existente y vuelve
a aparecer suavemente desde la transparencia actual.

Para capas superpuestas que deben seguir siendo interactivas durante la carga (como un panel de conexión perdida),
llama a `let_input_through(control)` para que los eventos de ratón sobre `control` y los eventos no de ratón mientras
el foco está dentro de `control` lleguen a la interfaz (ten en cuenta que esos eventos también pasan por `_input()` en
nodos anteriores del árbol; todo lo que la interfaz no gestione lo consumen los manejadores de atajos y de entrada no
gestionada de la pantalla). Llama a `stop_letting_through(control)` para dejar de reenviar.

El estilo visual reside en `loading_screen_theme.tres` (variaciones de tipo de tema `LoadingTitle`, `LoadingBar` y
`LoadingTip`). Asigna otro tema a la raíz de la pantalla o copia `loading_screen.tscn` para crear tu propio diseño: el
script espera un nodo `Root` y los nodos de nombre único `Background`, `Title`, `Bar` y `Tip`. Añade cadenas a `tips`
para mostrar consejos de carga; cada consejo se traduce y pasa opcionalmente por `tip_format` (por ejemplo,
`InputNames.format` de `ui_screens` convierte `{sprint}` en la tecla asignada actualmente).

## Ejemplo, pruebas y alcance

Con `LevelHost` conectado en tu escena principal, inicia una transición local con:

```gdscript
var error := host.change_level("res://levels/island.tscn", &"dock", "Island")
if error != OK:
	print("Level change did not start: ", error_string(error))
```

Gestiona `level_change_failed` para errores que ocurran de forma asíncrona después de que `change_level()` devuelva
`OK`.

En el repositorio de la demo, ejecuta `tests/run_checks.gd -- level_checks` usando el comando en `docs/es/testing.md`.
Esta suite verifica caminos de carga y fallo, portales, colocación al aparecer, mundos aislados, cancelación y
reentrada al árbol, propiedad de la pantalla de carga y colocación en la escena principal.

Toda raíz de nivel debe ser un `Node3D`. `LevelHost` gestiona un nivel activo a la vez; `LevelSet` ofrece mundos
aislados pero no replica objetos ni genera jugadores. `find_free_place()` busca en una cuadrícula finita alrededor del
marcador y registra una advertencia si no cabe ningún punto, así que deja suficiente suelo despejado alrededor de los
puntos de aparición para tu número esperado de jugadores. `LoadingScreen` captura el viewport en el que vive: colócala
en el viewport visible del jugador, nunca dentro de un mundo exclusivo de servidor.

> **Nota de Godot 4.7:** Cargar en segundo plano un nivel que carga por primera vez una inclusión de shader (u otro
> recurso) dentro del hilo cargador filtra un objeto al salir (`godotengine/godot#120661`). Precarga las inclusiones
> compartidas de shaders al iniciar en un autoload. La demo hace esto con sus inclusiones de shaders del mundo, y
> `tests/run_checks.gd -- level_load_leak` comprueba cada nivel en un proceso dedicado buscando fugas al salir.

## Documentación

En el repositorio de la demo: `docs/es/systems/levels.md` y `docs/es/integration.md`.

---

*Esta página corresponde a Iso & Orbit 2.0.0.*

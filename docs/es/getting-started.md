<!-- translation of docs/en/getting-started.md @ c416c82a2aa1 -->
# Primeros pasos

[← Índice de documentación](index.md)

> Esta es una traducción del [original en inglés](../en/getting-started.md). Si hay diferencias, la versión en inglés
> es la correcta.

## Requisitos

- **Godot 4.7.2 o 4.8** (la compilación estándar es suficiente; el proyecto es GDScript puro y no requiere el SDK de
  .NET).
- **Sin dependencias externas:** Jolt Physics viene integrado en Godot, el renderizador es Forward+ y todos los
  modelos, texturas y sonidos están incluidos en el repositorio.

## Abrir y ejecutar

1. Clona el repositorio.
2. Abre el Gestor de proyectos de Godot, haz clic en **Import** (Importar), selecciona `project.godot` y abre el
   proyecto. Espera a que termine la primera importación (la caché `.godot/` no se guarda en git).
3. Pulsa F5 para ejecutar la demo. La escena principal (`res://gdscript/boot.tscn`) inicia un jugador mediante una
   sesión local loopback (local loopback) —juego y servidor en un mismo proceso— sin aceptar conexiones remotas. Si
   falta la carpeta de la demo en red (`gdscript/network/`) o el addon `network`, `boot.tscn` lanza directamente
   `res://gdscript/main.tscn` sin red. Ambas se juegan igual.

En el primer inicio, `LanguagePrompt` te pide elegir un idioma de interfaz (resaltando de antemano el idioma de tu
sistema operativo) antes de empezar a jugar y guarda la elección en `user://settings.cfg`. Los siguientes inicios
restauran automáticamente los ajustes guardados; abre **Configuración (F10)** y haz clic en **Restablecer todo** para
recuperar los valores predeterminados (conservando los indicadores únicos del primer inicio). En un clonado limpio,
deja terminar la importación antes de abrir scripts o ejecutar pruebas, y nunca copies una carpeta `.godot/` de otro
proyecto.

## Qué verás

El héroe aparece en el centro de un claro cercado. La ayuda de controles activa aparece en la esquina superior izquierda
y el contador de FPS en la esquina superior derecha.

- **Clic izq. en el suelo:** corre hasta ese punto rodeando obstáculos; un marcador de clic señala el destino.
- **Mantener Clic izq.:** dirige continuamente tras el cursor.
- **Clic der. + ratón:** orbita la cámara. **Rueda del ratón:** acerca o aleja el zoom.
- **Mantener Clic der. y luego Clic izq.:** corre en la dirección hacia la que mira la cámara. **Mantener Clic izq. y
  luego Clic der.:** mira alrededor conservando el rumbo. **Clic der. + WASD:** se mueve según la cámara.
- **Shift** esprinta, **Space (Espacio)** salta, **E** confirma avisos de acción y **F10** abre **Configuración**.

Consulta [Controles](controls.md) para ver la referencia completa.

Puntos de interés para explorar en la demo:

- **Círculo Antiguo** (noroeste del punto de aparición): camina detrás de las columnas para ver la silueta ocluida del
  héroe.
- **Campamento de Viajeros** (este) y **Granja del Pozo** (suroeste): conoce a los PNJ estáticos. El Caballero patrulla
  desde la granja a través del laberinto de setos: bloquéale el paso y se girará hacia ti y hablará tras una breve
  espera.
- **Cumbre de los Vientos** (noreste): haz Clic izq. en la cima para ver al héroe seguir el sendero en espiral.
- **Elementos de prueba de búsqueda de rutas:** el laberinto de setos, la plataforma con rampa y escaleras, y la trampa
  en forma de U cerca del punto de aparición.
- **Fila de aspectos del héroe:** los diez aspectos del héroe están en fila junto al muro sur. Cambia de aspecto en
  **Configuración (F10) → Personaje → Aspecto del héroe**.
- **Plataforma de teletransporte** junto al Círculo Antiguo: pisa la plataforma y pulsa E (o haz Clic izq. en el
  aviso de acción) para viajar a **Isla Solitaria** y al **Campamento del Ermitaño**. Usa la plataforma de la isla
  ("Teletransporte: Valle Verde") para regresar.
- **Palanca y brasero** cerca del punto de aparición: acércate a la palanca y confirma "Accionar la palanca" con E o un
  Clic izq. para encender o apagar el brasero. En Isla Solitaria, observa el velero rodear la costa.

## Jugar en red

La demo en red se lanza desde su propia escena: abre `res://gdscript/network/net_launcher.tscn` en el editor y pulsa F6
(**Run Current Scene** (Ejecutar Escena Actual)), o ejecuta `godot --path . res://gdscript/network/net_launcher.tscn`
desde la terminal. Hasta ocho jugadores comparten los mismos niveles en un servidor.

- **Prueba local:** la forma más rápida de probar multijugador en una sola máquina. Inicia un servidor headless y una
  segunda ventana de cliente en el lado derecho de la pantalla, mientras la ventana del lanzador pasa a ser el primer
  cliente. Pasa `-- --local-test` en la línea de comandos para lanzarlo de inmediato. Cerrar la primera ventana cierra
  automáticamente el servidor y la segunda ventana. El segundo cliente usa su propio archivo de reconexión, así que
  **Volver a la partida** siempre restaura la sesión de la primera ventana.
- **Unirse:** introduce la dirección del servidor, el puerto (`7777` por defecto) y el nombre del jugador, y haz clic en
  **Unirse**. Los nombres duplicados se numeran automáticamente en el servidor (por ejemplo, "Viajero 2").
- **Crear partida:** inicia un servidor integrado y un cliente local en un mismo proceso para que otros jugadores puedan
  unirse en el puerto elegido. **F10** pausa el host mientras no haya ningún otro jugador conectado. Cerrar la ventana
  detiene el servidor para todos.
- **Servidor:** ejecuta una ventana de servidor dedicado que muestra los jugadores conectados. Para un servidor
  headless, ejecuta `godot --headless --path . res://gdscript/network/net_server.tscn -- --port 7777`.
- **Volver a la partida:** aparece solo tras un cierre inesperado del cliente mientras el servidor aún reserva tu plaza
  (un minuto por defecto). Haz clic para reconectar con tu héroe donde lo dejaste; el cliente nunca reconecta
  automáticamente.
- **Cifrado de red (DTLS):** en el primer inicio, el lanzador pregunta una sola vez si quieres configurar el cifrado
  DTLS opcional con un certificado autofirmado local (después de elegir idioma si aún no se había seleccionado ninguno,
  para que el diálogo de cifrado se abra ya en el idioma elegido). Si lo rechazas, recuerda tu elección y no vuelve a
  preguntar; puedes activar, desactivar o recrear el certificado en cualquier momento desde **Configuración de red** en
  el lanzador o en **Configuración (F10) → Red**.

Qué ocurre en un cliente multijugador:

- Tu propio héroe responde de inmediato a la entrada del ratón y el teclado mediante predicción en el cliente mientras
  el servidor valida cada tick de física. Los demás jugadores y los PNJ se renderizan como réplicas de red impulsadas
  por instantáneas del servidor.
- Las plataformas de teletransporte y la palanca envían solicitudes al servidor para que todos los jugadores vean el
  mismo resultado. Por defecto, activar una plataforma de teletransporte traslada juntos a todos los jugadores de ese
  nivel.
- Un pilar de luz marca dónde entra o sale otro jugador. Pulsa **Tab** para rotar la cámara por los demás jugadores de
  tu nivel y volver a tu héroe (tu héroe ignora la entrada de movimiento mientras observas a otro).
- La línea de estado inferior izquierda muestra tu nombre, la dirección del servidor, el recuento de jugadores en el
  nivel y en total, y el tiempo de ida y vuelta de los paquetes.
- Si se cae la conexión, un aviso superior muestra la cuenta atrás de reconexión y un botón **Salir**, mientras los
  demás jugadores ven una insignia de "sin conexión" sobre tu héroe. Cuando vence el tiempo o el servidor se detiene,
  **Aceptar** te devuelve al lanzador.
- **F10** abre **Configuración** sin pausar una sesión multijugador; un host solo pausa cuando no hay otros jugadores
  conectados.
- **F3** muestra u oculta el panel de depuración de red en la esquina inferior derecha: tiempo de ida y vuelta,
  pérdidas, tráfico, réplicas, predicciones y órdenes; el panel de un host también lista sus jugadores. Para mostrarlo
  desde el inicio, pasa `-- --net-debug` en la línea de comandos; la prueba local se lo transmite también a la segunda
  ventana.

## Configuración

Pulsa F10 para abrir **Configuración** (pausa las partidas de un jugador) y Esc o F10 para cerrarla. Los cambios se
aplican de inmediato y se guardan en `user://settings.cfg`. Para ocultar la ayuda superior izquierda, desactiva
**Configuración (F10) → Interfaz → Ayuda de controles y velocidad**; el idioma de la interfaz está en la misma pestaña.
Referencia completa: [Configuración](settings.md).

## Ejecutar las pruebas

```bash
godot --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd
```

Sustituye `godot` por tu ejecutable de Godot 4.7.2 o 4.8 (en Windows, usa el ejecutable `_console.exe` para ver la
salida estándar y los códigos de salida correctos). En un clonado limpio, importa primero el proyecto una vez, ya sea
en el editor o mediante `godot --headless --path . --import`. Detalles: [Pruebas](testing.md).

## Siguiente paso

- [Migrar un juego de 1.3.0](migration-2.0.md): conectar `NavigationMoverDrive` y actualizar archivos copiados de la
  demo.
- [Transferir el héroe de la demo](integration.md#transferir-el-héroe-de-la-demo-a-tu-proyecto): lista exacta de
  archivos, nivel de prueba mínimo y pasos de verificación.
- [Configuraciones](configurations.md): comparar la configuración predeterminada con el movimiento con ratón guiado por
  rutas y la exploración con seguimiento de cámara.
- [Arquitectura](architecture.md): responsabilidades de nodos y flujo de datos por tick.
- [Preparación del proyecto](project-setup.md): capas de física, acciones de **Input Map** (Mapa de Entrada) y ajustes
  opcionales de la demo.

---

*Esta página corresponde a Iso & Orbit 2.0.1.*

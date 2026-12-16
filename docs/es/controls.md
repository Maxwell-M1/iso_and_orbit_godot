<!-- translation of docs/en/controls.md @ 82e80c1709cf -->
# Controles

[← Índice de documentación](index.md)

> Esta es una traducción del [original en inglés](../en/controls.md). Si hay diferencias, la versión en inglés es la
> correcta.

La demo se controla con el ratón y el teclado. Los botones del ratón se indican como **Clic izq.** (botón
izquierdo), **Clic central** (botón central) y **Clic der.** (botón derecho). Puedes ajustar los controles en
[Configuración (F10)](settings.md). Para saber cómo funcionan, consulta [Entrada](systems/input.md).

Todas las asignaciones de teclado y ratón en esta página y en el resto de la documentación se refieren a los valores
predeterminados de la demo en **Project → Project Settings → Input Map** (Proyecto → Configuración del Proyecto → Mapa
de Entrada). Las ayudas en partida, las etiquetas de configuración y los consejos de carga leen las asignaciones
actuales en vivo y se actualizan automáticamente si las cambias (consulta
[Nombres de teclas en los textos](systems/ui.md#nombres-de-teclas-en-textos)).

| Entrada | Acción |
|---|---|
| Clic izq. en el suelo | Correr por una ruta de navegación hasta ese punto rodeando obstáculos; aparece un marcador de clic en el suelo |
| Clic izq. en un objeto interactuable | Al pasar el cursor se resalta el objeto y cambia el cursor; al hacer Clic izq., el héroe camina por una ruta de navegación hasta su punto de acercamiento y lo activa sin colocar un marcador en el suelo |
| Mantener Clic izq. | Correr continuamente tras el cursor; el cursor se oculta al correr |
| Mantener Clic izq. y luego Clic der. | Mirar alrededor al correr: mover el ratón orbita la cámara mientras el héroe mantiene el rumbo. Suelta Clic der. para retomar la dirección con el ratón |
| Mantener Clic der. y luego Clic izq. (o ambos en 0,2 s) | Correr en la dirección hacia la que mira la cámara y girar con ella; A y D desvían en diagonal hacia delante. Suelta Clic izq. (o ambos botones en cualquier orden) para detenerte |
| Clic der. + ratón | Orbitar la cámara alrededor del héroe; el cursor vuelve a su posición anterior al soltar |
| Clic central o C | [Desplazar la cámara](systems/camera.md#desplazar-la-cámara). El cursor permanece en su posición inicial. Si activas **Mantener pulsado Clic izq.**, usa C + Clic izq. o Clic central. |
| Clic der. + WASD | Moverse según la cámara en modo **Lateral** o **Giro** (ver abajo). Suelta las teclas o Clic der. para detenerte |
| Rueda del ratón | Gira la rueda hacia arriba para acercar la cámara o hacia abajo para alejarla. También funciona mientras desplazas la cámara. |
| Shift | Esprintar mientras se mantiene pulsado o alternar el esprint al pulsar (configurable). Con la fatiga activada, dura hasta agotar la resistencia (barra de resistencia en la parte inferior de la pantalla) |
| Space (Espacio) | Saltar |
| E | Confirmar el aviso de acción activo (usar una plataforma de teletransporte, accionar una palanca o hablar con un PNJ en patrulla). Hacer Clic izq. en el aviso hace lo mismo. El modo (**Ratón y tecla**, **Solo ratón** o **Solo tecla**) se configura en **Configuración (F10) → Controles** |
| F10 | Abrir o cerrar **Configuración** (pausa partidas de un jugador y hosts vacíos; Esc también la cierra). En multijugador con otros jugadores conectados, el mundo sigue en marcha mientras la entrada del héroe se desactiva |
| Tab | Solo en la demo en red: alternar la cámara por otros jugadores de tu nivel y volver a tu héroe (los controles están desactivados mientras observas a otro jugador; la cámara vuelve a tu héroe cuando el jugador observado sale de tu nivel) |
| F3 | Solo en la demo en red: mostrar u ocultar el panel de depuración de red (tiempo de ida y vuelta, pérdidas, tráfico, réplicas, predicciones y órdenes; un host también lista sus jugadores). `--net-debug` en la línea de comandos lo muestra desde el inicio |

## Clic o mantener

Una pulsación de Clic izq. se clasifica como clic o como pulsación mantenida tras 0,2 s (`hold_delay`):

- **Clic izq. (soltado antes de 0,2 s):** el héroe corre por una ruta de navegación hasta el punto del suelo
  muestreado al pulsar, aunque el ratón se haya movido antes de soltar, y allí aparece un marcador de clic. El
  movimiento comienza al soltar. El marcador se desvanece al llegar o cuando una pulsación mantenida o teclas de
  movimiento cancelan la ruta.
- **Mantener Clic izq. (mantenido más allá de 0,2 s):** el héroe sigue al cursor de inmediato sin girar hacia el punto
  de la pulsación inicial.

Durante la ventana de 0,2 s, el héroe mantiene su movimiento actual, el cursor permanece en su sitio y cualquier
seguimiento de cámara activo continúa sin interrupciones.

Elige cómo dirige al héroe mantener Clic izq. en **Configuración (F10) → Controles → Clic izq. mantenido**:

- **Directo al cursor** (predeterminado): dirección directa sin búsqueda de rutas. El héroe se desliza junto a los
  obstáculos, sube rampas hacia el cursor y frena suavemente al soltar.
- **Al punto por una ruta**: sigue una ruta de navegación hasta el punto bajo el cursor. Cerca de cambios de altura
  (como una rampa o el borde de una plataforma), la ruta puede saltar entre caminos alternativos. Al soltar, el héroe
  termina de correr hasta el último punto muestreado.

Mientras se mantiene Clic izq. y la cámara gira —ya sea por seguimiento automático o al mirar alrededor con Clic der.—,
el cursor se desplaza con el mundo para permanecer sobre el mismo punto del suelo y que el héroe conserve su rumbo
(**Configuración (F10) → Cámara → El cursor mantiene la mira al girar la cámara**).

## Ambos botones: qué ocurre en cada caso

Clic der. siempre orbita la cámara. Que también dirija al héroe depende del orden de pulsación. Con los ajustes
predeterminados:

| Secuencia de entrada | Héroe | Cámara |
|---|---|---|
| Mantener Clic izq. | Se dirige directamente hacia el cursor | Mantiene su ángulo actual (el seguimiento de cámara está desactivado por defecto) |
| …y luego mantener Clic der. y mover el ratón | Conserva su rumbo actual (mirar alrededor no dirige; WASD no hacen nada) | Orbita alrededor del héroe |
| …y luego soltar Clic der. manteniendo Clic izq. | Sigue corriendo; el cursor oculto permanece en su punto de mira y mover el ratón retoma la dirección | Se queda donde la dejaste |
| …o soltar Clic izq. primero | Frena suavemente; el cursor reaparece sobre su punto de mira una vez sueltes Clic der. | Sigue orbitando hasta soltar Clic der. |
| Mantener Clic der. y luego Clic izq. (o ambos en 0,2 s) | Corre hacia donde mira la cámara y gira con ella; A y D desvían en diagonal hacia delante | Orbita con el ratón |
| …y luego soltar Clic der. manteniendo Clic izq. | Mantiene el rumbo de la cámara hasta que se mueve el ratón; entonces el cursor toma el mando desde 4 m por delante del héroe | Se queda donde la dejaste |
| …y pulsar Clic der. otra vez antes de mover el ratón | Retoma la carrera en la dirección de la cámara. Una vez se ha movido el ratón y dirige el cursor, pulsar Clic der. mira alrededor en su lugar | Orbita con el ratón |
| Soltar Clic izq. | Frena suavemente en unos 0,25 s. Si Clic der. y W están pulsados, Clic der. + WASD toma el mando de inmediato | — |
| Soltar ambos botones en cualquier orden (sin mover el ratón entre medias) | Se detiene siguiendo su rumbo actual sin girar hacia el cursor | — |
| Clic izq. y luego mantener Clic der. | Sigue corriendo hacia el destino marcado con clic | Orbita alrededor del héroe |
| Clic der. + WASD | Se mueve según la cámara, girando para mirar hacia la dirección de movimiento | Orbita con el ratón |

Para pasar de mirar alrededor a correr en la dirección de la cámara sin detenerte, suelta y vuelve a pulsar
Clic izq. mientras sigues manteniendo Clic der.

### Qué cambia cada ajuste

Todas las opciones siguientes están en **Configuración (F10)** dentro de la pestaña indicada entre paréntesis:

- **Clic der. al correr con Clic izq. solo gira la cámara** (**Controles**), desactivado: Clic izq. + Clic der. dirige
  según la vista de la cámara sin importar el orden de pulsación. Pulsar Clic der. durante la dirección con el cursor
  gira al héroe de inmediato para alinearse con la cámara.
- **El cursor mantiene la mira al girar la cámara** (**Cámara**), desactivado: al mirar alrededor o durante el
  seguimiento automático de la cámara, el cursor queda fijo en pantalla, curvando la carrera del héroe junto con la
  rotación de la cámara.
- **Clic izq. mantenido → Al punto por una ruta** (**Controles**): al mirar alrededor —y después hasta que el ratón se
  mueva—, el objetivo permanece fijo respecto al héroe en lugar de volver a lanzar un raycast bajo el cursor desde el
  nuevo ángulo (lo que podría golpear una rampa o plataforma). Soltar Clic izq. deja que el héroe termine de correr
  hasta el último punto objetivo.
- **Ocultar cursor al correr con Clic izq. mantenido** (**Controles**), desactivado: tras mirar alrededor, el cursor
  visible salta a la posición en pantalla de su punto de mira en el mundo después de la rotación de la cámara.
- **Girar la cámara siguiendo la carrera**, **Alinear la inclinación vertical (pitch) al correr** (**Alinear inclinación
  de cámara al correr** en la interfaz) y **Alinear altura de cámara al correr** (**Cámara**): la cámara se alinea
  suavemente detrás de la dirección con cursor o las carreras por clic, pausándose mientras se mantiene Clic der. Tras
  una órbita manual con Clic der. (incluido mirar alrededor), el ángulo elegido se conserva hasta que el héroe se
  detiene o inicias una nueva orden de movimiento con Clic izq. (un clic a un punto nuevo o una nueva pulsación
  mantenida). Las carreras con Clic der. + WASD nunca tienen seguimiento porque Clic der. está pulsado.
- **Clic der. + WASD** y **Clic izq. + Clic der. + A/D** (**Controles**): elige cómo se comportan las teclas de
  movimiento (ver la siguiente sección).

## Teclas con Clic der.

WASD funcionan solo mientras se mantiene Clic der.; sin Clic der. no tienen efecto. Configura **Clic der. + WASD**
y **Clic izq. + Clic der. + A/D** de forma independiente en **Configuración (F10) → Controles**, cada uno
con **Desactivado** y dos modos de movimiento:

| Entrada | Lateral | Giro / Diagonal (predeterminado) |
|---|---|---|
| Clic der. + W | Hacia delante según la vista de la cámara | Hacia delante según la vista de la cámara |
| Clic der. + A / D | Hacia los lados, mirando hacia el frente de la cámara | Gira a la izquierda / derecha y se mueve hacia allí |
| Clic der. + S | Hacia atrás, mirando hacia el frente de la cámara (más lento) | Da media vuelta y corre hacia la cámara |
| Dos teclas (W + A, S + D, etc.) | En diagonal, mirando hacia el frente de la cámara | En diagonal, mirando hacia la dirección de movimiento |
| Clic izq. + Clic der. + A / D | En diagonal hacia delante, mirando hacia el frente de la cámara | En diagonal hacia delante, mirando hacia la dirección de movimiento |

El movimiento diagonal corre a velocidad completa. El retroceso recto es un 30% más lento por defecto (3,85 m/s en vez
de 5,5 m/s; **Configuración (F10) → Controles → Retroceso (S) más lento en**). El retroceso en diagonal reduce la
velocidad de forma proporcional (S + D en modo **Lateral** es un 21% más lento), mientras que el desplazamiento
estrictamente lateral no tiene penalización. Como el modo **Giro** mira hacia la dirección de desplazamiento, la
ralentización al retroceder solo se aplica en modo **Lateral**.

Tras detenerse, el héroe conserva su orientación hasta que un Clic izq. o mantener Clic izq. lo gire en la siguiente
carrera.

Establecer cualquiera de los dos modos de teclas en **Desactivado** también oculta su línea de la ayuda de controles.
Para las transiciones entre botones y teclas, consulta
[Ambos botones: qué ocurre en cada caso](#ambos-botones-qué-ocurre-en-cada-caso).

WASD están asignadas a posiciones físicas de tecla de un teclado QWERTY de EE. UU., mientras que las etiquetas del HUD
muestran tu distribución de teclado activa (por ejemplo, ZQSD en AZERTY). Edita las asignaciones en **Project → Project
Settings → Input Map** (Proyecto → Configuración del Proyecto → Mapa de Entrada); la demo no incluye un menú de
reasignación de teclas en partida.

## Cámara

- **Órbita:** mantén Clic der. y mueve el ratón. El movimiento vertical del ratón también ajusta el pitch si está
  activado **Configuración (F10) → Cámara → Clic der. inclina la cámara arriba/abajo** (desactivado por defecto).
- **Zoom:** gira la rueda del ratón arriba o abajo para cambiar juntos la distancia y el pitch. Por debajo del punto
  medio, el pitch se nivela rápidamente para que puedas ver más lejos por delante.
- **Seguimiento** (desactivado por defecto): activa **Girar la cámara siguiendo la carrera**, **Alinear inclinación de
  cámara al correr** y **Alinear altura de cámara al correr** en **Configuración (F10) → Cámara**. El seguimiento se
  pausa mientras se mantiene Clic der.; un Clic izq. no lo interrumpe. Tras una órbita manual con Clic der. (incluido
  mirar alrededor), la cámara mantiene el ángulo elegido hasta que el héroe se detiene o das una nueva orden de
  movimiento con Clic izq., así nunca vuelve bruscamente al frenar o terminar una ruta por clic. Las carreras con
  Clic der. + WASD nunca tienen seguimiento.
- **Obstáculos:** el brazo de cámara se detiene ante paredes, montañas y techos detrás de la cámara, y opcionalmente
  puede acercarse cuando un obstáculo oculta al héroe. Detrás de los obstáculos, el héroe se dibuja como una silueta
  contorneada.

Detalles: [Cámara](systems/camera.md).

## Avisos de acción y plataformas de teletransporte

Las plataformas de teletransporte y los objetos utilizables comparten un único aviso de acción en la parte inferior de
la pantalla. Cuando varias áreas de activación se superponen, se muestra la de mayor prioridad y, entre iguales, la más
cercana; salir de ella muestra la siguiente. Pulsar E o hacer Clic izq. en el aviso confirma únicamente la acción
mostrada. Cerca del punto de aparición del prado, la palanca muestra "Accionar la palanca": úsala una vez para encender
el brasero y otra vez para apagarlo.

Una plataforma de teletransporte brillante junto al Círculo Antiguo viaja a Isla Solitaria, y una plataforma equivalente
en la isla regresa a Valle Verde. Al pisar una plataforma aparece "E Teletransporte: …"; al salir se oculta. Pulsa E
(funciona incluso con Shift mantenido tras llegar esprintando a la plataforma) o haz Clic izq. en el aviso: el héroe
se disuelve en luz empezando por los pies, después la pantalla de carga cubre la transición y el héroe llega entero
junto a la plataforma de destino con la cámara detrás y los controles restaurados. Mantener Clic izq. a través de la
transición se ignora hasta volver a pulsar; mantener Clic der. + WASD o Shift se reanuda de inmediato. Detalles:
[Niveles](systems/levels.md).

## Esprint y salto

- **Esprint (sprint):** corre 1,5× más rápido mientras se mantiene Shift y el héroe está en movimiento. Con la fatiga
  activada, una barra de resistencia llena dura 5 s; al agotarse, el héroe vuelve a velocidad normal hasta que la
  resistencia se recupera al 30%, y entonces reanuda el esprint automáticamente si Shift sigue pulsado. Quedarse quieto
  con Shift pulsado no consume resistencia. En modo alternar (**Configuración (F10) → Personaje → Sprint (Shift)**),
  pulsar Shift activa o desactiva el esprint, y el agotamiento lo desactiva.
- **Salto:** pulsa Space para saltar 1 m de altura. El búfer de salto dispara una pulsación hecha justo antes de
  aterrizar, y el margen tras dejar un borde (coyote time) permite saltar brevemente tras salir de un borde. La
  protección de bordes nunca bloquea un salto deliberado desde un borde.

Detalles: [Locomoción](systems/locomotion.md).

---

*Esta página corresponde a Iso & Orbit 2.0.1.*

<!-- translation of docs/en/index.md @ fff900dea8ad -->
# Documentación

[English](../en/index.md) · **Español** · [日本語](../ja/index.md) · [Português (Brasil)](../pt_BR/index.md) · [Русский](../ru/index.md) · [Türkçe](../tr/index.md) · [简体中文](../zh_CN/index.md)

> Esta es una traducción del [original en inglés](../en/index.md). Si hay diferencias, la versión en inglés es la
> correcta.

Iso & Orbit ofrece un controlador de personaje con movimiento por clic y una cámara orbital para RPG isométricos y
cenitales. Incluye una demo de tres niveles para jugar en solitario o en red. El framework se ha probado en Godot
4.7.2 y 4.8. Empieza por el [README](../../README.es.md) para obtener una visión general.

La documentación en inglés se mantiene primero y sirve como referencia para las traducciones, que pueden ir por detrás.

## Primera integración funcional

1. [Ejecuta la demo](getting-started.md) para probar los controles predeterminados y los niveles de demostración.
2. [Transfiere el héroe de la demo](integration.md#transferir-el-héroe-de-la-demo-a-tu-proyecto) a un nivel de prueba
   mínimo en tu proyecto. Completa la copia de archivos, el **Input Map** (Mapa de Entrada) y los pasos de la malla de
   navegación antes de personalizar el personaje.
3. [Elige una configuración](configurations.md): órbita manual, movimiento con ratón guiado por rutas o exploración con
   seguimiento de cámara.
4. Usa las referencias de [Locomoción](systems/locomotion.md), [Entrada](systems/input.md) y [Cámara](systems/camera.md)
   para ajustar propiedades individuales, y [Personajes](systems/characters.md) para sustituir el modelo o conectar
   efectos visuales.

## Menú de documentación

Elige un tema a continuación. Las guías de instalación de los addons independientes aparecen después de las referencias
de sistemas.

### Inicio

- [Primeros pasos](getting-started.md): requisitos, apertura y ejecución de la demo (un jugador y en red), y ejecución
  de la suite de pruebas.
- [Controles](controls.md): referencia completa de ratón y teclado, Clic izq. frente a mantener Clic izq., modos
  Clic der. + WASD, controles de cámara y avisos de acción.
- [Configuración](settings.md): cada opción de la ventana **Configuración (F10)** dentro del juego, su clave guardada,
  su valor predeterminado y la propiedad de nodo que controla.
- [Configuraciones](configurations.md): cómo interactúan los valores predeterminados de script, las anulaciones de
  escena y la configuración guardada, rutas exactas de nodos y tres configuraciones listas para usar.
- [Edición de escenas en el editor](editor_authoring.md): referencias de nodos, advertencias de configuración, vista
  previa de cámara en el editor, objetos sólidos redimensionables, rutas de patrulla y comprobaciones del lado del
  editor.

### Código

- [Migración de 1.3.0 a 2.0.0](migration-2.0.md): añadir `NavigationMoverDrive`, actualizar escenas y código copiados y
  adoptar nuevas API de 2.0.0.
- [Arquitectura](architecture.md): jerarquía de escenas, flujo de datos en un tick de física, límites de paquetes y
  justificación del diseño.
- [Uso en tu proyecto](integration.md): tabla de dependencias de addons, cámara independiente, cuerpo listo para usar,
  transferencia completa del héroe, cuerpos propios y PNJ.
- [Preparación del proyecto](project-setup.md): capas de física, acciones de **Input Map** (Mapa de Entrada), grupos de
  nodos, autoloads y ajustes en **Project Settings** (Configuración del Proyecto) esperados por los componentes.

### Sistemas

- [Locomoción](systems/locomotion.md): `LocomotionSettings`, `GroundMotion`, `NavigationMover`, `PatrolController`,
  `CharacterDrive`, `GroundCharacter`, señales y consultas de estado (incluidas superficies del suelo y
  `CharacterMonitor`), escaleras, pendientes, salto, `FallSettings`, resistencia, `LedgeGuard` y repeticiones/réplicas
  de red.
- [Cámara](systems/camera.md): `OrbitCameraRig` (órbita con Clic der., curva de zoom con rueda del ratón, seguimiento
  automático) y `CameraArm` (colisión, acercamiento por oclusión, desvanecimiento de cerca).
- [Entrada](systems/input.md): `PointClickMoveInput` (clic/mantener Clic izq., mirar alrededor con Clic der.,
  Clic der. + WASD, gestión del cursor) y `CharacterActionInput`.
- [Personajes](systems/characters.md): modelos y equipo independientes, diez aspectos del héroe (`CharacterAppearance`),
  `HandSway`, `CharacterHover` y `OccludedSilhouette`.
- [Audio](systems/audio.md): `CharacterSounds` y recursos de audio sintetizados.
- [Interfaz de usuario](systems/ui.md): pila de ventanas `UiRoot`, ventana de configuración, widgets de HUD, variantes
  de tema y traducciones.
- [Mundo y navegación](systems/world-and-navigation.md): niveles de demo, lugares y PNJ, materiales de superficie y
  texturas horneadas, la montaña y horneado de la malla de navegación.
- [Niveles](systems/levels.md): contenedor del juego, `LevelHost`, `LoadingScreen`, `LevelPortal`, `SpawnPoint`,
  `PlayableHero` e Isla Solitaria.

### Guías de instalación de los addons

- [Componentes de movimiento por clic](../../addons/iso_orbit/click_to_move/README.es.md)
- [Personaje terrestre](../../addons/iso_orbit/ground_character/README.es.md)
- [Movimiento por clic → personaje
  terrestre](../../addons/iso_orbit/adapter_click_to_move_to_ground_character/README.es.md)
- [Objetos interactuables](../../addons/iso_orbit/interactables/README.es.md)
- [Movimiento por clic → objetos
  interactuables](../../addons/iso_orbit/adapter_click_to_move_to_interactables/README.es.md)
- [Cursores](../../addons/iso_orbit/cursors/README.es.md)
- [Juego en red](../../addons/iso_orbit/network/README.es.md)
- [Personaje terrestre → red](../../addons/iso_orbit/adapter_ground_character_to_network/README.es.md)
- [Niveles → red](../../addons/iso_orbit/adapter_levels_to_network/README.es.md)
- [Cámara orbital](../../addons/iso_orbit/orbit_camera/README.es.md)
- [Silueta tras obstáculos](../../addons/iso_orbit/occluded_silhouette/README.es.md)
- [Puntos de interés](../../addons/iso_orbit/points_of_interest/README.es.md)
- [Pantallas de interfaz](../../addons/iso_orbit/ui_screens/README.es.md)
- [Paneles de depuración](../../addons/iso_orbit/debug_panels/README.es.md)
- [Transiciones entre niveles](../../addons/iso_orbit/levels/README.es.md)

### Mantenimiento

- [Pruebas](testing.md): ejecución de la suite de pruebas headless, cobertura por suite y escritura de nuevas
  comprobaciones.
- [Problemas conocidos](known-issues.md): limitaciones actuales, peculiaridades del motor y soluciones alternativas.
- [Glosario](glossary.md): términos canónicos usados en el código y la documentación.
- [Hoja de ruta](roadmap.md): trabajo futuro planificado.

---

*Esta página corresponde a Iso & Orbit 2.0.0.*

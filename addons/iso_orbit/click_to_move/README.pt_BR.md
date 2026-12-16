<!-- translation of addons/iso_orbit/click_to_move/README.md @ 25ab93bf29e4 -->
# Click to Move (Clicar para mover)

[← Índice da documentação (repositório da demo)](../../../docs/pt_BR/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · **Português (Brasil)** · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Esta é uma tradução do [original em inglês](README.md). Onde houver diferenças, a versão em inglês é a correta.

Locomoção por clicar para mover em jogos isométricos e de visão de cima: clique com BEM no chão para seguir um caminho
de navegação e parar em sua extremidade alcançável sem ultrapassá-la; segurar BEM faz o personagem seguir o cursor.
Oferece aceleração e frenagem constantes, taxa de giro limitada, giro instantâneo a partir da parada, movimento com
BDM + WASD relativo à câmera e olhar em volta com BDM enquanto segura BEM sem perder o rumo.

Parte do Iso & Orbit. Testado no Godot 4.7.2 e 4.8. Licença MIT (veja `LICENSE`).

## Conteúdo

| Arquivo | Classe | Responsabilidade |
|---|---|---|
| `locomotion_settings.gd` | `LocomotionSettings` (`Resource`) | Velocidade base, aceleração, frenagem, taxa de giro, multiplicadores de corrida rápida (sprint) e de recuo |
| `ground_motion.gd` | `GroundMotion` (`RefCounted`) | Cinemática sem nós: direção desejada e distância restante → velocidade horizontal |
| `navigation_mover.gd` | `NavigationMover` (`Node`) | `move_to()`, `steer()`, `stop()`, `halt()`, `face()`, `get_distance_left()`; retorna velocidade sem mover o corpo. Emite `command_given` e suporta `apply_command()`, `capture_state()` e `restore_state()` para replays ou rede |
| `mover_state.gd` | `MoverState` (`RefCounted`) | Instantâneo do controlador de deslocamento mutável por tick, caminho incluído; serialização binária com ou sem o caminho |
| `point_click_move_input.gd` | `PointClickMoveInput` (`Node`) | BEM, BDM e BDM + WASD → comandos para o controlador de deslocamento; emite `hold_started`, `hold_ended` (todo `hold_started` recebe seu `hold_ended`), `hold_steer_changed`, `destination_picked`, `run_requested`; expõe `is_holding()`, `get_hold_steer()` (o que conduz um segurar: o cursor, a câmera ou olhar em volta) e `cancel()`; `click_filter` permite que outro nó fique primeiro com um pressionamento de BEM |
| `click_marker.gd`, `click_marker.tscn` | `ClickMarker` (`Node3D`) | Anel de destino no chão (`show_at(point, normal = Vector3.UP)` suporta alinhamento à inclinação) |
| `navigation_path_view.gd` | `NavigationPathView` (`Node3D`) | Linha de depuração opcional que visualiza o caminho de navegação restante |
| `patrol_controller.gd` | `PatrolController` (`Node`) | Conduz um personagem ao longo de um `Path3D` do nível com `waypoint_wait`, `cycle_wait`, detecção frontal de bloqueadores (`state_changed`, `get_blocker()`, `blocked_long_enough`) |

Independente — não requer nenhum outro addon. Para um corpo pronto com gravidade, pulo, escadas, corrida rápida e
proteção contra bordas, adicione `addons/iso_orbit/ground_character/` e
`addons/iso_orbit/adapter_click_to_move_to_ground_character/` (`NavigationMoverDrive`).

## Configuração

1. Copie esta pasta para `res://addons/iso_orbit/click_to_move/`.
2. Gere uma `NavigationMesh` para o seu nível: selecione `NavigationRegion3D` no painel **Scene** (Cena), ajuste
   **Agents → Radius** e **Max Climb** ao seu personagem e clique em **Bake NavigationMesh** (Gerar NavigationMesh) na
   **barra de ferramentas da viewport 3D**. Sem malha ou em caminho vazio, o controlador de deslocamento recua para
   movimento em linha reta; um caminho parcial para no ponto alcançável mais próximo. O corpo ainda precisa do próprio
   colisor físico e da geometria de chão.
3. Adicione `NavigationMover` como filho direto do corpo do personagem. Chame `compute_velocity(delta)` uma vez por
   tick de física antes de `move_and_slide()`:

   ```gdscript
   extends CharacterBody3D

   @onready var mover: NavigationMover = $NavigationMover


   func _physics_process(delta: float) -> void:
   	var planar := mover.compute_velocity(delta)
   	velocity.x = planar.x
   	velocity.z = planar.z
   	if not is_on_floor():
   		velocity += get_gravity() * delta
   	move_and_slide()
   ```

   Atribua um recurso `LocomotionSettings` a `NavigationMover.settings` (ou deixe vazio para usar os padrões do script).
   Clique em **Make Unique** (Tornar Único) no **Inspector** (Inspetor) quando cada personagem precisar de ajuste
   independente; editar campos afeta todos os personagens que compartilham esse recurso, enquanto reatribuir
   `mover.settings` aplica-se imediatamente a um único personagem.
4. Para controles do jogador, adicione um `Node` com `point_click_move_input.gd` em qualquer lugar da cena e atribua
   `mover` e `camera` no **Inspector** (Inspetor). Em **Project → Project Settings → Input Map** (Projeto →
   Configurações do Projeto → Mapa de Entrada), adicione `move_to_cursor` (BEM), `camera_rotate` (BDM) e
   `move_forward`, `move_back`, `move_left`, `move_right` (WASD, teclas físicas); ações ausentes registram um erro na
   inicialização e permanecem inativas. Os raios de BEM usam `ground_mask` (camada 1 por padrão) — mantenha personagens
   e limites invisíveis fora dessa máscara. Com `addons/iso_orbit/orbit_camera/`, conecte `run_requested` a
   `OrbitCameraRig.end_follow_wait()` (não conecte `hold_pending_changed` a `set_follow_paused()`).
   `look_around_while_held` pressupõe que `camera_steer_action` coincide com `OrbitCameraRig.rotate_action`
   (`camera_rotate`).
5. Para IA, comande `NavigationMover` diretamente via `move_to(point)`, `steer(direction)` e `stop()`, ouvindo
   `arrived` e consultando `get_distance_left()`.
6. Para patrulhas, adicione um `Node` com `patrol_controller.gd` sob o corpo ao lado de `NavigationMover`, desenhe um
   `Path3D` no nível por espaço transitável e atribua-o a `route`. Conecte-se a `state_changed(state, previous)` e
   `blocked_long_enough(blocker)`, ou consulte `get_blocker()`. Para detectar personagens bloqueadores, inclua a camada
   física deles na `collision_mask` do corpo em patrulha.

Para o guia de transferência do herói já montado, veja `docs/pt_BR/integration.md`; para detalhes dos modos de entrada
e comportamento do cursor, veja `docs/pt_BR/systems/input.md`.

## Verificações e escopo

No repositório da demo, execute `tests/run_checks.gd -- movement input patrol drive` (comando em
`docs/pt_BR/testing.md`). Essas suítes verificam chegada ao destino, `get_distance_left()`, aceleração, ordem de
pressionamento de BEM/BDM, `hold_ended`/`is_holding()`, `get_hold_steer()`/`hold_steer_changed` para cada tipo de
segurar, `ClickMarker` alinhado à inclinação, condução relativa à câmera, estados e bloqueadores de patrulha, início
adiado de patrulha, reconstruções após desconexão do controlador de deslocamento e `NavigationMoverDrive`.

`NavigationMover` calcula apenas a velocidade horizontal — colisão e gravidade pertencem ao corpo. Ele obtém seu mapa
de navegação do mundo do corpo pai. `ground_mask` (camadas de raycast físico) e `navigation_layers` (regiões
transitáveis) são máscaras independentes. Em um caminho parcial, `arrived` significa que a parte alcançável terminou,
não que o ponto solicitado foi alcançado.

## Documentação

No repositório da demo: `docs/pt_BR/integration.md`, `docs/pt_BR/systems/locomotion.md` e `docs/pt_BR/systems/input.md`.

---

*Esta página corresponde ao Iso & Orbit 2.0.1.*

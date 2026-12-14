<!-- translation of docs/en/architecture.md @ 0b0e441a349c -->
# Arquitetura

> Esta é uma tradução do [original em inglês](../en/architecture.md).
> Onde houver diferenças, a versão em inglês é a correta.

[← Índice da documentação](index.md)

A cena persistente da demo é `gdscript/main.tscn`, que reúne o nível ativo, o herói jogável e a interface. A cena
principal do projeto (`gdscript/boot.tscn`) executa esse jogo em uma sessão solo local quando `gdscript/network/` e o
addon `network` estão presentes, e recorre diretamente a `gdscript/main.tscn` caso contrário. Cada responsabilidade vive
em seu próprio nó lendo propriedades exportadas, expondo métodos e sinais tipados e conectando-se aos vizinhos por
referências no **Inspector** (Inspetor) e conexões de sinais. Apenas algumas buscas configuráveis usam grupos ou nomes:
`DiscoveryToast` e `main.gd` descobrem nós `PointOfInterest` por grupo, `LevelHost` descobre nós `LevelPortal` e
`SpawnPoint` por grupo, `PointOfInterest` e `LevelPortal` filtram pelo grupo `player` (`player_group`,
`traveller_group`), `CharacterAppearance` localiza modelos e mãos por nomes exportados, e `CharacterSounds` usa o nó-pai
como alternativa quando `character` está vazio.

## A cena principal

```
Main (Node3D, main.gd)          estrutura do jogo conectando níveis, herói e UI
├── Levels                      LevelHost: nível ativo trocado atrás da LoadingScreen (initial_level = World)
│   └── World                   shared/world/levels/world/world.tscn: WorldLighting, malha de navegação, locais, NPCs, plataforma
├── Hero                        gdscript/player/playable_hero.tscn: PlayableHero
│   ├── Character               gdscript/player/player.tscn: GroundCharacter (grupo "player")
│   │   ├── CollisionShape3D    cápsula (raio 0,35 m, altura 1,8 m)
│   │   ├── Visual              girado para a orientação do movimento
│   │   │   └── Hover           CharacterHover: modo visual de flutuação (desligado por padrão)
│   │   │       └── Model       aparência ativa do herói; RightHand segura o cajado
│   │   ├── Silhouette          OccludedSilhouette: silhueta atrás de obstáculos
│   │   ├── Appearance          CharacterAppearance: trocador de Visual/Hover/Model em execução
│   │   ├── RightHandSway       HandSway: balanço de passada e inércia em RightHand
│   │   ├── NavigationMover     caminhos e matemática de velocidade horizontal
│   │   ├── Drive               NavigationMoverDrive: adaptador CharacterDrive sobre NavigationMover
│   │   ├── LedgeGuard          proteção contra quedas e deslizamento na borda
│   │   ├── Stamina             reserva de fôlego da corrida rápida
│   │   └── Sounds              CharacterSounds + cinco nós AudioStreamPlayer3D
│   ├── PlayerInput             PointClickMoveInput: BEM, BDM e BDM + WASD → Character/NavigationMover
│   ├── PlayerActionInput       CharacterActionInput: Shift e Space → Character
│   ├── CameraRig               OrbitCameraRig: acompanha Character, órbita com BDM, zoom na roda do mouse, deslocamento
│   │   └── CameraArm           CameraArm: colisão com obstáculos, aproximação opcional, transparência de perto
│   │       └── Camera3D
│   ├── ClickMarker             anel no chão alinhado à inclinação no destino clicado
│   └── PathView                NavigationPathView: linha opcional de caminho de depuração (oculta por padrão)
├── Hud                         DiscoveryToast, StaminaBar, ActionPrompt, Subtitles
├── DebugPanels                 DebugPanelDock: Controls (a dica de controles e a velocidade), FpsCounter, CharacterState,
│                               InteractablesState, os painéis de um jogo em rede; permanece na tela enquanto o
│                               nível muda
├── ControlsHint                DemoControlsHint: as linhas da dica de controles e a linha de velocidade
├── SettingsApplier             autoload Settings → propriedades do herói/câmera/HUD (apenas demo)
├── UiRoot                      DemoUiRoot (um UiRoot): pilha de janelas com pausa; janela de Configurações em F10
│   └── UpdateChecker           verificador opcional de versões (apenas demo)
├── LoadingScreen               LoadingScreen: sobreposição de transição em tela cheia
└── ImageSettings               DemoImageSettings: configurações de imagem → iluminação do nível ativo (apenas demo)
```

`player.tscn` contém apenas o corpo do personagem e componentes de apresentação; os nós de entrada do jogador vivem em
`playable_hero.tscn` para que IA, cenas de corte ou camadas de rede possam conduzir a mesma cena de personagem. `Hero`
fica ao lado de `Levels` em vez de dentro de algum nível, então uma troca de nível o deixa no lugar (veja
[Níveis](systems/levels.md)).

## Fluxo de dados

```
BEM, BDM, WASD ──► PointClickMoveInput ──move_to(point)────► NavigationMover ──► GroundMotion
                                       ──steer(direction)──► (caminho ou          (aceleração, frenagem,
                                       ──stop()────────────►  direção)             giro: matemática pura)
                                                                   ▲
                                                                   │ compute_velocity(delta) via NavigationMoverDrive
Shift, Space ───► CharacterActionInput ──sprint_requested──► GroundCharacter ──► LedgeGuard.constrain()
                                       ──jump()────────────►  (CharacterBody3D)  ──► move_and_slide()
                                                                       │
        sinais: state_changed, stepped, jumped, left_floor, touched_floor, landed, sprint_changed, stair_taken,
                teleported (mais LedgeGuard.constraining_changed)
                                                                       ▼
                       CharacterSounds, HandSway, CharacterHover, CharacterMonitor, HUD, animações

BMM ou C + BEM, BDM, roda do mouse ──► OrbitCameraRig ──► CameraArm ──► Camera3D
                       (acompanha transform interpolado do alvo, órbita, zoom, acompanhamento opcional)

LevelPortal ──traveller_entered──► LevelHost ──portal_entered──► main.gd ──► ActionPrompt
     ▲                                  │                                       │ E ou clique com BEM
     └───────────── travel() ───────────┼─────────── main.gd ◄── confirmed ─────┘
                                        ▼
    change_level(): pausa, LoadingScreen, carga em thread, troca ──level_loaded──► main.gd ──► PlayableHero.place_at()
```

A entrada nunca toca o corpo diretamente — ela envia comandos ao `NavigationMover`. O controlador de deslocamento nunca
move o corpo — ele devolve a velocidade horizontal por meio de `CharacterDrive`. `GroundCharacter` conhece apenas sua
`CharacterDrive` (não `NavigationMover`), e `OrbitCameraRig` e `PointClickMoveInput` não têm dependência direta entre
si.

`OrbitCameraRig` controla a captura do mouse e o deslocamento. Ao iniciar o gesto, `PlayableHero` recebe
`pan_gesture_changed`, cancela o clique pendente, remove o destaque e pede a `CursorController` que exiba o cursor
onde o botão foi pressionado. A cena principal define `cursor_controller_path` e usa `pan_changed` para atualizar o
botão de centralização. Os dois módulos funcionam de forma independente.

## Um tick de física

1. `PatrolController` executa primeiro (`process_physics_priority = -2`) para que os comandos de patrulha do NPC se
   apliquem no mesmo tick.
2. `CharacterActionInput` executa em seguida (`process_physics_priority = -1`), encaminhando `sprint_requested` e
   `jump()` para `GroundCharacter` sem um tick extra de atraso.
3. `GroundCharacter.simulate(delta)` (chamado de `_physics_process()` no modo `AUTOMATIC`):
   1. Avalia a elegibilidade para corrida rápida (sprint) (solicitada, permitida, em movimento, não exausto) e drena
      `Stamina`.
   2. Chama `drive.compute_velocity(delta)` (`NavigationMoverDrive` → `NavigationMover`) para obter a velocidade
      horizontal X/Z.
   3. Executa qualquer pulo no buffer se estiver no chão ou dentro da margem após sair de uma borda (coyote time).
   4. Aplica gravidade no ar (`gravity_scale` na subida; `get_fall_settings()` ativo na descida).
   5. Executa `LedgeGuard.constrain()`, salvo ao pular, e calcula `get_local_acceleration()` a partir da velocidade
      conduzida.
   6. Executa `move_and_slide()` com subida de degrau antes e descida de degrau depois (`max_step_height`).
   7. Emite `left_floor`, `touched_floor`, `landed`, `stair_taken` e `stepped`, gira `Visual` para `drive.get_facing()`
      e emite `state_changed` se o estado tiver mudado.
   8. Avança as entradas registradas de `CharacterTickComponent` (incluindo elevação e acomodação de `CharacterHover`)
      para que replays de rollback permaneçam determinísticos.
4. `HandSway` e `CharacterHover` executam depois do corpo (`process_physics_priority = 1`), atualizando deslocamentos
   visuais e molas a partir do novo estado do corpo.

Em `SimulationMode.MANUAL`, um sistema externo de replay ou predição em rede chama `simulate(delta)` diretamente (uma
vez por tick, ou várias vezes em um mesmo tick durante rollback). Em `SimulationMode.REPLICA`, código externo fornece
instantâneos por `show_state()`.

`PointClickMoveInput._physics_process()` resolve a prioridade dos comandos em um só lugar (segurar BEM ativo primeiro,
senão BDM + WASD) e emite `move_to()`, `steer()` ou `stop()` para `NavigationMover`.

A cada quadro renderizado (`_process()`), `OrbitCameraRig` (`process_priority = 0`) posiciona-se na transformação
interpolada do alvo e atualiza `CameraArm`, seguido por `PointClickMoveInput` (`process_priority = 1`), que ajusta o
ponto de mira do cursor oculto depois que a câmera se estabiliza.

## Componentes

Os pacotes reutilizáveis ficam em `addons/iso_orbit/`, uma pasta independente por addon; cada script usa o formato
snake_case de seu `class_name` (por exemplo, `OrbitCameraRig` → `addons/iso_orbit/orbit_camera/orbit_camera_rig.gd`).

| Addon | Classe | Responsabilidade |
|---|---|---|
| `orbit_camera` | `OrbitCameraRig` (`Node3D`) | Acompanha qualquer alvo `Node3D`, órbita com BDM (`rotating_changed`), zoom com a roda do mouse, acompanhamento suave opcional, deslocamento (`pan_gesture_changed`) |
| | `CameraArm` (`Node3D`) | Posiciona `Camera3D`, evita penetração em geometria, aproximação sob oclusão opcional, transparência gradual de perto (`get_fade()`) |
| `click_to_move` | `LocomotionSettings` (`Resource`) | Velocidade, aceleração, frenagem, taxa de giro, multiplicadores de corrida rápida e recuo (compartilhável entre personagens) |
| | `GroundMotion` (`RefCounted`) | Cinemática sem nós: direção e distância restante → velocidade horizontal |
| | `NavigationMover` (`Node`) | Busca de caminho (`move_to()`, `get_distance_left()`), condução direta (`steer()`), frenagem (`stop()`/`halt()`); nunca move o corpo |
| | `MoverState` (`RefCounted`) | Instantâneo do controlador de deslocamento mutável por tick, incluindo o caminho, para replays e rede |
| | `PointClickMoveInput` (`Node`) | BEM, BDM e BDM + WASD → comandos do controlador; ocultação do cursor, acompanhamento da mira, `hold_started`/`hold_ended`/`is_holding()`, `get_hold_steer()`/`hold_steer_changed` |
| | `ClickMarker` (`Node3D`) | Anel no chão (`click_marker.tscn`) com suporte a alinhamento à inclinação (`show_at(point, normal)`) |
| | `NavigationPathView` (`Node3D`) | Renderiza o caminho de navegação restante do controlador de deslocamento |
| | `PatrolController` (`Node`) | Conduz um personagem por uma `Path3D` do nível, relatando `state_changed`, `get_blocker()`, `cycle_completed` e `blocked_long_enough` |
| `ground_character` | `GroundCharacter` (`CharacterBody3D`) | Gravidade, pulo, corrida rápida, degraus, `move_and_slide()`, giro visual, sinais e consultas de estado, consultas de superfície/normal/ângulo do chão |
| | `GroundSurface` (`RefCounted`) | Detecção de chão caminhável (`position`, `height`, `normal`, `collider`, `get_slope_angle()`) |
| | `CharacterDrive` (`Node`, abstrata) | Contrato de fonte de movimento que fornece velocidade horizontal, orientação e comandos a `GroundCharacter` |
| | `CharacterState`, `CharacterDriveState`, `StaminaState` (`RefCounted`) | Instantâneos serializáveis para replay de rollback e replicação em rede |
| | `CharacterTickComponent`, `CharacterComponentState` | Estado auxiliar sincronizado por tick (usado por `CharacterHover`) |
| | `FallSettings` (`Resource`) | Escala de gravidade na descida, velocidade terminal e tempo de frenagem (compartilhável entre personagens) |
| | `LedgeGuard` (`Node`) | Proteção contra quedas e deslizamento em bordas com `constraining_changed`, `is_constraining()` e `reset()` |
| | `Stamina` (`Node`) | Reserva de fôlego desacoplada com atraso de recuperação e limiar de exaustão |
| | `CharacterActionInput` (`Node`) | Shift e Space (Espaço) → `GroundCharacter.sprint_requested` e `jump()` |
| | `CharacterSounds` (`Node3D`) | Áudio espacial 3D acionado por sinais de `GroundCharacter` |
| | `HandSway` (`Node`) | Balanço de passada e inércia por mola para itens segurados |
| | `CharacterHover` (`Node3D`) | Flutuação visual acima do chão, deslizamento suave em degraus, oscilação, inclinação do modelo, supressão de passos e substituição opcional de queda |
| | `DampedSpring` (`RefCounted`) | Mola amortecida com subpassos compartilhada por `HandSway` e `CharacterHover` |
| | `CharacterMonitor` (`Label`) | Sobreposição de texto em tempo real com consultas e histórico de eventos do personagem (suporta troca de `character` em execução e réplicas de rede) |
| | `CharacterAppearance` (`Node`) | Alterna cenas de modelo de personagem em tempo de execução |
| | `StaminaBar` (`ProgressBar`) | Barra de fôlego do HUD (`stamina_bar.tscn`) |
| `occluded_silhouette` | `OccludedSilhouette` (`Node`) | Sobreposição baseada em estêncil com silhueta plana, contorno de equipamento e borda atrás de obstáculos |
| `points_of_interest` | `PointOfInterest` (`Area3D`) | Zona de descoberta que emite `discovered(title)` na primeira entrada do jogador |
| | `DiscoveryToast` (`Label`) | Faixa temporizada "Descoberto: …" (`discovery_toast.tscn`) |
| `interactables` | `Interactable` (`Area3D`) | Volume clicável em sua própria camada, `can_interact()` / `get_refusal_reason()` unificados, `pick_nearby()`, `approach_point`, `track_proximity` opcional e destaques não destrutivos via `material_overlay` |
| | `InteractablePointer` (`Node`) | Raycasts da câmera limitados por quadro, ordenação por `priority`, oclusão por paredes (`occluder_mask`), supressão sobre UI/cursor, restauração da forma do cursor e `get_debug_facts()` |
| | `InteractableDebugView` (`Node3D`) | Sobreposição 3D opcional de volumes de clique, pontos de aproximação e alcances quando `visible` é `true` |
| `cursors` | `CursorStyle`, `CursorBinding` (`Resource`) | Definições reutilizáveis de cursores por hardware estáticos/animados (`frames`, `fps`, `hotspot`, `base_size`, `loop`) e vínculos tipados de forma |
| | `CursorController` (`Node`) | Preparação de cursores por hardware com DPI (16–256 px), atualizações ao vivo de `cursor_scale` e avanço de animação na forma ativa, cursor fixo (`pin_cursor()`) |
| `ui_screens` | `UiRoot` (`CanvasLayer`) | Pilha de janelas que gerencia Esc/F10, posse da pausa, visibilidade do cursor e foco |
| | `UiScreen` (`Control`) | Classe base de janela (`initial_focus`, `close_requested`) |
| | `FpsCounter` (`Label`) | Exibição de FPS em tempo real (`fps_counter.tscn`) |
| | `InputNames` (`RefCounted`) | Formata marcadores `{action}` a partir dos atalhos ativos no **Input Map** (Mapa de Entrada) |
| | `ActionTexts` (`Node`) | Preenche e atualiza marcadores de teclas nos controles de UI na inicialização e ao trocar de idioma |
| `debug_panels` | `DebugPanel` (`Control`) | Lê um nó, a engine ou `set_data()` a cada `refresh_seconds` e desenha seu layout, mantendo o tamanho enquanto os valores mudam |
| | `DebugPanelLayout` e seus widgets (`Resource`) | Seções de linhas, etiquetas coloridas, barras, gráficos, tabelas e registros; o caminho `path` de cada célula nos dados |
| | `DebugPanelStyle` (`Resource`) | Tamanhos de texto em pixels da tela, fonte e cores; `default_style.tres`, compartilhado por todos os painéis |
| | `DebugPanelDock` (`Container`) | Posiciona os painéis em seus cantos sem que um cubra o outro |
| `levels` | `LevelHost` (`Node3D`) | Transições de nível em thread atrás de `LoadingScreen`, com sincronização de navegação e aquecimento |
| | `LevelSet` (`Node`) | Contêiner multinível de servidor que isola cada nível em seu próprio mundo 3D dentro de um `SubViewport` |
| | `LevelPortal` (`Area3D`) | Gatilho de viagem com suporte a avisos de confirmação ou `auto_travel` instantâneo |
| | `SpawnPoint` (`Marker3D`) | Marcador de chegada nomeado com posicionamento sem colisão para vários jogadores (`find_free_place()`) |
| | `LoadingScreen` (`CanvasLayer`) | Fundo desfocado, título do destino, barra de progresso e dicas de controle traduzidas (`loading_screen.tscn`) |
| `network` | `NetSession`, `PlayerSlot`, `NetSessionSettings`, `NetReturnFile`, `NetConnectionOverlay` | Ciclo de vida cliente/servidor autoritativo, reconexão, prazos, coordenação de pausa e faixa de conexão |
| | `NetTransport`, `NetHost`, `ENetTransport`, `LoopbackNetwork` | Abstração de transporte de pacotes: ENet UDP real ou rede loopback no mesmo processo (in-process loopback) determinística com injeção de falhas |
| | `NetWorld`, `NetSpace`, `NetOperation` | Registro de objetos em rede, espaços, propriedade, mutações na fase de aplicação e trabalho assíncrono cancelável |
| | `NetKinds`, `NetSchemaRegistry`, `NetSchema`, `NetProperty`, `NetStateCodec`, `NetInputSource` | Catálogo de criação dinâmica, esquemas de cenas, replicação de propriedades, codecs personalizados e fluxos de entrada por tick |
| | `NetServerStream`, `NetClientStream`, `NetClock`, `NetPredictor` | Envio de instantâneos, gestão de interesse/orçamento, interpolação/extrapolação e predição no cliente |
| `adapter_click_to_move_to_ground_character` | `NavigationMoverDrive` (`Node`) | Faz a ponte entre `NavigationMover` e `GroundCharacter` |
| `adapter_click_to_move_to_interactables` | `ClickToInteract` (`Node`) | Intercepta cliques com BEM sobre interagíveis (`PointClickMoveInput.click_filter`), caminha via `NavigationMover` e invoca `interact_action` ou `Interactable.interact()` ao chegar |
| `adapter_ground_character_to_network` | `GroundCharacterNetCodec`, `GroundCharacterNetInput` (`Resource`) | Replica `GroundCharacter` para réplicas de rede e transmite/prediz a entrada do dono |
| `adapter_levels_to_network` | `NetLevels` (`Node`), `NetLevelLoad` (`RefCounted`) | Faz a ponte entre `LevelSet` no servidor, `LevelHost` no cliente e `NetSession` |

Addons independentes têm zero dependências entre si; apenas pacotes `adapter_<one>_to_<other>` dependem dos dois addons
citados em sua pasta. Veja [Usando no seu projeto](integration.md) para os requisitos de cada addon.

A demo em `gdscript/` monta esses pacotes:

| Arquivo | Responsabilidade |
|---|---|
| `boot.tscn`, `boot.gd` | `DemoBoot` (cena principal): inicia o modo solo via `network/net_host.tscn` local se disponível, senão `main.tscn` (sem dependência estática de classes de rede) |
| `main.tscn`, `main.gd` | Estrutura persistente do jogo conectando `LevelHost`, `PlayableHero`, `ActionPrompt`, `Interactable`, `CursorController`, `SubtitleDisplay` e `LoadingScreen`. `use_action` é o único lugar onde uma ativação vira ação (vazio: o herói chama `Interactable.interact()` imediatamente), e `places_hero = false` deixa o posicionamento do herói para outra parte, como o servidor de rede |
| `player/player.tscn`, `player_locomotion.tres` | Montagem reutilizável do corpo do personagem e `LocomotionSettings` padrão |
| `player/playable_hero.tscn`, `.gd` | `PlayableHero`: personagem + entrada + câmera + marcador de clique alinhado à inclinação + visualização de caminho + `InteractablePointer` / `ClickToInteract` / `InteractableDebugView` |
| `ui/action_prompt.tscn`, `.gd` | `ActionPrompt`: aviso de ação compartilhado para portais e objetos `Interactable` |
| `demo/hero_dissolve.tscn`, `.gd` | `DemoHeroDissolve`: o herói que entra em um portal se dissolve em luz a partir dos pés, com faíscas subindo, por meio de parâmetros de instância do shader do personagem |
| `things/` | Os scripts da alavanca e do braseiro (seus prefabs ficam em `shared/world/levels/world/brazier/`), a cena do veleiro e `DemoBoatSailing`, que avança o barco em ticks de física |
| `ui/subtitle_display.tscn`, `.gd` | `SubtitleDisplay`: legendas de falas de personagens na parte inferior da tela |
| `npc/patrol_actor.tscn`, `.gd`, `knight_patrol.tscn`, `island_patrol.tscn` | `PatrolActor`: NPC em patrulha com pré-visualização de modelo/nome e giro de cabeça/corpo para olhar quem bloqueia (`state_changed` + `get_blocker()`) |
| `network/demo_travel_policy.gd` | `DemoTravelPolicy`: as regras de viagem da demo sobre `NetLevels`: o comando do portal e o aviso só ao jogo do jogador quando uma viagem deixa seu personagem no nível em que está (`STAYS_ON_LEVEL`: recusada, cancelada ou dentro do mesmo nível), viagem solo ou em grupo (`travel_together`), onde os recém-chegados aparecem e quando um nível sem jogadores é descarregado |
| `network/demo_use_policy.gd` | `DemoUsePolicy`: um cliente pede ao servidor para ativar um `Interactable` (pelo `use_action` de `main.gd`), e o servidor o valida e ativa com o personagem desse jogador; o jogo de um jogador nunca ativa seus próprios interagíveis em réplicas de rede |
| `network/demo_lost_badges.gd`, `lost_badge.tscn` | `DemoLostBadges`: em cada cliente, um indicador sobre cada objeto de um jogador cuja conexão o servidor perdeu, lido da tabela de jogadores; ele esmaece com `CameraArm.get_fade()` de perto |
| `network/demo_net_game.gd` | `DemoNetGame`: o que servidor e clientes compartilham: tipo do herói com as escolhas do jogador, esquemas de alavanca/braseiro/barco/patrulha (incluindo `look_offset` da patrulha), versão e opções do inicializador |
| `network/net_launcher.tscn`, `.gd` | `DemoNetLauncher`: tela inicial da demo em rede: teste local, entrar, hospedar, servidor nesta janela e retorno após um travamento |
| `network/net_host.tscn`, `.gd` | `DemoNetHost`: um servidor e o cliente do seu jogador em um só processo, por um transporte em memória; os outros entram por ENet, a menos que seja o jogo solo (`single`); o cliente pede a pausa ao seu servidor |
| `network/net_server.tscn`, `.gd` | `DemoNetServer`: servidor dedicado com os níveis, as políticas e as falas das patrulhas enviadas como eventos; roda sem janela com `--headless` |
| `network/net_client.tscn`, `.gd` | `DemoNetClient`: um cliente: `main.tscn` sem seu nível embutido, mais sessão, políticas, sobreposição de conexão, indicadores, pilares de luz, linha de status e observação via Tab (sincronizando `CameraArm.fade_target` e `CharacterMonitor.character`); dentro de um anfitrião, pede a pausa ao seu servidor (`pause_session`) |
| `network/travel_effect.tscn`, `.gd` | `DemoTravelEffect`: o pilar de luz onde um jogador aparece ou desaparece |
| `demo/controls_hint.gd`, `hint_line.gd` | `DemoControlsHint`: a dica de controles e a velocidade + distância restante no caminho como dados para um painel de depuração; `DemoHintLine`: uma linha dela |
| `demo/settings_applier.gd`, `image_settings_applier.gd` | Integração da demo mapeando chaves de `Settings` para propriedades de nós (`SettingsApplier`) e iluminação do nível (`DemoImageSettings`) |
| `settings/game_settings.gd`, `ui/ui_root.tscn`, `ui/settings/*` | Autoload `Settings`, `DemoUiRoot` (janela de configurações, verificação opcional de atualizações) e controles autovinculáveis |

## Conexões feitas na cena

As referências entre nós são propriedades exportadas definidas em `main.tscn`, `playable_hero.tscn` e `player.tscn`.
Conexões de sinais em `PlayableHero`:

| Sinal | Conectado a | Efeito |
|---|---|---|
| `PlayerInput.destination_picked(point)` | `PlayableHero._on_destination_picked` (em `playable_hero.gd`) | Consulta `character.get_ground_surface(point, 0.5, 1.0)` e chama `ClickMarker.show_at(point, normal)` para que o anel acompanhe a inclinação do terreno |
| `PlayerInput.hold_started` | `ClickMarker.fade_out` (em `playable_hero.tscn`) | Faz o marcador de clique desaparecer quando segurar BEM substitui um caminho clicado |
| `Character/NavigationMover.arrived` | `ClickMarker.fade_out` (em `playable_hero.gd`) | Faz o marcador desaparecer ao chegar |
| `Character/NavigationMover.destination_cancelled` | `ClickMarker.fade_out` (em `playable_hero.gd`) | Faz o marcador desaparecer quando um caminho é cancelado |
| `PlayerInput.run_requested` | `CameraRig.end_follow_wait` (em `playable_hero.tscn`) | Encerra a espera pós-órbita da câmera quando inicia um novo comando de movimento |

Conexões originadas dentro da instância de `player.tscn` (`NavigationMover`) são feitas em `playable_hero.gd`, porque
salvar uma cena no Godot não mantém conexões criadas pelo editor cuja origem está dentro de uma cena instanciada.
`main.gd` conecta `LevelHost`, `Interactable`, `ActionPrompt` e `SubtitleDisplay` em código (veja
[A estrutura principal](systems/levels.md#a-estrutura-principal)).

## Configurações

`Settings` (`GameSettings`) armazena preferências e emite `changed(key, value)`, aplicando diretamente as opções de
engine, viewport e renderização. `gdscript/demo/settings_applier.gd` mapeia chaves de personagem, movimento, entrada,
câmera e HUD para nós da cena, e `gdscript/demo/image_settings_applier.gd` (`DemoImageSettings`) aplica predefinições
de iluminação, ajustes de imagem e as preferências gráficas do lado do nível (sombras do sol, intensidade de SSAO, SSR,
SSIL, névoa volumétrica) ao ambiente e ao sol do nível ativo. `DemoUiRoot` lê a verificação opcional de atualizações,
e os controles da janela de configurações se vinculam às suas chaves. Addons reutilizáveis nunca dependem de
`Settings` (veja [Configurações](settings.md)).

## Por que foi construído assim

- **Um único controlador de corpo (`GroundCharacter`):** As fontes de movimento devolvem velocidade horizontal sem
  chamar `move_and_slide()`, combinando gravidade, pulos, restrições de borda e recuo em um só lugar.
- **Cinemática sem nós (`GroundMotion`):** Matemática pura, simples de testar unitariamente ou portar para C#.
- **Personagem independente da entrada:** Os controles do jogador vivem em `playable_hero.tscn`, permitindo que IA,
  patrulhas, cenas de corte ou reprodução em rede reutilizem `player.tscn` sem alterações.
- **Herói fora dos níveis:** `PlayableHero` é irmão de `LevelHost`, preservando fôlego, aparência e estado da câmera
  entre trocas de nível sem duplicação por nível.
- **Simulação determinística e réplicas de rede:** Código externo pode avançar `GroundCharacter` via `simulate()`,
  capturar/restaurar/reexecutar estado via `CharacterState` ou conduzir personagens remotos via `REPLICA` +
  `show_state()`.
- **Câmera irmã independente da taxa de quadros:** `OrbitCameraRig` atualiza em `_process()` a partir da transformação
  interpolada do alvo com molas com subpassos, mantendo fluidez em qualquer taxa de atualização do monitor.
- **Pré-visualizações não destrutivas no editor:** Scripts `@tool` validam configurações e pré-visualizam o estado em
  execução ao vivo no editor sem gravar ruído de pré-visualização nos arquivos `.tscn` salvos.
- **Configurações desacopladas:** Os componentes leem apenas propriedades exportadas, mantendo cada addon autocontido.
- **UI orientada a contêineres:** As janelas usam contêineres do Godot, variações de tema, marcadores de ações do
  **Input Map** (Mapa de Entrada), restauração correta de foco e controle explícito da pausa.

## Pastas

| Pasta | Conteúdo |
|---|---|
| `addons/iso_orbit/` | Addons independentes reutilizáveis e pacotes `adapter_*` |
| `gdscript/` | Demo em GDScript: cenas de inicialização e estrutura principal, herói, patrulhas, objetos interativos, configurações, HUD e demo em rede |
| `shared/` | Conteúdo compartilhado da demo voltado a GDScript e a uma futura demo em C#: níveis, objetos, personagens, shaders, texturas, áudio e tema de UI (veja [shared/README.pt_BR.md](../../shared/README.pt_BR.md)) |
| `l10n/` | Traduções da interface (`.po`) |
| `tests/` | Suítes de verificação headless e no editor (veja [Testes](testing.md)) |
| `docs/` | Documentação multilíngue |

Três acoplamentos temporários em GDScript permanecem dentro de `shared/` (scripts `PointOfInterest`/`SpawnPoint`/
`LevelPortal` nos níveis, patrulhas da demo de `gdscript/npc/` e objetos de `gdscript/things/` usados pelos níveis e
prefabs da demo, e `WorldLighting`/`shader_includes.gd`/scripts de objetos); veja
[Problemas conhecidos](known-issues.md#arquivos-do-projeto).

---

*Esta página corresponde ao Iso & Orbit 2.0.0.*

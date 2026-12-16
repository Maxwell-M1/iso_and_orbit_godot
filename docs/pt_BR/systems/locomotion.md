<!-- translation of docs/en/systems/locomotion.md @ 8b9975fb7a7f -->
# Locomoção

[← Índice da documentação](../index.md)

> Esta é uma tradução do [original em inglês](../../en/systems/locomotion.md). Onde houver diferenças, a versão em
> inglês é a correta.

Como um personagem corre, para, gira, faz corrida rápida (sprint), pula, sobe escadas, evita quedas, patrulha rotas e
executa sob replays ou multijogador. Para transferir o herói montado para o seu projeto, comece por
[Transferindo o herói da demo para o seu projeto](../integration.md#transferindo-o-herói-da-demo-para-o-seu-projeto);
para configurações predefinidas de movimento e câmera, veja [Configurações](../configurations.md). Cinco classes dividem
o trabalho entre três addons: busca de caminho e matemática de movimento em `click_to_move`, o corpo físico em
`ground_character` e a ponte entre eles em `adapter_click_to_move_to_ground_character`.

| Classe | Tipo | Responsabilidade |
|---|---|---|
| `LocomotionSettings` | `Resource` | Velocidade base, aceleração, frenagem, taxa de giro, multiplicadores de corrida rápida e de recuo |
| `GroundMotion` | `RefCounted` | Matemática pura: direção desejada e distância restante → velocidade horizontal |
| `NavigationMover` | `Node` (filho do corpo) | Caminhos de navegação e comandos de movimento; retorna velocidade horizontal sem mover o corpo |
| `NavigationMoverDrive` | `Node` (filho do corpo) | Adaptador `CharacterDrive` sobre `NavigationMover`: encaminha velocidade, orientação, corrida rápida e comandos ao corpo |
| `GroundCharacter` | `CharacterBody3D` | Gravidade, pulo, corrida rápida, escadas, `move_and_slide()`, rotação do modelo e relato de estado; consulta sua `CharacterDrive` |

Dois componentes opcionais se acoplam a `GroundCharacter`: `Stamina` (recurso de corrida rápida) e `LedgeGuard`
(proteção contra quedas de bordas). Um recurso `FallSettings` configura a gravidade descendente e a velocidade terminal
de queda. `CharacterMonitor` exibe como texto o estado atual do personagem e eventos recentes. `CharacterHover` faz o
modelo visual flutuar acima do chão (veja
[CharacterHover: flutuando acima do chão](characters.md#characterhover-flutuando-acima-do-chão)).

## Como a corrida se comporta

- **Aceleração e frenagem constantes:** a velocidade varia linearmente conforme `acceleration_time` e `stop_time`.
- **Paradas exatas sem ultrapassar:** perto de um destino, a velocidade é limitada a `√(2 · braking · distance_left)`,
  para que o personagem comece a frear no ponto exato necessário para parar sobre o alvo.
- **Sem zerar a velocidade ao mudar de alvo:** clicar em um novo destino durante a frenagem preserva a velocidade atual
  e acelera suavemente a partir dela.
- **Taxa de giro limitada:** durante a corrida, o rumo gira a `turn_speed` enquanto `turn_slowdown` reduz a velocidade
  até o rumo acompanhar, criando curvas fechadas em vez de derrapagens largas.
- **Giro instantâneo a partir da parada:** abaixo de `pivot_speed`, o personagem gira imediatamente para que arrancar em
  qualquer direção não tenha atraso nem arco.
- **Frenagem de emergência:** se um novo destino for colocado bem à frente de um personagem correndo, a frenagem pode
  aumentar até `max_braking_multiplier`× para parar a tempo.

## LocomotionSettings

A tabela lista os padrões do script, que correspondem a `gdscript/player/player_locomotion.tres`. Manter o recurso do
herói separado permite que as configurações da demo ajustem a corrida rápida e a velocidade de recuo do jogador sem
afetar outros personagens.

| Propriedade | Padrão | Significado |
|---|---|---|
| `max_speed` | 5,5 m/s | Velocidade base de corrida |
| `acceleration_time` | 0,18 s | Tempo da parada até `max_speed` |
| `stop_time` | 0,22 s | Tempo de `max_speed` até parar; a distância de frenagem é `max_speed × stop_time / 2` (~0,61 m) |
| `turn_speed` | 720°/s | Taxa de giro do rumo. Mantenha `OrbitCameraRig.sharp_turn_speed` na metade disso ou menos (veja [Modo de acompanhamento](camera.md#modo-de-acompanhamento)) |
| `turn_slowdown` | `0.75` | Redução de velocidade ao virar: `0` mantém velocidade total (arco largo), `1` freia até zero em curvas de 90° ou mais |
| `pivot_speed` | 1 m/s | Velocidade abaixo da qual o personagem gira instantaneamente |
| `max_braking_multiplier` | `3` | Fator máximo de frenagem extra para parar em um alvo próximo à frente |
| `sprint_speed_multiplier` | `1.5` | Multiplicador da velocidade base na corrida rápida (8,25 m/s por padrão); as taxas de aceleração e frenagem não mudam |
| `backward_speed_multiplier` | `0.7` | Fator de velocidade ao mover-se diretamente para trás (olhando no sentido oposto ao deslocamento) |

Como a corrida rápida aumenta apenas o teto de velocidade, parar a partir de uma corrida rápida plena percorre mais
terreno (~1,36 m a 8,25 m/s contra ~0,61 m a 5,5 m/s). Clicar bem perto à frente pode acionar `max_braking_multiplier`
para parar antes.

Na demo, `SettingsApplier` atualiza `sprint_speed_multiplier` e `backward_speed_multiplier` a partir das configurações
salvas. Para ajustar valores ao vivo rodando a demo no editor, abra o painel **Scene** (Cena), alterne para a aba
**Remote** (Remota), selecione `Hero/Character/NavigationMover` e edite `settings` no **Inspector** (Inspetor).
`NavigationMover` lê os campos do recurso a cada tick de física, mas edições em **Remote** (Remota) não são salvas —
copie os valores ajustados de volta para o arquivo `.tres`. Para dar a cada personagem ajuste independente em tempo de
execução, atribua um `.tres` separado ou clique em **Make Unique** (Tornar Único) no **Inspector** (Inspetor).
Reatribuir `mover.settings` em tempo de execução passa a valer no próximo tick; um único recurso `.tres` também pode ser
compartilhado por todos os NPCs do mesmo tipo.

## NavigationMover

Deve ser filho direto do corpo em movimento (qualquer `Node3D`, normalmente um `CharacterBody3D`). Oferece dois modos de
movimento:

- `move_to(point)`: segue um caminho de `NavigationServer3D` contornando obstáculos e para com precisão no fim do
  caminho. Se o resultado do caminho estiver vazio (inclusive em mundos sem `NavigationMesh` gerada), o controlador de
  deslocamento recua para movimento direto em linha reta até `point`.
- `steer(direction, facing = Vector3.ZERO)`: corre diretamente em uma direção horizontal do mundo sem busca de caminho
  até `stop()`, `halt()` ou `move_to()` ser chamado; o deslizamento em obstáculos depende de colisões físicas. Passar
  um `facing` diferente de zero faz o personagem olhar nessa direção enquanto se move (passo lateral ou recuo). Essa
  orientação persiste após `stop()` e é limpa por `move_to()`, `steer()` sem `facing`, `halt()` ou `face()`.

O corpo chama `compute_velocity(delta)` uma vez por tick de física antes de `move_and_slide()`. `stop()` freia
suavemente, `halt()` para imediatamente (por exemplo, ao ser atordoado) e `face(direction)` gira imediatamente o rumo e
a orientação de um personagem parado (um `GroundCharacter` então gira seu modelo a `visual_turn_speed`; apenas
`GroundCharacter.teleport(position, facing)` ajusta o modelo imediatamente também). `reset(facing)` executa uma parada
imediata e redefine a orientação como parte de `GroundCharacter.teleport()`.

Um corpo pode sair e entrar novamente na árvore de cena com seu `NavigationMover`: enquanto desconectado, o controlador
de deslocamento libera sua inscrição no mapa de navegação global mantendo seu destino, depois se reinscreve ao reentrar
e reconstrói o caminho contra o mapa de navegação do mundo atual no próximo tick de velocidade.

Cada comando de movimento (`move_to()`, `steer()`, `stop()`, `halt()`, `face()`) emite
`command_given(command, first, second)` com seu nome e até dois vetores (`steer` leva direção e orientação; `move_to` e
`face` levam um vetor; `stop` e `halt` não levam nenhum; vetores não usados são `Vector3.ZERO`, e `COMMANDS` lista as
aridades). `apply_command(command, first, second)` reproduz um comando (`reset()` não é um comando).
`capture_state(into)` e `restore_state(from)` capturam e restauram o estado completo do tick — incluindo o caminho ativo
— por meio de `MoverState` (veja [Controle externo e replays](#controle-externo-e-replays)).

| Propriedade | Padrão | Significado |
|---|---|---|
| `settings` | — | `LocomotionSettings`; cria uma instância padrão em `_ready()` se vazio |
| `use_navigation` | `true` | Consulta caminhos de navegação; quando `false` (ou sem malha de navegação), move-se em linha reta até o ponto |
| `navigation_layers` | `1` | Camadas de navegação permitidas para consultas de caminho |
| `waypoint_radius` | 0,4 m | Distância dentro da qual um ponto intermediário conta como ultrapassado (valores maiores cortam curvas mais cedo) |
| `arrive_distance` | 0,005 m | Distância de encaixe até parar no fim do caminho (mínima porque a frenagem leva o personagem exatamente ao ponto) |
| `retarget_tolerance` | 0,1 m | Novos destinos mais próximos do que isso do alvo atual evitam reconstruir o caminho (importante ao segurar em `FOLLOW_POINT`) |
| `max_path_deviation` | 2 m | Distância fora do caminho antes de reconstruir a rota |
| `sprinting` | `false` | Habilita `sprint_speed_multiplier`. Pertence ao corpo: ao usar `GroundCharacter` com `NavigationMoverDrive`, defina `GroundCharacter.sprint_requested` |

Sinais: `destination_changed(point)`, `path_changed`, `arrived`, `destination_cancelled` e
`command_given(command, first, second)`.

`arrived` é emitido quando o personagem chega ao fim do caminho. Como um caminho de navegação pode terminar no ponto
alcançável mais próximo em vez das coordenadas solicitadas, compare posições se coordenadas exatas importarem. O
movimento direto de contingência evita obstáculos apenas pelo deslizamento de colisão.

| Consulta | Retorno |
|---|---|
| `is_moving()` | `true` enquanto houver comando ativo para um destino ou direção de condução (reflete intenção, não velocidade: `true` no início antes de acelerar, `false` ao frear após `stop()`) |
| `is_steering()` | `true` enquanto se move via `steer()` em vez de `move_to()` |
| `has_destination()`, `get_destination()` | Se existe um alvo de `move_to()` ativo (até chegar ou cancelar); esse ponto alvo global |
| `get_distance_left()` | Distância horizontal restante ao longo do caminho atual até `get_destination()`, em m (`0` sem destino ativo). Logo após `move_to()`, antes de o próximo tick buscar o novo caminho, a distância em linha reta até o novo destino |
| `get_speed()` | Velocidade horizontal comandada atual, em m/s |
| `get_heading()` | Direção horizontal unitária de deslocamento (quando parado, a última direção de deslocamento) |
| `get_facing()` | Vetor horizontal desejado de orientação: `get_heading()` ou o `facing` explícito de `steer()` |
| `get_body()` | `Node3D` pai comandado por este controlador de deslocamento |
| `get_remaining_path()` | Pontos restantes do caminho a partir do próximo ponto intermediário, na altura da malha de navegação (vazio no movimento direto) |

**Comparações horizontais de pontos de rota:** malhas de navegação Recast flutuam cerca de duas alturas de célula
(~0,05 m aqui) acima do piso físico. Comparar distâncias 3D contra a posição dos pés introduziria um deslocamento
constante, razão pela qual `NavigationMover` avança pontos de rota diretamente no plano XZ em vez de usar
`NavigationAgent3D`.

**Escala de velocidade no recuo:** quando `steer()` recebe um `facing` explícito, a velocidade reduz suavemente conforme
o deslocamento se opõe a `facing`: diretamente para trás aplica `backward_speed_multiplier` integralmente, diagonal para
trás aplica redução parcial (S + D em `SIDESTEP` é 21% mais lento) e movimento puramente lateral não tem penalidade
(veja [Entrada](input.md)).

## PatrolController: percorrendo uma rota

`PatrolController` conduz um personagem autônomo ao longo de uma rota `Path3D` do nível comandando seu `NavigationMover`
(o script do próprio corpo ainda executa o movimento físico). Ao longo da rota, o controlador guia suavemente em direção
a um ponto à frente sem busca de caminho, portanto desenhe a curva por espaço transitável; a busca de caminho de
navegação leva o personagem do seu ponto inicial até o primeiro ponto da rota e de volta ao fim de um ciclo. O
cavaleiro e o patrulheiro da ilha da demo usam esse componente (veja
[Lugares e NPCs](world-and-navigation.md#lugares-e-npcs)).

Desenhe a rota com um nó `Path3D` no nível (fora do personagem). O personagem segue exatamente a curva exibida no editor
(como `PathFollow3D`), controlada pelas posições dos pontos, alças Bézier e pelo **Bake Interval** da curva (padrão
0,2 m): segmentos retos com alças vazias e **Bake Interval** curto, cantos arredondados ao puxar as alças. Quando uma
patrulha começa (`restart()` ou ativando `enabled`), os pontos são amostrados a cada `sample_spacing` ao longo da curva
gerada. O personagem guia em direção ao ponto a `look_ahead` à frente na linha, suavizando curvas e parando com precisão
no último ponto. Com `return_to_start` habilitado, ele traça caminho de volta à posição inicial, espera `cycle_wait` e
repete (`repeat`); sem `return_to_start`, espera no último ponto e então caminha até o primeiro. Para manter o
personagem na curva desenhada o tempo todo, posicione-o no primeiro ponto e ative **Closed** na `Curve3D`. Edições na
curva são lidas no próximo início de patrulha. Scripts também podem fornecer pontos diretamente via
`set_route_points()`; sem rota, o personagem permanece parado.

Outro personagem diretamente à frente detém a patrulha: a detecção verifica um corredor frontal em formato de lanterna
que se estende até `blocking_distance` à frente do colisor do corpo e se abre em `blocking_angle` para cada lado
(personagens ao lado ou atrás não bloqueiam). A patrulha espera sem pular seu ponto de rota e retoma assim que o caminho
fica livre. Se bloqueada continuamente por `blocked_delay`, `blocked_long_enough(blocker)` é emitido uma vez por parada
(o cavaleiro da demo fala uma legenda). Para detectar personagens bloqueadores, a máscara de colisão do corpo em
patrulha precisa incluir a camada física deles (camada 2 na demo).

| Propriedade | Padrão | Significado |
|---|---|---|
| `character`, `mover` | — (corpo pai e seu primeiro filho `NavigationMover`) | `CharacterBody3D` em patrulha e seu filho direto `NavigationMover` |
| `route` | — | Curva `Path3D` do nível a seguir |
| `sample_spacing` | 0,25 m | Espaçamento máximo entre pontos amostrados ao longo da rota |
| `look_ahead` | 0,75 m | Distância de mira à frente na rota (valores maiores arredondam curvas mais suavemente) |
| `enabled` | `true` | `false` para no lugar; reativar inicia nova patrulha da posição atual |
| `repeat`, `return_to_start` | `true`, `true` | Repete ciclos continuamente; retorna à posição inicial após o último ponto |
| `cycle_wait` | 10 s | Pausa entre ciclos concluídos, em tempo de jogo |
| `waypoint_wait` | 0 s | Duração da pausa em cada ponto de controle original do `Path3D` |
| `blocked_delay` | 6 s | Duração de bloqueio contínuo antes de emitir `blocked_long_enough(blocker)` |
| `blocking_distance` | 1 m | Alcance de detecção à frente do corpo |
| `blocking_angle` | 25° | Semiângulo de abertura para cada lado do corredor frontal |

Com `NavigationMover.use_navigation` ativado, a patrulha aguarda em `State.WAITING_FOR_NAVIGATION` até o mapa de
navegação ficar pronto. `stop()` para o personagem imediatamente e desativa `enabled`.

Sinais: `state_changed(state, previous)` (quando `PatrolController.State` muda entre `IDLE`, `WAITING_FOR_NAVIGATION`,
`MOVING`, `BLOCKED` e `WAITING`), `cycle_completed` (após cada volta) e `blocked_long_enough(blocker)` (uma vez por
parada após `blocked_delay`). Consultas: `get_state()`, `get_blocker()` (o `CharacterBody3D` que está bloqueando a
patrulha, ou `null` fora de `State.BLOCKED`), `get_waypoint_index()`, `get_completed_cycles()` e `get_blocked_time()`.

O `PatrolActor` da demo (`gdscript/npc/patrol_actor.tscn`) encapsula esse controlador com modelo selecionável, rótulo
sobre a cabeça e reação de olhar para quem bloqueia (virando suavemente para `get_blocker()` em `state_changed`):
instancie-o em um nível e atribua **Route** no **Inspector** (Inspetor) (veja
[Patrulhas](../editor_authoring.md#patrulhas)).

## CharacterDrive: a fonte de movimento do personagem

`GroundCharacter` não depende diretamente de `NavigationMover`. A cada tick de física, ele pede à sua fonte de movimento
`drive` (uma `CharacterDrive`) a velocidade horizontal e a orientação, e então cuida por conta própria da gravidade,
pulo, corrida rápida, escadas, restrição de bordas e `move_and_slide()`. Uma fonte de movimento nunca move o corpo,
permitindo que `ground_character` funcione sem `click_to_move` ou com qualquer controlador personalizado.

A fonte de movimento embutida é `NavigationMoverDrive` (`addons/iso_orbit/adapter_click_to_move_to_ground_character/`):
posicione-a sob `GroundCharacter` ao lado de `NavigationMover` e aponte sua propriedade `mover` para esse controlador de
deslocamento. A entrada do jogador e a IA continuam comandando `NavigationMover` diretamente. `NavigationMoverDrive`
encaminha velocidade, orientação e comandos para `GroundCharacter`, sincroniza `mover.sprinting` e fornece os tetos de
velocidade de corrida e corrida rápida para misturas de animação. Referências `mover` ausentes ou mal posicionadas
exibem um aviso de configuração no painel **Scene** (Cena).

Uma fonte de movimento personalizada (como um veículo, trilho ou direção própria de IA) estende `CharacterDrive` e
implementa:

| Método | Contrato esperado por `GroundCharacter` |
|---|---|
| `compute_velocity(delta)` | Chamado uma vez por tick de física antes do movimento: retorna a velocidade horizontal desejada (m/s) |
| `get_facing()` | Direção desejada de orientação do modelo (vetor horizontal unitário) |
| `is_moving()` | Se o personagem está ativamente comandado a se mover (a corrida rápida só engata quando `true`) |
| `set_sprinting(sprinting)` | Aplica a decisão de corrida rápida do personagem (decidida por `GroundCharacter` a partir do pedido, `can_sprint` e fôlego) |
| `get_run_speed()`, `get_sprint_speed()` | Velocidades de referência de corrida e corrida rápida (m/s) mapeadas para `1` e `2` em `get_locomotion_blend()` |
| `stop()` | Parada suave no lugar (por exemplo, quando a entrada de rede atrasa) |
| `reset(facing)` | Parada imediata e redefinição de rumo/orientação (parte de `teleport()`, não emitido como comando) |
| `get_commands()`, `apply_command(command, first, second)` | Mapa de aridade de comandos (0, 1 ou 2 vetores por comando) correspondente a `command_given`; reproduz um comando |
| `create_state()`, `capture_state(into)`, `restore_state(from)`, `notify_replayed(before)` | Captura de estado e reconciliação de sinais por meio de uma `CharacterDriveState` própria (veja [Controle externo e replays](#controle-externo-e-replays)) |
| `set_replaying(replaying)` | Suprime sinais intermediários na fonte de movimento e em seus componentes subjacentes durante replays de rollback |

Veja `tests/drive_checks.gd` para um exemplo mínimo de `CharacterDrive` personalizada com estado de captura completo.

## GroundCharacter

O único nó que move o corpo do personagem. A cada tick de física ele atualiza o estado de corrida rápida, lê a
velocidade horizontal de `drive`, aplica pulo e gravidade (ou `FallSettings`), deixa `LedgeGuard` restringir a
velocidade horizontal, executa `move_and_slide()` com subida de degrau antes e descida depois, atualiza a rotação visual
em direção a `drive.get_facing()` e emite sinais de estado.

No **Inspector** (Inspetor), as propriedades são organizadas em referências no topo seguidas pelos grupos **Ground**,
**Jump and fall**, **Sprint** e **Steps**:

| Grupo | Propriedade | Padrão | Significado |
|---|---|---|---|
| | `drive` | — | `CharacterDrive` obrigatória (normalmente `NavigationMoverDrive` ao lado de `NavigationMover`). Cenas anteriores à 2.0 que referenciam a propriedade removida `mover` registram erro em tempo de execução e exibem aviso no editor |
| | `visual` | — | Contêiner do modelo girado em relação ao corpo na direção de `drive.get_facing()` (a frente é −Z) |
| | `visual_turn_speed` | 1080°/s | Velocidade de giro visual |
| | `simulation_mode` | `AUTOMATIC` | Quem avança os ticks: `AUTOMATIC`, `MANUAL` (`simulate()`) ou `REPLICA` (`show_state()`). Veja [Controle externo e replays](#controle-externo-e-replays) |
| **Ground** | `max_step_height` | 0,3 m | Altura máxima de degrau subido sem pular e descido sem sair do chão (`0` desativa degraus) |
| **Ground** | `ledge_guard` | — | Filho opcional `LedgeGuard`; sem ele, o personagem pode cair de qualquer desnível |
| **Jump and fall** | `can_jump` | `true` | Permite pular; quando `false`, `jump()` não faz nada |
| **Jump and fall** | `jump_height` | 1 m | Altura máxima dos pés acima da decolagem |
| **Jump and fall** | `coyote_time` | 0,1 s | Margem após sair de uma borda (coyote time) em que ainda é possível pular |
| **Jump and fall** | `jump_buffer_time` | 0,12 s | Período do buffer de pulo para enfileirar um pulo pressionado pouco antes de aterrissar |
| **Jump and fall** | `gravity_scale` | `3` | Multiplicador de gravidade na subida do pulo, e na descida salvo se sobrescrito por `fall` (evita quedas lentas demais em velocidades de corrida de RPG: uma queda de 1,6 m leva 0,33 s em vez de 0,57 s) |
| **Jump and fall** | `fall` | — | `FallSettings` opcional que molda aceleração descendente e velocidade máxima (veja [A queda](#a-queda)) |
| **Jump and fall** | `landing_min_speed` | 2,5 m/s | Velocidade descendente mínima para emitir `landed` (contatos mais lentos emitem apenas `touched_floor`) |
| **Sprint** | `can_sprint` | `true` | Permite corrida rápida; desativá-la no meio da corrida rápida freia suavemente de volta à velocidade de corrida |
| **Sprint** | `stamina` | — | `Stamina` opcional; sem ela, a corrida rápida nunca gera exaustão |
| **Sprint** | `sprint_tires` | `true` | Se a corrida rápida consome fôlego |
| **Sprint** | `sprint_duration` | 5 s | Segundos que uma barra cheia de fôlego dura (consome `max_value / sprint_duration` por segundo) |
| **Steps** | `steps_enabled` | `true` | Habilita sinais `stepped` e rastreamento do ciclo de passos (desative para personagens sem pernas) |
| **Steps** | `stride_length` | 1,5 m | Distância percorrida no chão entre passos consecutivos |
| **Steps** | `first_step_distance` | 0,3 m | Distância no chão da parada até o primeiro passo |

A inclinação máxima transitável é `CharacterBody3D.floor_max_angle` (**Inspector** (Inspetor) → **CharacterBody3D →
Floor → Max Angle**, 45° por padrão). Superfícies mais íngremes agem como paredes para movimento, escadas e
`LedgeGuard`. `up_direction` deve permanecer `Vector3.UP` (+Y).

Ao redimensionar a cápsula ou alterar escadas do nível, ajuste estes quatro parâmetros em conjunto: mantenha
`max_step_height` pelo menos tão alto quanto suas escadas, `LedgeGuard.max_drop` pelo menos igual a `max_step_height`,
**Agents → Max Climb** da `NavigationMesh` alinhado à altura transitável dos degraus (e regenere a malha) e
`floor_snap_length` menor que `max_step_height` se quiser eventos `stair_taken` ao descer degraus. A demo usa uma
cápsula de 1,8 m × 0,35 m de raio, `max_step_height` de 0,3 m, `LedgeGuard.max_drop` de 0,5 m e uma `NavigationMesh` com
**Max Climb** de 0,3 m e **Cell Height** de 0,025 m (veja
[Camadas de física e navegação](world-and-navigation.md#camadas-de-física-e-navegação)).

O corpo pode iniciar girado em um nível (por exemplo, um NPC posicionado no editor ou um `PlayableHero` girado):
`GroundCharacter` gira apenas `visual` em relação ao corpo e toma seu rumo inicial do eixo −Z do corpo. Depois,
`teleport(position, facing)` ou `NavigationMover.face()` atualiza a orientação.

Componentes auxiliares podem suprimir passos temporariamente sem alterar `steps_enabled` via
`set_steps_suppressed(self, true)` e liberar a supressão com `false` (usado por `CharacterHover` enquanto flutua). Os
passos só contam quando `steps_enabled` é `true` e nenhum componente mantém supressão (`is_counting_steps()`).
Componentes liberados da memória removem sua supressão automaticamente até o próximo tick. Sobrescritas de queda seguem
o mesmo modelo de propriedade (veja [A queda](#a-queda)).

Erros de configuração imprimem avisos ao entrar na árvore e podem ser consultados em `get_setup_warnings()`:
`ledge_guard` não é filho do corpo, `LedgeGuard.max_drop < max_step_height`, `floor_snap_length >= max_step_height`,
`can_jump` ativado com `jump_height` ou `gravity_scale` zero, `fall.max_speed < landing_min_speed` ou `up_direction`
diferente de +Y. A ausência de `drive` ou um `NavigationMoverDrive` mal configurado também exibem aviso de configuração
ao vivo no painel **Scene** (Cena).

Defina `sprint_requested = true` para solicitar corrida rápida e chame `jump()` para pular (`CharacterActionInput` faz
isso para o jogador; a IA pode chamar a mesma API).

`teleport(position, facing)` reposiciona o personagem instantaneamente (como para um ponto de surgimento ou outro
nível): redefine sua fonte de movimento (`CharacterDrive.reset()`; para um `NavigationMoverDrive`,
`NavigationMover.reset()`), redefine `LedgeGuard`, zera velocidade, aceleração e taxa de giro, redefine a interpolação
de física (encaixando `CharacterHover` também), limpa pulos em buffer e vira tanto o personagem quanto `visual`
imediatamente se `facing` for fornecido. O fôlego e o estado de contato com o chão são preservados, portanto as
posições de destino devem ficar sobre o chão. Por fim, `teleported` é emitido para que câmeras e rastros se encaixem no
novo lugar. Um teletransporte não é emitido por `command_given`: em um jogo em rede, por exemplo, o servidor coloca os
personagens onde devem estar e os jogos dos jogadores o seguem.

Como o servidor de física do Godot atualiza posições de corpos cinemáticos no próximo passo de física, consultas físicas
encontram um corpo teletransportado na posição anterior até esse passo. Posicione personagens recém-criados em seu local
alvo antes de adicioná-los à árvore de cena em vez de teletransportá-los após entrar. Vários personagens
teletransportados no mesmo quadro também não se veem uns aos outros em consultas físicas até esse passo.

`GroundCharacter.teleport()` não altera a entrada do jogador nem o estado da câmera. Para o herói do jogador, chame
`PlayableHero.teleport()` ou `PlayableHero.place_at()` (veja [O herói jogável](levels.md#o-herói-jogável)), que também
cancelam entradas ativas do mouse e encaixam a câmera. Ao chamar `GroundCharacter.teleport()` diretamente, chame
`PointClickMoveInput.cancel()` antes e conecte `teleported` a `OrbitCameraRig.snap()`.

Enquanto `Engine.time_scale` é `0`, os ticks de física continuam com `delta = 0` e o personagem congela:
posição, `get_move_velocity()`, estado, fase de passo, `CharacterHover` e `HandSway` mantêm seus valores enquanto
aceleração e taxa de giro reportam `0`. Quando o tempo volta a correr, tudo continua a partir dos mesmos valores.
Entradas recebidas enquanto congelado
ainda chegam ao personagem (pedidos de corrida rápida e pulos no chão disparam); defina
`PlayableHero.controls_enabled = false` se a entrada dever ficar bloqueada durante a pausa.

### O que o personagem informa

Animações, efeitos visuais, áudio e interface não precisam deduzir o estado do personagem pela velocidade bruta. Eventos
discretos chegam como sinais; valores contínuos são lidos por métodos de consulta a cada quadro ou tick de física.

| Sinal | Quando dispara |
|---|---|
| `state_changed(state, previous)` | `get_state()` mudou. Emitido no fim do tick de física, após todos os outros sinais daquele tick |
| `stepped(sprinting)` | Um pé tocou o chão (`get_step_foot()` informa qual): uma vez a cada `stride_length` percorrido no chão, com o primeiro passo em `first_step_distance` a partir da parada. Os passos acompanham a distância em vez do tempo: cerca de 3,7 passos/s na corrida, 5,5 passos/s na corrida rápida e nenhum enquanto bloqueado por parede ou no ar |
| `jumped` | O personagem impulsionou-se do chão; `left_floor` dispara depois no mesmo tick |
| `left_floor` | O personagem ficou no ar após um pulo ou ao sair de uma borda. Descer um degrau dentro de `max_step_height` não dispara esse sinal |
| `touched_floor(fall_speed)` | O personagem voltou ao chão após qualquer intervalo no ar (um por `left_floor`); `fall_speed` é a velocidade descendente no contato, em m/s |
| `landed(impact_speed)` | Um evento `touched_floor` a `landing_min_speed` ou mais rápido: uma aterrissagem firme em vez de um pequeno desnível |
| `sprint_changed(sprinting)` | A corrida rápida começou (`true`) ou terminou (`false`) |
| `stair_taken(height)` | O personagem passou por um degrau: `height` é a diferença piso a piso em metros (positivo subindo, negativo descendo; ±0,2 m na demo), emitido no fim do tick antes de `state_changed`. Degraus baixos o suficiente para a base da cápsula rolar por cima (`radius × (1 − cos floor_max_angle)`, 0,1 m aqui) ou para `floor_snap_length` descer não emitem o sinal |
| `teleported` | Emitido ao final de `teleport()` para que seguidores (câmeras, rastros) saltem para a nova posição em vez de interpolar pelo mapa |
| `command_given(command, first, second)` | Um comando foi emitido: `jump()` ou um comando da fonte de movimento (`CharacterDrive.command_given`, encaminhando comandos de `NavigationMover` via `NavigationMoverDrive`), levando seu nome e até dois vetores (veja [Controle externo e replays](#controle-externo-e-replays)) |

| Estado (`GroundCharacter.State`) | Significado |
|---|---|
| `IDLE` | No chão e movendo-se abaixo de `IDLE_SPEED` (0,1 m/s), inclusive ao empurrar uma parede |
| `RUNNING` | No chão, movendo-se em ou acima de `IDLE_SPEED`, sem corrida rápida |
| `SPRINTING` | No chão e em corrida rápida |
| `JUMPING` | No ar após um pulo enquanto sobe, até o ápice |
| `FALLING` | No ar e descendo, após o ápice de um pulo ou ao sair de uma borda |

| Consulta | Retorno |
|---|---|
| `get_state()` | Valor atual de `GroundCharacter.State` |
| `get_move_velocity()`, `get_move_speed()` | Velocidade vetorial e escalar horizontal real (m/s) percorrida pelo corpo. Diferente de `CharacterBody3D.get_real_velocity()`, inclui subida de degraus e preserva seu último valor quando `Engine.time_scale` é `0` |
| `get_locomotion_blend()` | Mistura 1D normalizada de animação: `0` parado (abaixo de `IDLE_SPEED`), `1` na velocidade base de corrida, `2` na velocidade máxima de corrida rápida, independentemente dos valores ajustados |
| `get_local_movement()` | Mistura 2D de animação no plano horizontal local do modelo: `x` para a direita (negativo esquerda), `y` para a frente (negativo atrás), com comprimento do vetor igual a `get_locomotion_blend()`. Exemplos: corrida `(0, 1)`, corrida rápida `(0, 2)`, passo lateral direito `(1, 0)`, passo lateral esquerdo `(−1, 0)`, frente-esquerda `(−0.71, 0.71)`, recuo `(0, −0.7)` |
| `get_local_acceleration()` | Aceleração horizontal, frenagem e inércia de curva (m/s²) nos mesmos eixos locais (`y > 0` acelerando, `y < 0` freando, `x < 0` virando à esquerda). Calculada da velocidade comandada, portanto degraus não geram picos e colisões em paredes não a poluem |
| `get_turn_rate()` | Velocidade angular de giro do modelo (rad/s): positivo virando à esquerda, negativo virando à direita |
| `get_air_time()` | Segundos no ar; `0` enquanto no chão |
| `get_step_phase()` | Contagem cumulativa de passos como float: números inteiros ocorrem em cada passo; a parte fracionária cresce linearmente com a distância entre passos |
| `get_gait_cycle()` | Ciclo de marcha de dois passos em `[0, 1)`: `0` quando o pé esquerdo toca o chão, `0.5` quando o pé direito toca o chão |
| `get_step_foot()` | Pé do passo mais recente: `Foot.LEFT` ou `Foot.RIGHT` (alterna, inclusive entre paradas) |
| `is_sprinting()`, `is_exhausted()`, `get_jump_speed()` | Se a corrida rápida está ativa; se o fôlego está exausto; velocidade vertical inicial de um pulo (m/s) |
| `is_on_ground()` | Estado de contato com o chão do último tick de física, ou o sinalizador de chão replicado em uma réplica de rede (`SimulationMode.REPLICA`). Prefira este método a `is_on_floor()` em visuais, áudio e UI para que também funcionem em réplicas |
| `get_ground_normal()`, `get_ground_angle()` | Normal da superfície (`Vector3.ZERO` no ar) e ângulo de inclinação em radianos (`0` em piso plano ou no ar) sob os pés. Funciona tanto em personagens simulados quanto em réplicas de rede |
| `get_ground_height(point, above, below)` | Altura (m) ao longo de `up_direction` do chão transitável sob `point`, usando um raio de `above` m acima de `point` até `below` m abaixo dele contra a máscara de colisão do corpo. Retorna `NAN` se nenhum chão transitável for atingido ou se o raio iniciar dentro de geometria |
| `get_ground_surface(point, above, below)` | Mesmo raio de `get_ground_height()`, retornando um `GroundSurface` (`position`, `height`, `normal`, `collider`, `get_slope_angle()`) ou `null` |
| `is_counting_steps()` | `true` quando `steps_enabled` é `true` e nenhum componente suprime passos no momento |
| `get_fall_settings()` | `FallSettings` ativo: sobrescrita de maior prioridade (mais recente em empate), senão `fall`, ou `null` para `gravity_scale` sem teto |

Qual API usar em tarefas comuns:

- **Misturas de animação de locomoção:** passe `get_locomotion_blend()` para um `BlendSpace1D` (pontos em `0`, `1`,
  `2`), ou `get_local_movement()` para um `BlendSpace2D` ao suportar passos laterais e recuo.
- **VFX e áudio dirigidos por velocidade:** use `get_move_velocity()` em vez de `CharacterBody3D.get_real_velocity()`.
  `get_real_velocity()` cai a cada subida de degrau (onde `GroundCharacter` reposiciona o corpo fora de
  `move_and_slide()`) e vira `NAN` (`0 / 0`) quando `Engine.time_scale` é `0`.
- **Inércia secundária** (itens segurados, modelos que inclinam, capas): leia `get_local_acceleration()`.
- **Inclinação em curva e giro no lugar:** leia `get_turn_rate()`. Por ser uma velocidade angular e não um ângulo, ela
  muda a cada tick durante um giro e volta a `0` quando a orientação se alinha — suavize-a antes de conduzir uma pose.
- **Desnível curto vs. queda longa:** leia `get_air_time()` para pular animações de queda em degraus curtos ou escalar a
  intensidade da aterrissagem com a duração da queda.
- **`touched_floor` vs. `landed`:** sempre saia de estados de animação no ar em `touched_floor` (garantido para cada
  `left_floor`); reserve `landed` para impactos fortes, como som de aterrissagem, tremor de câmera ou recuperação
  agachada.
- **Pegadas, poeira e áudio por pé:** verifique `get_step_foot()` dentro de um tratador de `stepped`.
- **Materiais de passos, alinhamento a rampas e IK dos pés:** use `get_ground_normal()`, `get_ground_angle()` ou
  `get_ground_surface()` (que também retorna o `collider` atingido e funciona igualmente em réplicas de rede).
- **Áudio de escadas ou ênfases ao subir degraus:** conecte-se a `stair_taken(height)`. Não use o sinal para suavizar a
  subida — o corpo já está sobre o degrau quando o sinal dispara.

Quando os passos estão desativados ou suprimidos (`is_counting_steps()` retorna `false`), `stepped` não dispara e
`get_step_phase()`, `get_gait_cycle()` e `get_step_foot()` permanecem congelados em seus últimos valores; animações de
pernas não devem acompanhá-los nesse estado. Corrida, pulo e subida de escadas continuam normalmente.

`HandSway` conduz o movimento do cajado a partir de `get_step_phase()`; animações esqueléticas podem seguir o mesmo
padrão. A forma padrão de conduzir uma `AnimationTree` é atualizar parâmetros de mistura a partir das consultas a cada
quadro e disparar transições de estado por sinais:

```gdscript
@export var character: GroundCharacter
@export var tree: AnimationTree


func _ready() -> void:
	character.state_changed.connect(_on_state_changed)
	character.landed.connect(func(_speed: float) -> void:
		tree.set("parameters/land/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE))


func _process(_delta: float) -> void:
	# Um BlendSpace1D com parado em 0, corrida em 1 e corrida rápida em 2; para passos laterais, BlendSpace2D e get_local_movement().
	tree.set("parameters/ground/blend_position", character.get_locomotion_blend())


func _on_state_changed(state: GroundCharacter.State, _previous: GroundCharacter.State) -> void:
	var in_air := state == GroundCharacter.State.JUMPING or state == GroundCharacter.State.FALLING
	var playback: AnimationNodeStateMachinePlayback = tree.get("parameters/playback")
	playback.travel("air" if in_air else "ground")
```

Para evitar deslizamento dos pés, conduza o ciclo de corrida pela distância em vez do tempo decorrido: avance a animação
para `get_gait_cycle()` multiplicado pela duração do clipe (via um nó `TimeSeek` na `AnimationTree`, ou um
`AnimationPlayer` pausado atualizado com `seek()`). Crie o laço de forma que o pé esquerdo toque o chão no tempo `0`.

### CharacterMonitor: o estado em texto

Um `Label` que exibe consultas ao vivo e sinais recentes de um `GroundCharacter` para ajuste de animação ou depuração.
Como lê apenas os sinais públicos e consultas acima (inclusive `get_ground_angle()` para que as leituras de inclinação
funcionem em réplicas de rede), seu script também serve como exemplo funcional de integração. Reatribuir `character` em
tempo de execução desconecta o personagem anterior, limpa o histórico de eventos e conecta-se ao novo. Em vez dele, a
demo mostra o mesmo estado em um painel de depuração (`DebugPanels/Dock/CharacterState`, alimentado por
`get_debug_facts()` e `get_debug_log()`), alternado em **Configurações (F10) → Interface → Estado do personagem e
eventos**; a demo em rede o aponta para o jogador observado quando Tab alterna entre eles.

```
Correndo
Velocidade 5.5 m/s · mistura 1.00
Frente +1.00 · direita +0.00
Giro +0°/s
No chão · inclinação 0°
Passo 38 · pé esquerdo · ciclo 0.03
Fôlego 100%

11.83 s  Pulando → Caindo
12.08 s  tocou o chão a 7.8 m/s
12.08 s  aterrissagem a 7.8 m/s
12.08 s  Caindo → Correndo
12.35 s  passo, pé direito
12.62 s  passo, pé esquerdo
```

Linha por linha:

1. Estado atual obtido de `get_state()`.
2. Velocidade horizontal real (`get_move_speed()`) e mistura 1D (`get_locomotion_blend()`).
3. Movimento local (`get_local_movement()`): frente `+1.00` é corrida plena, `−0.70` é recuo; direita `−1.00` é passo
   lateral à esquerda.
4. Taxa de giro do modelo (`get_turn_rate()`) em graus por segundo (positivo à esquerda); volta a `0` assim que se
   alinha.
5. Estado no chão com ângulo de inclinação (`get_ground_angle()`), ou tempo no ar e velocidade vertical.
6. Contagem de passos, último pé (`get_step_foot()`) e ciclo de marcha (`get_gait_cycle()`), ou "Sem passos" quando
   suprimidos.
7. Porcentagem de fôlego, mais "exausto" enquanto a corrida rápida estiver bloqueada.

Abaixo das linhas de estado, os eventos mais recentes aparecem do mais antigo para o mais novo com carimbos de tempo
decorrido. Enquanto visível, o rótulo remonta o texto a cada quadro; enquanto oculto, pula a formatação do texto, mas
continua armazenando eventos (e imprimindo-os quando `log_events` é `true`).

| Propriedade | Padrão | Significado |
|---|---|---|
| `character` | — | `GroundCharacter` a monitorar (usa o pai por padrão se vazio; seguro reatribuir em tempo de execução) |
| `history_size` | `6` | Número de eventos recentes exibidos abaixo das linhas de estado (`0` oculta o registro) |
| `log_events` | `false` | Também imprime cada evento em **Output** (Saída) com carimbo de tempo e nome do personagem |
| `include_steps` | `true` | Inclui eventos de alta frequência `stepped` e `stair_taken` |

Métodos: `get_text_now()`, `get_state_lines()`, `get_event_lines()`, `get_state_name(state, translated)`. Os textos na
tela passam por `tr()` para localização; registros em **Output** (Saída) permanecem em inglês.

### Escadas e rampas

**Rampas** são tratadas nativamente por `move_and_slide()`: o corpo sobe superfícies até `floor_max_angle` e para contra
paredes mais íngremes. Com `floor_constant_speed` ativado (como na demo), a velocidade de corrida permanece constante em
rampas.

**Escadas:** uma cápsula rola naturalmente sobre ressaltos apenas até `radius × (1 − cos floor_max_angle)` (0,1 m para
uma cápsula de 0,35 m). Degraus mais altos até `max_step_height` são tratados explicitamente:

- **Subida de degrau:** quando o movimento horizontal (sondado 5 cm à frente) encontra uma parede íngreme demais para
  andar, `GroundCharacter` testa um degrau: sobe até `max_step_height` (limitado por qualquer teto), avança o movimento
  do tick e desce encaixando sobre uma superfície transitável. Um raio verifica que a altura de pouso está no máximo a
  `max_step_height` acima dos pés, rejeitando um bloco de 0,4 m ou rampa íngreme. O corpo sobe no degrau antes de
  `move_and_slide()` estabilizá-lo.
- **Descida de degrau:** se estava no chão antes do tick e ficou no ar depois sem pular, uma verificação para baixo
  encaixa o corpo em chão transitável dentro de `max_step_height`, evitando `left_floor` e queda.
- Cada degrau tratado emite `stair_taken(height)` com a diferença piso a piso (+0,2 m subindo, −0,2 m descendo nas
  escadas da demo).
- Como a base arredondada da cápsula encosta na quina do degrau em um ângulo não transitável um pouco antes de
  ultrapassá-la, a subida de degrau sonda à frente em incrementos de 2 cm, posicionando o corpo alguns centímetros além
  da distância nominal do tick.

Cada degrau leva cerca de um tick de física para vencer a quina, reduzindo brevemente `get_move_speed()` para ~70%
(`HandSway` não é afetado porque lê `get_local_acceleration()`). Para escadarias longas, um colisor de rampa invisível
proporciona o movimento mais suave.

Fisicamente, o corpo sobe de imediato (~0,1 m no tick de contato e o restante nos dois ou três ticks seguintes em um
degrau de 0,2 m). A interpolação de física distribui isso pelos quadros, deixando um breve degrau vertical na tela;
`CharacterHover` faz o modelo deslizar suavemente sobre escadas, e `OrbitCameraRig.height_follow_time` (0,15 s na demo;
veja [Propriedades da câmera](camera.md#propriedades)) suaviza o movimento vertical da câmera.

Mantenha a malha de navegação alinhada às alturas de degrau transitáveis: na demo, **Agents → Max Climb** é 0,3 m,
correspondendo a `max_step_height` (veja
[Camadas de física e navegação](world-and-navigation.md#camadas-de-física-e-navegação)).

### O pulo

A velocidade de decolagem é `v = √(2·g·h)`. No tick da decolagem (incluindo pulos na margem após sair de uma borda
(coyote time)), o corpo recebe `v − g·dt/2` sem gravidade adicional aplicada naquele tick, colocando cada tick
subsequente na parábola exata e tornando a altura do ápice independente da taxa de ticks de física (um `v`
simples ultrapassaria por `v·dt/2`, atingindo 1,064 m em vez de 1 m a 60 Hz). Na demo, um pulo de 1 m dura 0,52 s com
`gravity_scale = 3`.

Enquanto estiver no ar, a condução horizontal continua normalmente. `LedgeGuard` nunca bloqueia pulos — pular de uma
borda é tratado como intencional.

### A queda

O movimento descendente após o ápice de um pulo ou ao sair de uma borda segue um recurso `FallSettings` — seja
`GroundCharacter.fall` ou uma sobrescrita ativa de componente. A subida do pulo sempre usa `gravity_scale`, mantendo
`jump_height` constante independentemente das configurações de queda. Sem `FallSettings`, a gravidade escala
uniformemente por `gravity_scale` sem limite de velocidade. Com `FallSettings`, a gravidade horizontal de áreas ainda se
aplica normalmente e gravidade para cima (como uma corrente ascendente) não é modificada.

| Propriedade | Padrão | Significado |
|---|---|---|
| `gravity_scale` | `0` | Multiplicador de gravidade na descida (valores menores descem mais devagar que a subida do pulo). `0` herda o `gravity_scale` do personagem |
| `max_speed` | 0 m/s | Velocidade descendente terminal (`0` remove o limite) |
| `braking_time` | 0,3 s | Tempo para eliminar 95% da velocidade descendente excedente acima de `max_speed` ao ser lançado para baixo ou ativado no meio da queda (`0` limita imediatamente) |

Componentes sobrescrevem `fall` temporariamente via `set_fall_override(self, settings, priority)` e liberam passando
`null`. Entre múltiplas sobrescritas, vence a maior prioridade (`0` por padrão), desempatando pela fonte registrada mais
recentemente (atualizar as configurações ou a prioridade de uma fonte mantém sua ordem de registro). A propriedade
`fall` do próprio personagem nunca é modificada e retorna automaticamente quando as sobrescritas são liberadas (ou
quando um objeto fonte é liberado da memória). `get_fall_settings()` retorna o `FallSettings` ativo no momento.
`CharacterHover` registra sua sobrescrita de `fall` com prioridade `0` a cada subida (veja
[CharacterHover: A queda](characters.md#a-queda)), de modo que um feitiço de jogabilidade registrado com prioridade `1`
sempre tem precedência.

`touched_floor` e `landed` reportam a velocidade descendente no impacto. Quando `max_speed < landing_min_speed`, pulos
normais emitem apenas `touched_floor` (`landed` dispara apenas se o personagem atingir o chão antes de frear abaixo de
`landing_min_speed`). Definir `fall.max_speed < landing_min_speed` no próprio personagem registra um aviso de
configuração, enquanto `CharacterHover` usa isso intencionalmente na demo para pousos flutuantes suaves. Um `max_speed`
igual a `landing_min_speed` dispara `landed`.

O herói da demo deixa `fall` vazio; seu `CharacterHover` atribui `gdscript/player/player_floating_fall.tres`
(`gravity_scale = 0.5`, `max_speed = 2 m/s`), estendendo um pulo de 1 m para 0,95 s no ar com pouso suave a 2 m/s em vez
de 0,52 s e 7,8 m/s. Corpos personalizados podem chamar `FallSettings.get_next_speed(speed, acceleration, delta)` e
`get_gravity_scale(own)` diretamente.

## Corrida rápida e fôlego

Enquanto `sprint_requested` é `true` e o personagem está ativamente comandado a se mover (por clique, segurar,
BEM + BDM ou BDM + WASD), a velocidade é multiplicada por `sprint_speed_multiplier` e `Stamina` é consumida. Ficar
parado segurando Shift não consome fôlego. Quando o fôlego chega a `0`, o personagem fica exausto e cai para a
velocidade base até o fôlego recuperar até `recover_ratio`, ponto em que a corrida rápida retoma automaticamente se
Shift continuar segurado.

`Stamina` é desacoplada de `GroundCharacter`:

| Propriedade | Padrão | Significado |
|---|---|---|
| `max_value` | `100` | Reserva total de fôlego |
| `recovery_rate` | 12,5 / s | Enche de vazio a cheio em 8 s |
| `recovery_delay` | 1 s | Atraso após o gasto antes de iniciar a recuperação |
| `recover_ratio` | `0.3` | Limiar de recuperação para sair da exaustão (1 s de atraso + 2,4 s de recuperação) |

Métodos: `spend(amount)`, `can_spend()`, `get_ratio()`, `is_exhausted()`, `refill()`. Sinais: `changed(ratio)`,
`exhausted_changed(exhausted)` (consumidos por `StaminaBar` no HUD).

Por padrão, `Stamina` recupera dentro do seu próprio `_physics_process()` (`recovers_by_itself = true`). Um
`GroundCharacter` em `SimulationMode.MANUAL` desativa esse sinalizador e chama `Stamina.advance(delta)` no fim de
`simulate()`, garantindo que ticks de rollback recuperem fôlego deterministicamente. `capture_state(into)`,
`restore_state(from)` e `notify_replayed(before)` capturam e reconciliam o fôlego via `StaminaState`.

## LedgeGuard

Impede que um personagem no chão caminhe para fora de desníveis mais fundos que `max_drop`. `GroundCharacter` chama
`constrain(velocity, delta)` antes de `move_and_slide()`. Se o movimento horizontal do tick deixasse o personagem sobre
um desnível, `LedgeGuard` gira a velocidade para a direção segura mais próxima ao longo da borda e a escala pelo cosseno
do ângulo de giro (combinando com deslizamento em parede). Correr diretamente contra um penhasco para o
personagem.

| Propriedade | Padrão | Significado |
|---|---|---|
| `enabled` | `true` | Ativa a proteção de bordas (desativar limpa imediatamente qualquer restrição ativa) |
| `max_drop` | 0,5 m | Desníveis mais fundos do que isso são bloqueados; desníveis mais rasos podem ser atravessados (apenas desníveis dentro de `GroundCharacter.max_step_height` descem sem cair) |
| `edge_margin` | 0,15 m | Folga horizontal mínima mantida entre o centro do personagem e a borda |
| `margin_probes` | `6` | Raios de sonda igualmente espaçados ao redor do círculo `edge_margin` |
| `probe_height` | 0,5 m | Altura inicial dos raios acima dos pés para detectar rampas ascendentes ou degraus |
| `floor_mask` | `0` | Camadas de física contadas como chão (`0` herda `collision_mask` do corpo) |
| `slide_iterations` | `6` | Passos de bissecção refinando o ângulo de deslizamento (`6` produz precisão de ~1,4°) |

Sinais e métodos em `LedgeGuard`:

- `constraining_changed(constraining)`: emitido quando a proteção começa (`true`) ou para (`false`) de bloquear ou
  deslizar o personagem ao longo de uma borda — útil para animações de equilíbrio, efeitos de apoio na borda ou alertas
  no HUD.
- `is_constraining()`: retorna `true` se a proteção bloqueou ou deslizou o movimento horizontal em seu último tick.
- `reset()`: limpa uma restrição ativa, com `constraining_changed(false)` se `true` tiver sido informado (chamado
  automaticamente por `GroundCharacter` ao decolar em um pulo, em `teleport()` e em `show_state()` numa réplica de
  rede).
- `notify_restored()`, `set_replaying(replaying)`, `notify_replayed()`: chamados por `GroundCharacter` em torno de
  restaurações de estado e replays. Após `restore_state()`, a proteção esquece seu último resultado sem sinal, já que
  nada aconteceu, e `is_constraining()` retorna `false` até a proteção rodar de novo. Durante um replay o sinal fica
  retido; depois dele, e no tick seguinte a uma restauração, o sinal só vem se o resultado diferir do que os ouvintes
  ouviram por último.

O custo de raycast é de 7 raios por tick em terreno aberto e até 98 na borda de um penhasco; zero no ar. Superfícies
transitáveis não devem ser mais íngremes que `floor_max_angle + GroundCharacter.FLOOR_ANGLE_MARGIN`. Definir bits em
`floor_mask` que não estejam em `collision_mask` do corpo dispara um aviso de configuração, pois a proteção trataria
superfícies não sólidas como chão seguro.

## Controle externo e replays

Um controlador externo — como um gravador de replay de entrada ou uma camada de rede com predição do lado do cliente —
pode avançar um `GroundCharacter` um tick de física por vez e retrocedê-lo para um instantâneo anterior.
`GroundCharacter.simulation_mode` escolhe quem conduz o tick de física:

| Modo (`GroundCharacter.SimulationMode`) | Quem avança o tick | Uso típico |
|---|---|---|
| `AUTOMATIC` | `GroundCharacter._physics_process()` | Jogos para um jogador; NPCs no servidor |
| `MANUAL` | Chamador externo via `simulate(delta)` (uma vez por tick, ou várias vezes em um tick durante replay de rollback) | Replays gravados de entrada; personagens jogáveis com predição no cliente e no servidor |
| `REPLICA` | Chamador externo exibe instantâneos recebidos via `show_state(state, delta, snap)` | Réplicas de rede de personagens simulados em outro par |

- **Comandos.** Todo comando de personagem é emitido por `command_given(command, first, second)` com seu nome e até dois
  argumentos `Vector3`: `jump()`, mais os comandos da fonte de movimento ativa (`move_to()`, `steer()`, `stop()`,
  `halt()` e `face()` ao usar `NavigationMoverDrive`). `get_commands()` retorna os comandos suportados e suas aridades
  de vetores, e `apply_command(command, first, second)` reproduz um comando. Registrar os comandos de cada tick junto
  com `sprint_requested` basta para reproduzir a simulação. `jump()` é emitido mesmo quando `can_jump` é `false`: os
  comandos registram a intenção do jogador, e `GroundCharacter` decide se a executa. `teleport()` e
  `CharacterDrive.reset()` são redefinições de estado, não comandos.
- **Instantâneos de estado.** Chame `create_state()` uma vez por compartimento para alocar um `CharacterState`
  reutilizável ajustado à fonte de movimento e à `Stamina` do personagem. `capture_state(into)` copia todos os dados
  mutáveis por tick para `into`: transformação do corpo, velocidade, contato com o chão, temporizadores de pulo e queda,
  fase de passo, guinada visual, `State`, `sprint_requested`, corrida rápida ativa, contadores cumulativos (pulos,
  aterrissagens, degraus, teletransportes), estado da fonte de movimento (`MoverState` incluindo caminho para
  `NavigationMoverDrive`), `StaminaState` e estados dos componentes de tick (como o progresso de subida de
  `CharacterHover`). `restore_state(from)` restaura tudo isso sem mover o corpo nem emitir sinais. Também restaura a
  ordem relativa de ativação das sobrescritas de queda vivas depois que os componentes de tick se reinscrevem, para que
  sobrescritas de prioridade igual se resolvam de forma idêntica; sobrescritas ativadas após o instantâneo continuam
  mais recentes, e sobrescritas liberadas da memória não são ressuscitadas. Um `MoverState` marcado com `path_dirty`
  reconstrói seu caminho no próximo tick.
- **Serialização binária.** `CharacterState.write(buffer, part)` e `read(buffer, part)` serializam instantâneos por um
  `StreamPeerBuffer` em três fatias (`CharacterState.Part`):
  - `FULL`: instantâneo local completo incluindo o caminho de navegação e os IDs de instância das sobrescritas de queda
    vivas (guardados como IDs sem reter referências de objeto), voltado para replays locais de rollback.
  - `OWNER`: correção autoritativa do servidor enviada ao jogador dono do personagem, preservando os dados locais da
    fonte de movimento do cliente e os IDs de instância das sobrescritas de queda (e reutilizando o caminho existente do
    cliente enquanto o destino coincidir). Fatias de rede nunca enviam nem comparam IDs de instância remotos.
  - `VISIBLE`: instantâneo mínimo de apresentação consumido por uma réplica de rede.

  `read()` rejeita buffers truncados, floats não finitos e caminhos com mais de 1024 pontos retornando `false`; como uma
  leitura que falha deixa o destino parcialmente gravado, leia em um `CharacterState` temporário.
  `differs_from(other, position_tolerance)` verifica se a reconciliação da predição é necessária comparando posição,
  velocidade, contato com o chão, estado, corrida rápida, contadores de pulo e teletransporte, destino e fôlego. Por
  desempenho, `MoverState.path` compartilha sua referência de array com `NavigationMover` — sempre atribua um novo array
  em vez de modificar `path` no lugar.
- **Componentes de tick.** Qualquer componente auxiliar que influencia um tick de física — como `CharacterHover`
  aplicando uma sobrescrita de queda e suprimindo passos — registra um `CharacterTickComponent` via
  `add_tick_component(component)` (por exemplo, em `_ready()`). `GroundCharacter` avança os componentes registrados ao
  final de cada chamada a `simulate()` e `show_state()`, encaminha `teleport()` para eles (permitindo que
  `CharacterHover` pule sua animação de subida), adia seus sinais durante replay e armazena o `CharacterComponentState`
  de cada componente em `CharacterState.components`. Após um replay de rollback, um teletransporte emite apenas
  `teleported`, pois o instantâneo restaurado já inclui os efeitos dos componentes. Instantâneos alocados antes de um
  componente ser registrado recebem seu espaço no próximo `capture_state()`. Sem componentes de tick, ticks de rollback
  leriam o estado pós-rollback do componente (por exemplo, uma sobrescrita alternada durante a janela de correção
  causaria erros de predição em cascata).
- **Reconciliação de sinais após replay.** Envolva os ticks de rollback entre `set_replaying(true)` e
  `set_replaying(false)` para que `GroundCharacter`, sua fonte de movimento, `NavigationMover`, `Stamina`, `LedgeGuard`
  e componentes de tick suprimam sinais intermediários. Depois chame `notify_replayed(before)` com o instantâneo
  capturado antes do rollback para emitir as diferenças líquidas de estado: corrida rápida, mudanças de destino, chegada
  ou cancelamento, atualizações de caminho, fôlego, restrição de bordas e `state_changed`. O contato com o chão é
  reconciliado em par — no chão antes e no ar depois emite `jumped` (se o contador de pulos aumentou) mais `left_floor`;
  no ar antes e no chão depois emite `touched_floor` mais `landed` (se o contador de aterrissagens aumentou) — mantendo
  cada `left_floor` pareado com `touched_floor`. Passos não são reemitidos porque já dispararam nos ticks originais. Se
  o contador de teletransportes aumentou, a interpolação de física é redefinida e `teleported` dispara.
- **Réplicas de rede (`REPLICA`).** Um instantâneo `VISIBLE` carrega tudo de que uma réplica remota precisa: posição,
  velocidade horizontal e vertical real, orientação do modelo, estado de contato com o chão, velocidade de queda,
  corrida rápida, `State` e contadores de pulos, aterrissagens (com última velocidade de impacto), degraus (com última
  altura) e teletransportes. Chame `show_state(state, delta, snap)` a cada tick de física para conduzir um personagem
  `REPLICA`. `CharacterState.interpolate(older, newer, weight)` mistura dois instantâneos `VISIBLE` (mantendo `older`
  ao cruzar um teletransporte), e `extrapolate(from, seconds)` projeta brevemente ao longo do chão. A réplica emite os
  mesmos sinais de apresentação de um personagem simulado — corrida rápida, pulo, contato com o chão, aterrissagem,
  degrau, passos baseados em distância, giro do modelo e `state_changed` — e oferece as mesmas consultas (velocidade,
  misturas, movimento e aceleração locais, fase de passo e normal/inclinação do chão). Como eventos discretos usam
  contadores monotônicos, nenhum se perde se um tick isolado do servidor for pulado. Passar `snap = true` ou receber um
  contador de teletransportes maior encaixa a réplica, redefine a interpolação de física e encaixa `CharacterHover`.
- **Regras de chão e fôlego.** Componentes visuais e de depuração (`CharacterHover`, `HandSway`, `CharacterMonitor`)
  consultam `is_on_ground()` e `get_ground_angle()` em vez de `is_on_floor()`, porque um corpo `REPLICA` é posicionado
  diretamente em vez de chamar `move_and_slide()`. No modo `MANUAL`, `GroundCharacter` desativa o laço de física próprio
  de `Stamina` e chama `Stamina.advance(delta)` no fim de `simulate()`, garantindo recuperação determinística do fôlego
  em ticks de rollback.

A simulação é determinística: dados o mesmo `CharacterState` inicial, os mesmos comandos e `sprint_requested`,
`simulate()` produz ticks idênticos. Em `tests/replay_checks.gd`, um herói controlado externamente coincide com um herói
`AUTOMATIC` ao longo de 220 ticks com escadas, corrida rápida e pulos; retroceder e reproduzir recria cada instantâneo e
caminho subsequente dentro de 0,1 mm. A serialização preserva todos os campos na ida e volta, mantém o caminho do
cliente dono em atualizações `OWNER`, rejeita buffers corrompidos e conduz uma `REPLICA` com pulos, aterrissagens,
degraus, corridas rápidas, estados e teletransportes idênticos (com contagem de passos diferindo em no máximo 1).

## Comportamento medido

As suítes de cena em modo headless (`tests/movement_checks.gd`, `tests/character_actions_checks.gd` e
`tests/character_state_checks.gd`) verificam o herói distribuído a 60 ticks de física por segundo:

- Com a velocidade padrão de 5,5 m/s e aceleração de 0,18 s, o herói atinge 95% da velocidade em 0,18 s e freia a partir
  de 95% em ~0,20 s. Mudar o destino durante a frenagem preserva a velocidade, e clicar atrás vira em um arco suave.
- A corrida rápida atinge 8,25 m/s; o fôlego chega à exaustão, recupera além de `recover_ratio` e retoma a corrida
  rápida enquanto Shift permanece segurado.
- Um pulo de 1 m atinge ápice de 1,000 m com ~0,52 s no ar; tanto o buffer de pulo quanto a margem após sair de uma
  borda (coyote time) disparam de forma confiável.
- As escadas de 0,2 m da demo são subidas e descidas sem sair do chão, emitindo `stair_taken` em cada degrau. Um bloco
  de 0,4 m e uma rampa de 50° bloqueiam o avanço. `LedgeGuard` detém corridas diretas contra a borda da plataforma e
  desliza corridas em ângulo ao longo dela enquanto informa `constraining_changed`.
- Com a gravidade de queda 0,5 e velocidade terminal de 2 m/s do `CharacterHover`, o ápice permanece em 1 m enquanto o
  pouso desacelera para 2 m/s (abaixo do limite `landing_min_speed` de 2,5 m/s). Verifique novamente sempre que alterar
  dimensões da cápsula, colisores, configurações da malha de navegação ou recursos de ajuste.

---

*Esta página corresponde ao Iso & Orbit 2.0.1.*

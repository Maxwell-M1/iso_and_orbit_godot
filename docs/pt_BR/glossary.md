<!-- translation of docs/en/glossary.md @ bcb22f4629d4 -->
# Glossário

> Esta é uma tradução do [original em inglês](../en/glossary.md).
> Onde houver diferenças, a versão em inglês é a correta.

[← Índice da documentação](index.md)

Termos conforme usados nesta documentação e na base de código. Os botões do mouse são abreviados em todo o texto como
**BEM** (botão esquerdo do mouse) e **BDM** (botão direito do mouse).

| Termo | Significado |
|---|---|
| **Acompanhamento** | Alinhamento automático da câmera enquanto o alvo corre (`follow_movement`, `follow_pitch`, `follow_zoom`), cada um em sua própria mola suave. Pode aguardar após uma órbita manual com BDM até o alvo parar ou iniciar um novo comando de movimento (`follow_wait_after_rotate`) |
| **Adaptador** | Um addon nomeado `adapter_<one>_to_<other>` que conecta dois addons independentes convertendo a saída de um na entrada do outro, sem que nenhum dependa do outro. Por exemplo, `adapter_click_to_move_to_ground_character` permite que um `NavigationMover` conduza um `GroundCharacter` |
| **Altura do degrau** | Altura máxima de degrau subida e descida sem pular nem perder contato com o chão: 0,3 m (`GroundCharacter.max_step_height`) |
| **Aparência** | Veja **Aparência do herói** |
| **Aparência do herói** | Um dos dez modelos selecionáveis do personagem do jogador, alternados por índice iniciado em 1 via `CharacterAppearance` |
| **Aproximação sob oclusão** | Modo opcional do `CameraArm` (`pull_in_on_occlusion`) que aproxima a câmera para a frente de obstáculos que encobrem o alvo |
| **Aquecimento** | Quadros extras renderizados atrás da `LoadingScreen` após carregar um nível para compilar shaders e estabilizar a física (`LevelHost.warmup_frames`, 3 por padrão) |
| **Aviso de ação** | `ActionPrompt`: a dica de tecla e o rótulo traduzido na parte inferior da tela para a área ou o objeto utilizável junto ao qual o herói está (como "Teletransporte: …" em uma plataforma ou "Puxar a alavanca" junto a uma alavanca); quando vários se sobrepõem, o de maior prioridade e, entre iguais, o mais próximo. Pressionar E (`interact`) ou clicar no aviso confirma apenas essa ação; sair dele exibe o próximo |
| **Aviso de configuração** | Ícone de aviso exibido ao lado de um nó no painel **Scene** (Cena) quando a configuração está incompleta ou inválida (como referência de nó ausente, nó-pai incorreto ou ação ausente no **Input Map** (Mapa de Entrada)). Os componentes reavaliam automaticamente e limpam o aviso assim que corrigido |
| **BDM** | Botão direito do mouse |
| **BEM** | Botão esquerdo do mouse |
| **Braço** | `CameraArm`: nó filho de `OrbitCameraRig` que posiciona `Camera3D` ao longo do eixo local +Z, encurta para evitar geometria próxima e opcionalmente aplica transparência gradual ao alvo de perto |
| **Buffer de pulo** | Margem antes de aterrissar durante a qual um comando `jump()` fica enfileirado e dispara ao tocar o chão (0,12 s por padrão) |
| **Ciclo de marcha** | Ciclo de caminhada/corrida de dois passos normalizado para `[0, 1)` (`GroundCharacter.get_gait_cycle()`), guiado pela distância percorrida no chão em vez do tempo |
| **Clique** | Pressionamento de BEM solto antes de expirar `hold_delay`. O personagem corre por um caminho de navegação até o ponto do chão amostrado no momento do clique |
| **Comando** | Intenção discreta enviada a um personagem pela entrada do jogador, IA ou script: `jump()`, além dos comandos da fonte de movimento ativa (`move_to`, `steer`, `stop`, `halt`, `face`). Emitido por `GroundCharacter.command_given` com um nome e até dois vetores, e reproduzido via `apply_command()` |
| **Condução direta** | Movimento direto em uma direção sem busca de caminho (`NavigationMover.steer()`), usado por padrão ao segurar BEM |
| **Configurações de queda** | `FallSettings`: escala de gravidade na descida, velocidade máxima de queda e tempo de frenagem aplicados após o ápice do pulo ou ao sair de uma borda. A subida do pulo não é afetada |
| **Conjunto de níveis** | `LevelSet`: vários níveis carregados simultaneamente, cada um em seu próprio mundo 3D dentro de um `SubViewport`, usado por um servidor de rede quando jogadores ocupam níveis diferentes |
| **Controlador de deslocamento** | `NavigationMover`: converte comandos (`move_to`, `steer`, `stop`, `halt`, `face`) em velocidade horizontal a cada tick de física sem mover o corpo diretamente |
| **Corpo exclusivo da câmera** | Corpo físico na camada 3 (`camera`): bloqueia `CameraArm` sem afetar cliques com BEM, geração da malha de navegação nem movimento de personagens |
| **Corrida rápida (sprint)** | Correr mais rápido (×1,5 por padrão) enquanto Shift estiver segurado ou ativado, consumindo `Stamina` |
| **Curva brusca** | Mudança de direção mais rápida que `OrbitCameraRig.sharp_turn_speed` (360°/s por padrão), como uma meia-volta: o acompanhamento automático da câmera ignora ângulos intermediários e retoma na nova direção |
| **Deslocamento lateral** | Modo das teclas BDM + WASD (`KeysMode.SIDESTEP`): o personagem continua olhando para a frente da câmera enquanto se move para os lados ou recua |
| **Dimensões** | `StaticProp.dimensions`: tamanho de um objeto sólido em metros nos seus eixos locais, redimensionando malha e colisão em conjunto. `0` em um eixo preserva o tamanho original das peças filhas |
| **Direção de deslocamento** | Direção horizontal de movimento (`NavigationMover.get_heading()`) |
| **Estado do personagem** | Estado de locomoção de alto nível (`GroundCharacter.State`): `IDLE`, `RUNNING`, `SPRINTING`, `JUMPING` ou `FALLING` (lido por `get_state()`, notificado por `state_changed`) |
| **Estrutura principal** | Cena persistente de nível superior do jogo (`gdscript/main.tscn` com `main.gd`) que mantém `LevelHost`, `PlayableHero`, `UiRoot` e `LoadingScreen` |
| **Exausto** | Estado após `Stamina` chegar a `0`: a corrida rápida permanece bloqueada até o fôlego recuperar até `recover_ratio` (30% por padrão) |
| **Flutuação** | Modo visual de flutuação (`CharacterHover`): eleva o modelo acima do chão e desliza suavemente sobre degraus enquanto o corpo de colisão caminha normalmente. Por padrão, suprime passos e aplica configurações de queda mais lentas |
| **Fôlego** | Recurso da corrida rápida (`Stamina`): drena durante a corrida rápida e recupera após `recovery_delay` |
| **Fonte de movimento** | `CharacterDrive` (`GroundCharacter.drive`; em inglês, *drive*): o componente que fornece velocidade horizontal e orientação a cada tick de física. `NavigationMoverDrive` é a fonte de movimento nativa que envolve `NavigationMover` |
| **Giro no lugar** | Mudança instantânea de direção a partir do repouso quando a velocidade está abaixo de `LocomotionSettings.pivot_speed` (1 m/s por padrão) |
| **Guinada (yaw)** | Rotação horizontal da câmera em torno do eixo vertical do mundo (+Y) |
| **Herói jogável** | `PlayableHero` (`gdscript/player/playable_hero.tscn`): prefab completo do herói controlado pelo jogador, reunindo `Character`, nós de entrada, `OrbitCameraRig`, `CameraArm`, `Camera3D`, `ClickMarker` e `NavigationPathView` |
| **Hospedeiro de níveis** | `LevelHost`: nó que gerencia o nível ativo e troca níveis atrás de uma tela de carregamento enquanto o herói jogável e a UI permanecem fora do nível |
| **Inclinação vertical da câmera (pitch)** | Ângulo vertical de visão da câmera. Armazenado como radianos negativos no código (olhando para baixo) e exibido em graus positivos como "Inclinação para baixo" na janela de configurações da demo |
| **Interpolação de física** | Renderização suave de corpos físicos entre ticks de física na taxa de quadros do monitor (`physics/common/physics_interpolation`) |
| **Legendas** | Falas temporizadas de personagens exibidas com o nome de quem fala na parte inferior da tela (`SubtitleDisplay`) |
| **Limites** | Camada de física 4 (`bounds`): paredes invisíveis nos limites do nível. Personagens colidem com elas, enquanto os raycasts de clique com BEM e o `CameraArm` as atravessam |
| **Local** | `PointOfInterest`: área de gatilho que exibe uma notificação de descoberta ("Descoberto: …") na primeira vez que o jogador entra nela |
| **Malha de navegação** | `NavigationMesh` caminhável gerada a partir de colisores do nível na camada de física 1 (mais limites da camada 4 onde configurado) e armazenada na cena de cada nível |
| **Manter a mira** | Mover o cursor oculto junto com o mundo enquanto BEM está segurado e a câmera gira, mantendo a mira sobre o mesmo ponto no chão (`keep_aim_on_camera_turn`) |
| **Marcador** | `ClickMarker`: anel exibido no chão no destino clicado, opcionalmente alinhado à normal da superfície |
| **Margem após sair de uma borda (coyote time)** | Intervalo de tolerância após caminhar para fora de uma borda durante o qual `jump()` ainda funciona (0,1 s por padrão) |
| **Mistura de locomoção** | `GroundCharacter.get_locomotion_blend()`: velocidade normalizada para mistura de animações 1D — `0` parado, `1` correndo, `2` em corrida rápida |
| **Modo de simulação** | `GroundCharacter.SimulationMode`, que escolhe quem avança o tick de física: o próprio personagem (`AUTOMATIC`), um chamador externo via `simulate()` (`MANUAL`) ou reprodução de instantâneos para uma réplica de rede (`REPLICA`) |
| **Modo Virar** | Modo das teclas BDM + WASD (`KeysMode.TURN`): o personagem gira para olhar na direção do movimento |
| **Nível inicial** | Nível de partida colocado sob `LevelHost` e indicado em `initial_level`: `shared/world/levels/world/world.tscn` (chamado Vale Verde na demo) |
| **Objeto sólido** | Objeto sólido de nível com raiz `StaticProp`: movido pela raiz e redimensionado uniformemente via `dimensions` |
| **Olhar em volta** | Pressionar BDM enquanto segurar BEM já está guiando o herói rumo ao cursor: BDM orbita a câmera enquanto o personagem mantém seu rumo (`look_around_while_held`). Pressionar BDM primeiro (ou ambos dentro de `hold_delay`) guia pela direção da câmera |
| **Orientação** | Direção para a qual o modelo do personagem olha, independente da direção de deslocamento ao andar de lado ou recuar (`NavigationMover.get_facing()`) |
| **Patrulha** | Personagem autônomo que percorre uma rota `Path3D`, aguarda entre ciclos e para ao ser bloqueado (`PatrolController`) |
| **Ponto de entrada** | `SpawnPoint`: marcador de chegada nomeado em um nível; todo nível fornece um ponto de entrada `default` |
| **Portal** | `LevelPortal`: área que leva a outro nível; as plataformas de teletransporte da demo são portais |
| **Pré-visualização no editor** | Configuração de tempo de execução visualizada diretamente no editor do Godot: visão inicial da câmera, modelo e nome da patrulha, título da placa do portal e tamanho de `StaticProp`. As pré-visualizações nunca são salvas nos arquivos `.tscn` |
| **Proteção contra quedas de bordas** | `LedgeGuard`: detém um personagem diante de desníveis maiores que `max_drop` (0,5 m por padrão) ou desliza o movimento em ângulo ao longo da borda |
| **Raio do agente** | Margem horizontal mantida pela malha de navegação gerada ao redor de obstáculos: 0,5 m (mais larga que a cápsula de colisão de 0,35 m do personagem) para manter caminhos afastados das quinas |
| **Replay** | Reexecução de comandos gravados a partir de um instantâneo `CharacterState` restaurado dentro de um único tick de física com sinais adiados (`restore_state()`, `set_replaying()`, `notify_replayed()`) |
| **Réplica de rede** | Personagem no modo `GroundCharacter.SimulationMode.REPLICA` guiado por instantâneos externos (`show_state()`) em vez de física local, como um jogador remoto ou um NPC simulado pelo servidor no cliente. Emite os mesmos sinais e consultas de apresentação que um personagem simulado |
| **Rota** | Curva `Path3D` em um nível percorrida por `PatrolController` |
| **Segurar** | Pressionamento de BEM mantido por mais tempo que `hold_delay`, fazendo o personagem seguir o cursor (ou a direção da câmera quando combinado com BDM) |
| **Silhueta** | Contorno com preenchimento plano desenhado onde obstáculos encobrem o personagem (`OccludedSilhouette`) |
| **Superfície do chão** | `GroundSurface`: resultado de detecção de chão caminhável retornado por `GroundCharacter.get_ground_surface()`, trazendo `position`, `height`, `normal`, `collider` em coordenadas do mundo e `get_slope_angle()` |
| **Tela de carregamento** | `LoadingScreen`: sobreposição em tela cheia exibida nas transições de nível, com último quadro desfocado, título do destino, barra de progresso e dicas de controle |
| **Teletransporte** | Reposicionamento instantâneo sem desfoque de movimento, picos de aceleração ou arrasto da câmera (`GroundCharacter.teleport()`, `PlayableHero.teleport()`) |
| **Tempo para segurar** | Limiar que separa um clique com BEM de segurar BEM: 0,2 s (`PointClickMoveInput.hold_delay`) |
| **Tick de física** | Um passo da simulação física (`_physics_process`); 60 ticks por segundo por padrão (`physics/common/physics_ticks_per_second`) |
| **Viajante** | Corpo autorizado a acionar um `LevelPortal`: qualquer nó em `traveller_group` (`player` por padrão, verificado por `LevelPortal.is_traveller()`) |
| **Zoom** | Valor normalizado de `0` (mais perto) a `1` (mais longe) que controla em conjunto o comprimento do braço da câmera e o pitch base |

---

*Esta página corresponde ao Iso & Orbit 2.0.1.*

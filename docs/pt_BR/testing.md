<!-- translation of docs/en/testing.md @ 238d6faea8b0 -->
# Testes

> Esta é uma tradução do [original em inglês](../en/testing.md).
> Onde houver diferenças, a versão em inglês é a correta.

[← Índice da documentação](index.md)

A suíte de testes executa a demo em modo headless com eventos reais de entrada e física real, comparando os resultados
medidos com as tolerâncias esperadas.

```bash
godot --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd
```

Substitua `godot` pelo seu executável do Godot 4.7.2 ou 4.8. No Windows, use a compilação `_console.exe`: a comum se
desvincula do terminal, então você não vê saída nem recebe código de retorno. Em um clone novo, importe o projeto uma
vez antes — no editor ou via `godot --headless --path . --import`.

Você pode chamar o executável pelo caminho completo sem adicioná-lo ao `PATH` (no PowerShell, preceda um caminho entre
aspas com `&`):

```powershell
& 'C:\path\to\Godot_console.exe' --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd
```

Para executar apenas suítes específicas (por exemplo, ao editar código de câmera ou entrada), passe trechos de nome
depois de `--`:

```bash
godot --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd -- camera input
```

O executor encerra com código `1` se alguma verificação falhar ou se ocorrer qualquer erro ou aviso inesperado da engine
ou de script, exibindo ao final as contagens de aprovadas/reprovadas por suíte.

## Pacotes de addons

Uma execução completa começa pelas verificações de pacotes; para rodar apenas elas, use
`godot --headless --path . --script res://tests/run_checks.gd -- package`. O grafo de dependências confere cada
`module.json` (ID, tipo, versão, dependências: sem ciclos, sem entradas não usadas, um adaptador depende exatamente dos
dois addons independentes do seu nome) com as referências tipadas e os caminhos literais `res://` e `uid://` nos
arquivos do addon. Em seguida, cada addon é copiado para um projeto novo apenas com suas dependências declaradas e
importado, e todo arquivo `.gd`, `.tscn` e `.tres` nele precisa carregar (scripts não abstratos e cenas precisam poder
ser instanciados); os dois addons de cada adaptador também são carregados juntos sem esse adaptador. A própria demo é
verificada sem sua parte de rede: uma cópia do projeto sem o addon `network`, sem os addons que dependem dele, sem
`gdscript/network/` e sem as verificações de rede é importada, todo arquivo `.gd`, `.tscn` e `.tres` nela precisa
carregar, a cena de inicialização precisa iniciar o jogo sem rede e a janela de configurações precisa ocultar sua aba
**Rede**. Controles negativos confirmam que as verificações detectam referências não declaradas, recursos ausentes e
qualquer referência ao addon de rede deixada na demo. Os projetos isolados e seus logs são gravados em
`.godot/package-checks/`; uma execução aprovada os remove.

As verificações de pacotes e de carregamento de níveis iniciam processos filhos do Godot com o executável que roda as
verificações. Para executá-los por outro lançador, defina `ISO_ORBIT_TEST_GODOT_COMMAND` para o processo de teste como
um array JSON com o executável seguido de seus argumentos de prefixo; o executor acrescenta os argumentos do Godot. O
lançador precisa repassar o código de retorno do Godot e manter sua saída e seu arquivo de log.

Cenas geradas e fixtures de configuração vão para um diretório próprio de cada processo de teste em
`.godot/check-fixtures/`.

## Suítes

As suítes executam na ordem declarada em `tests/run_checks.gd`, compartilhando uma única cena principal. Use filtros
específicos durante a iteração e rode a suíte completa antes de integrar alterações entre sistemas.

| Suíte | Cobertura principal |
|---|---|
| `movement_checks.gd` | Aceleração, frenagem, troca de destino, giro, destinos alcançáveis e inalcançáveis, rotas ao redor de obstáculos, rampas, bordas e `NavigationMover.get_distance_left()` (logo após `move_to()`, a distância em linha reta até o novo destino, nunca o que resta do caminho antigo) |
| `world_checks.gd` | Navegação no terreno da demo, áreas `PointOfInterest` (incluindo isolamento entre mundos via `own_world_only`), colisões de NPCs dos marcos e fila de aparências do herói |
| `hero_look_checks.gd` | Troca das dez aparências do herói, posicionamento de equipamentos, `OccludedSilhouette` e `HandSway` |
| `character_actions_checks.gd` | Corrida rápida (sprint) e cansaço, entrada `HOLD`/`TOGGLE`, remapeamento e soltura de modificadores, buffer de pulo, margem após sair de uma borda (coyote time), substituições de queda, sinais do personagem e `CharacterSounds` |
| `character_state_checks.gd` | Avisos de configuração, consultas de estado e animação, `GroundSurface` e `get_ground_normal()`/`get_ground_angle()`, `LedgeGuard.constraining_changed`/`is_constraining()`, degraus e encostas, teletransporte, `CharacterHover`, interpolação, `Engine.time_scale = 0` e `CharacterMonitor` (incluindo troca de `character` em execução) |
| `replay_checks.gd` | Simulação externa determinística `MANUAL`, gravação e replay de comandos, captura e restauração de instantâneos dentro de 0,1 mm, reconciliação pareada de contato com o chão, `LedgeGuard` após um estado restaurado e ticks reproduzidos (nenhum sinal na restauração, depois apenas uma mudança em relação ao último informado), componentes de tick de `CharacterHover`, serialização binária (`FULL`/`OWNER`/`VISIBLE`, rejeição de buffers corrompidos), reprodução de instantâneos `REPLICA` (incluindo consultas de inclinação do chão) e um `CharacterMonitor` sob seu personagem conectando-se uma única vez |
| `drive_checks.gd` | Implementação própria de `CharacterDrive`, escalonamento de corrida rápida/mistura, reinicialização no teletransporte, limpeza sem vazamento do estado da fonte de movimento, avisos de `NavigationMoverDrive` e diagnósticos de migração de `GroundCharacter.mover` legado |
| `input_checks.gd` | Clique com BEM vs. segurar BEM, ordem de pressionamento de BEM/BDM, modos `STEER` e `FOLLOW_POINT`, `hold_ended`/`is_holding()` (também quando uma soltura e um novo pressionamento chegam entre dois ticks), `get_hold_steer()`/`hold_steer_changed` para cada tipo de segurar, modos de teclas BDM + WASD, captura e ocultação do cursor, `cancel()`, `ClickMarker` alinhado à inclinação e ações ausentes no **Input Map** (Mapa de Entrada) |
| `camera_checks.gd` | Órbita com BDM (`rotating_changed`), zoom na roda do mouse, acompanhamento em diferentes taxas de quadros/ticks, proteções contra curvas bruscas e corridas rumo à câmera, espera pós-órbita, cliques com BEM sem interrupção, alinhamento de pitch/zoom/altura, perfis de enquadramento (curvas que correspondem às configurações do rig, qualquer domínio de curva, remoção durante o jogo, curvas vazias salvas) e `snap()` |
| `camera_arm_checks.gd` | Folga contra paredes e obstáculos, máscaras de colisão, `ignored_groups`, aproximação sob oclusão opcional, `get_fade()` e limpeza de transparência ao trocar `fade_target` em execução (trocar `fade_target` durante a transparência torna o novo alvo transparente na hora e o antigo opaco) |
| `settings_window_checks.gd` | Ciclo de pausa e foco, todas as abas de configurações, mapeamento de propriedades em `SettingsApplier`, a lista de perfis da câmera (incluindo um perfil que deixou de existir), bloqueio de controles dependentes, escala da interface, **Redefinir tudo** e fechar/salvar |
| `image_settings_checks.gd` | Predefinições Clássico (1.3.0) e Atual, clonagem privada de ambiente, ajustes manuais durante pausa, controles bloqueados, memória de aba e rolagem, redefinição, persistência, valores inválidos e troca de nível |
| `graphics_settings_checks.gd` | Padrões base de projeto/viewport, todos os controles de viewport/RenderingServer/sol, bloqueios de FSR/TAA/superamostragem, mesclagem de cascatas de sombras e início do esmaecimento, redefinição e troca de nível |
| `localization_checks.gd` | Cobertura de tradução em todos os arquivos `.po`, preservação de marcadores `{action}`, troca de idioma ao vivo, formatação de ações remapeadas para todas as 12 ações, dicas/janelas abertas/dicas de carregamento e catálogos de UI de rede |
| `debug_panels_checks.gd` | Caminhos nos dados, formatos, unidades e cores de avaliação; espaços de largura fixa que mantêm o tamanho do painel em qualquer idioma da interface; leitura só enquanto visível e redesenho só quando algo muda; tamanhos de texto em pixels da tela em qualquer escala da interface e uma única configuração de tamanho para todos os painéis; os valores da engine; uma ação de alternância compartilhada; avisos de layout; gráficos, tabelas e finais de registro; pré-visualizações de layouts; o dock; nenhum ciclo entre os scripts do pacote |
| `updates_checks.gd` | Comparação semver em simulações do GitHub e da Godot Asset Store, tratamento de erros, marcador da aba **Atualizações** e checagem opcional na inicialização (offline, sem chamadas de rede) |
| `level_checks.gd` | Busca de `SpawnPoint` e reservas para vários corpos via `find_free_place()`, avisos de ação, a dissolução do herói antes de a plataforma viajar e sua volta inteiro quando a viagem falha ou ninguém a responde, uma troca cancelada que devolve a interface, os controles e o aviso de ação, progresso e posse de pausa de `LoadingScreen`, trocas em thread, preservação do estado do herói, recuperação de falhas, transições retidas e canceladas, isolamento multimundo de `LevelSet` e `let_input_through()` |
| `level_load_leak_checks.gd` | `tests/boot_probe.gd` inicia a demo em um processo separado e sai assim que o jogador pode mover o herói. `tests/level_load_probe.gd` carrega cada nível separadamente com `LevelSet` e `LevelHost`. Ambos os testes detectam erros, avisos e recursos que permanecem na memória ao sair. [Problemas conhecidos](known-issues.md#arquivos-do-projeto) |
| `things_checks.gd` | Alavanca e braseiro (E, modificadores, clique com BEM, alcance, `user_group`, estado direto em réplica), seus corpos sólidos (móveis e redimensionáveis por instância, bloqueando o movimento manual), aproximações da alavanca por oito lados que param fora de sua base sem oscilar, caminhos de navegação que deixam espaço para a cápsula, rotas definidas ao redor do braseiro e ao redor da alavanca de leste a oeste e ao longo da outra diagonal, avisos de ação priorizados de alavanca + portal e o veleiro em circuito na Ilha Solitária, cujos padrões se movem com ele |
| `cursors_checks.gd` | Preparação de `CursorStyle` (16–256 px limitados, recortes de `AtlasTexture`, os pixels exatos de imagens de cursor sem perdas, escala de hotspot), escala da tela (o DPI da tela no Windows, pontos lógicos do macOS) e sua mudança, um controlador movido para outro pai, avanço estático/animado de `CursorController`, `fps`/`loop`, reinício na troca de forma, tratamento de formas duplicadas e avisos de configuração |
| `interactables_checks.gd` | Elegibilidade e recusas de `Interactable`, restauração não destrutiva de `material_overlay`, descoberta dinâmica de malhas, prioridade/oclusão/supressão/atualização com cursor parado em `InteractablePointer`, ativação imediata/à distância/perseguição/cancelamentos/alcance em `ClickToInteract`, modos de interação e destaque próximo, a viagem pelas plataformas até o Pátio de interação e de volta, todas as 8 estações dele, nós movidos para outro pai, a configuração do painel de depuração, `InteractableDebugView` em mundo vazio e 130 invariantes aleatórias com semente |
| `patrol_checks.gd` | Patrulhas do Cavaleiro e do Patrulheiro, amostragem por **Bake Interval** da curva, esperas em ponto de rota e ciclo, detecção frontal de bloqueio (`state_changed`, `get_blocker()`, `blocked_long_enough`), giro de `PatrolActor` para olhar quem bloqueia, as falas do Cavaleiro, que mantêm sua fileira enquanto o aviso para falar com ele aparece e some, rotas fornecidas por script e avisos de vínculo ausente |
| `editor_authoring_checks.gd` | `LocomotionSettings` compartilhado/substituído, `SettingsApplier.use_saved_settings`, `initial_level`, avisos de configuração, redimensionamento integral/materiais/âncoras animadas de `StaticProp`, alternância do ângulo de acompanhamento da câmera e o editor de enquadramento (geometria da vista, arrasto, adição e remoção de pontos, dados de desfazer, o controle deslizante de prévia) |
| `resource_checks.gd` | Conformidade de `shared/` com [shared/README.pt_BR.md](../../shared/README.pt_BR.md): nenhum recurso que nada fora dos testes usa, nenhum material de malha encoberto por uma sobrescrita, modelos `.glb` sem imagens, modelos importados sem alterações internas, materiais nomeados dos modelos do mundo vinculados aos arquivos `.tres` correspondentes na importação, referências (inclusive nas configurações de importação dos modelos) apenas na direção `levels/` → `props/` → `materials/` → `textures/` e `shaders/`, nenhuma referência de `shared/` a `gdscript/` exceto as citadas em [Problemas conhecidos](known-issues.md#arquivos-do-projeto), texturas `.webp` com lados em potência de dois dentro dos limites de tamanho, com compressão VRAM, mipmaps e importação correta de mapas normais, e no máximo 30 arquivos `.tres` em `shared/world/materials/`; em todo o projeto, cenas e recursos só têm chaves de metadados conhecidas |

Verificações de regressão nessas suítes também exercitam áreas de interação de prefabs autônomos independentes de
`dimensions` de `StaticProp`, desconexão imediata de callbacks de navegação ao sair do host, cancelamentos no meio da
transição e reuso de host retido, um host de nível ou conjunto de níveis liberado no meio da carga retomando a carga do
carregador, transferências de host de portal, reconstruções de `NavigationMover` desconectado após mudanças de mapa,
reservas de pontos de entrada rotacionados/deslocados (também para uma base futura explícita), ordenação de
substituições de queda com mesma prioridade em replays e serialização, interagíveis removidos no mesmo quadro em
que foram adicionados, e limpeza de pausa/foco de `UiRoot` fora da árvore.

Ao testar configurações de entrada e câmera, comece com `-- movement character_actions input camera settings_window`
(`camera` casa tanto com `camera_checks` quanto com `camera_arm_checks`). Passar nos testes deste repositório não
verifica a transferência no seu próprio projeto — sempre execute também os
[passos de verificação da transferência](integration.md#transferindo-o-herói-da-demo-para-o-seu-projeto) no projeto de
destino.

## Taxas de física e suítes opcionais

As suítes `movement`, `character_actions`, `character_state`, `replay` e `drive` também passam com Jolt Physics a 25
ticks de física / 60 quadros por segundo e a 60 / 240, bem como com `GodotPhysics3D` a 60 / 60. Todas as verificações
derivam a duração dos ticks de `Engine.physics_ticks_per_second` e aguardam transições em tempo de jogo.

Para testar uma configuração alternativa de física, feche o editor do Godot primeiro e crie um arquivo temporário
`override.cfg` na raiz do projeto:

```ini
[physics]
common/physics_ticks_per_second=25
```

Execute com `--fixed-fps 60 -- movement character_actions character_state replay drive` (para 60 / 240, use `60` e
`--fixed-fps 240`; para `GodotPhysics3D`, adicione `3d/physics_engine="GodotPhysics3D"` em `[physics]` com
`--fixed-fps 60`). Exclua `override.cfg` antes de reabrir o editor para que ele não altere as configurações iniciais do
editor.

`replay`, `net_character`, `net_prediction`, `net_choice` e `net_command` também passam tanto em Jolt quanto em
`GodotPhysics3D` a 60 / 60, 25 / 60, 60 / 240 e 60 / 20 (`--fixed-fps 20`, executando 3 ticks por quadro).

Suítes de pacotes opcionais ficam registradas em `OPTIONAL_SUITES` dentro de `tests/run_checks.gd` e executam
automaticamente sempre que seus arquivos estiverem presentes (omitir um addon opcional pula apenas suas suítes):

| Suíte | Cobertura principal |
|---|---|
| `net_transport_checks.gd` | Latência, perda de pacotes, jitter, duplicatas, rajadas e quedas em `LoopbackNetwork` (com semente/reproduzível), handshake em 3 vias, limpeza de conexões meio abertas, recusa por pool cheio, códigos de desconexão, reinícios silenciosos e limites de tamanho |
| `net_session_checks.gd` | Validação de pacotes, nomes únicos, entrada/lotado/versão incompatível/saída/parada, enlaces unidirecionais e corridas de reconexão em 20 sementes de rede ruim, a contagem regressiva sobre um enlace que continua unidirecional, um erro de protocolo do cliente que encerra seu compartimento imediatamente, uma saída no mesmo tick em que uma reconexão envia a saudação, uma instância anterior do jogo recusada quando uma mais nova já assumiu seu compartimento, retorno após falha via `NetReturnFile` (um retorno que nunca chega ao servidor mantém o arquivo), uma sessão retirada da árvore pelo próprio sinal no meio de um tick, precisão da tabela de jogadores, coordenação de pausa no host/modo solo e dados e registro de depuração (taxas por segundo, perdas pelos números de pacote, totais, valores prontos para JSON e o registro de 128 linhas) |
| `net_enet_checks.gd` | `ENetTransport` real em `127.0.0.1`: entradas, recusas, réplicas de rede, 40 objetos móveis, transporte portador/passageiro, replicação dono vs. observador, fluxos de entrada por tick, comandos ordenados e criptografia DTLS (validação, clientes verificados/inseguros, carga útil máxima de 1200 bytes, rejeição por incompatibilidade e retorno após falha) |
| `net_world_checks.gd` | `NetWorld` do servidor: validação do catálogo e hash de esquemas, transformações/parâmetros pré-árvore, criações em lote, remoções aninhadas, donos/épocas, notificações reentrantes, liberações manuais, ciclo de vida de espaços, visibilidade e conclusão/cancelamento de `NetOperation` |
| `net_world_random_checks.gd` | 50 cenários fuzz com semente de 240 ticks exercitando entradas/quedas, mutações aleatórias, liberações manuais de nós e reinícios de servidor, verificando paridade árvore/registro e ordem estrita de notificações de criação/remoção |
| `net_stream_checks.gd` | Todos os tipos de propriedade, quantização, envolvimento de ângulo/período, rejeição de corrupção, RTT/tick de exibição, deltas confiáveis, objetos efêmeros, visões que não guardam nada de objetos que já não existem, réplicas de rede, interpolação e corte de teletransporte, sincronização delta de arquivos de cena, trocas de dono, orçamentos de interesse, portadores, codecs próprios, adoção do herói e resumos de identidade |
| `net_stream_random_checks.gd` | 50 cenários fuzz com semente de 600 ticks e 4 clientes sob latência, jitter, perda, duplicatas, quedas, falhas/reconexões de clientes, orçamentos apertados de banda e relógios rápidos de cliente, verificando paridade de réplicas, resumos de identidade, entrega de comandos e predição no cliente |
| `net_command_checks.gd` | Validação da tabela compartilhada de comandos, execução ordenada em enlaces com perda, recusas por época obsoleta/propriedade/excesso, recuperação de atraso na rede e limitação de entrada em relógio rápido |
| `net_character_checks.gd` | `adapter_ground_character_to_network` entre mundos isolados de servidor e cliente: replicação de patrulha de NPC (passos, pulos, aterrissagens, estados), replicação de movimento do jogador + fôlego, travamentos/tempos limite de entrada, quadros de entrada malformados, limites de rajada e adoção/estacionamento do herói |
| `net_prediction_checks.gd` | Predição do herói no cliente sobre rede loopback no mesmo processo (in-process loopback) e ENet real: corridas sem correção sob jitter/perda, correção de obstáculo exclusivo do servidor com suavização visual, replays de condução/pulo/subida de flutuação no meio da correção, elevadores móveis, quedas de pacotes, teletransportes silenciosos e transferência do herói parado |
| `net_choice_checks.gd` | Preferências replicadas do jogador (como `jump_height`, aparência, flutuação): validação no servidor, recusas por política com replay de rollback, alternâncias no meio da correção, campos exclusivos do dono, padrões de herói adotado e isolamento de recursos compartilhados |
| `net_levels_checks.gd` | `adapter_levels_to_network`: espaços de `LevelSet`, carregamentos compartilhados, viagem de portal multijogador com posicionamento em vaga livre, transições retidas de `LevelHost` no cliente sem pausar, desconexões por tempo limite/divergência e passagem de entrada em `NetConnectionOverlay` |
| `net_travel_checks.gd` | Viagem solo e em grupo por portal em `DemoTravelPolicy`, recusas de portal inválido, `STAYS_ON_LEVEL` só ao jogo do jogador (recusa, dentro do nível, um nível que não pode ser carregado), caminhos `uid://`, limpeza de níveis vazios, ida e volta via ENet e indicadores de desconexão `DemoLostBadges` |
| `net_travel_random_checks.gd` | 30 cenários fuzz com semente de viagem em rede ruim verificando paridade árvore/registro, retenção de itens exclusivos do dono entre viagens e convergência estabilizada de nível e réplicas |
| `net_overlay_checks.gd` | Estados de `NetConnectionOverlay` (conectando, conectado, contagem regressiva de queda com reserva de RTT, motivos de encerramento), cliques no botão **Sair** durante pausa (ignorando Space (Espaço)/Enter) e reinício por **OK** |
| `net_demo_objects_checks.gd` | `DemoNetGame` e `DemoUsePolicy`: checagem de versão, sincronização de alavanca/braseiro validada pelo servidor (uso próximo e clique à distância no cliente), sincronização do giro para olhar quem bloqueia em réplica de patrulha (`look_offset`), réplica do veleiro em circuito e replicação de aparência/escolhas do herói |
| `net_demo_checks.gd` | Testes ponta a ponta de `DemoNetServer`, `DemoNetClient`, `DemoNetLauncher`, `DemoNetHost`, `DemoNetTls` e `DemoBoot` via ENet e transporte em memória: entrada de dois jogadores e pilares de luz, observação via Tab (sincronizando `CameraArm.fade_target`, `CharacterMonitor.character` e transparência de `DemoLostBadges`; os controles continuam desligados durante a observação mesmo quando uma viagem por plataforma recusada traz o herói de volta; a câmera volta quando o jogador observado vai para o nível que este jogo ainda está carregando), alavanca e viagem por portal (o herói se dissolve primeiro, e uma viagem recusada pelo servidor o traz de volta), faixa de desconexão/reconexão, aviso opcional de DTLS na primeira execução/recuperação de erro/entrada criptografada, pausa de host solo, o painel de depuração de rede com F3 e fallback de inicialização sem rede |

## Como os testes se comportam

- Os testes rodam com os padrões e nunca sobrescrevem `user://settings.cfg`. Os testes de configurações gravam seus
  próprios arquivos dentro de `.godot/`, e fixtures geradas, como o `drive-old-hero.tscn` do teste de migração da fonte
  de movimento, vão para o diretório do processo atual em `.godot/check-fixtures/`.
- NPCs em patrulha ficam pausados em todas as suítes, exceto `patrol_checks.gd`, para não interferirem em rotas não
  relacionadas.
- Os testes de corrida, giros, saltos e desvio de obstáculos precisam de espaço livre. Na primeira chamada a
  `_strip()`, o script `check_suite.gd` cria um piso plano com malha de navegação própria longe do nível. Assim, a
  disposição dos objetos do nível não interfere nas medições. Se um objeto do nível ocupar essa área, o teste falha
  e informa o caminho do objeto. O script remove o piso ao fim do conjunto de testes.
- Cada verificação limpa suas mutações e redefine `Engine.time_scale = 1.0`, passando tanto na execução completa quanto
  isoladamente.
- Um gancho `OS.add_logger()` conta todos os erros e avisos inesperados da engine ou de script como falhas de teste, a
  menos que estejam explicitamente delimitados por `expect_error()` / `take_expected_errors()`.
- Quando uma asserção falha, a suíte imprime, uma vez por verificação, os dados de depuração
  (`NetSession.get_debug_facts()`, em JSON) e o registro do protocolo (`get_debug_log()`) de cada sessão de rede na
  árvore; as suítes de rede aleatórias imprimem ambos junto com o primeiro problema encontrado.
- Sob `--fixed-fps`, `_physics_process()` drena uma tarefa do pool de trabalho por tick para evitar avisos da fila de
  tarefas do Jolt (veja [Problemas conhecidos: Testes](known-issues.md#testes)).
- Um cão de guarda de 600 s em tempo real reprova suítes travadas sem falsos positivos provocados pelo tempo acelerado
  de `--fixed-fps`.
- Antes de encerrar, o executor libera a cena principal e aguarda 0,1 s para que o servidor de áudio libere as
  reproduções em tempo real sem relatar objetos `AudioStreamPlayback` vazados.
- Como janelas headless não podem reposicionar o cursor do sistema nem alterar `Input.mouse_mode`, as verificações de
  ocultação do cursor consultam `PointClickMoveInput.is_cursor_hidden()`.
- Os limites são calculados a partir das configurações dos componentes sempre que possível, então ajustar
  `LocomotionSettings` não quebra os testes por si só.

## Verificações no editor

O comportamento `@tool` do editor não pode rodar em modo headless; teste-o dentro do Godot:

1. Abra `tests/editor_tool_checks.tscn` no editor.
2. Selecione a raiz da cena no painel **Scene** (Cena) e clique em **Run Checks** no **Inspector** (Inspetor).
3. Revise **Status** e **Results** no **Inspector** (Inspetor; nenhum dos dois é salvo na cena), a linha de resumo em
   **Output** (Saída) ou `.godot/editor_tool_checks/results.json`.

Essas verificações testam atualizações em tempo real dos avisos de configuração, pré-visualizações não destrutivas de
`OrbitCameraRig`, `StaticProp`, `PatrolActor` e `LevelPortal`, atualizações de objetos herdados, validação do **Input
Map** (Mapa de Entrada) do projeto dentro do editor e pré-visualizações de subclasses não `@tool` de `CameraArm`. Todas
as cenas temporárias ficam em `.godot/editor_tool_checks/` (limpa a cada execução).

## Escrevendo uma verificação

Adicione um método `_check_…` a uma suíte existente e registre-o em `_checks()`, ou crie um novo
`tests/<topic>_checks.gd` estendendo `check_suite.gd` e registre-o em `SUITES` (ou `OPTIONAL_SUITES` para addons
opcionais) em `tests/run_checks.gd`. Auxiliares compartilhados em `check_suite.gd`:

| Auxiliar | Finalidade |
|---|---|
| `_teleport(position)` | Teletransporta o herói, interrompe o movimento e estabiliza por alguns ticks |
| `_run_until_arrived(target, max_time)` | Comanda `move_to(target)` e registra duração, velocidades, distância e ticks parado |
| `_check_route(title, from, to, max_time)` | Verifica chegada dentro do prazo sem travar e altura exata do piso em alvos alcançáveis |
| `_ticks(count)`, `_frames(count)`, `_wait_until(condition, max_ticks)` | Espera determinística por ticks de física ou quadros |
| `_send_key()`, `_send_button()`, `_send_motion()` | Injeta eventos reais de entrada do Godot |
| `_expect(condition, what)` | Registra e imprime uma asserção de sucesso ou falha |
| `_error_count()` | Contagem atual de erros e avisos inesperados da engine e de scripts |
| `_tree.call(&"expect_error", substring)`, `_tree.call(&"take_expected_errors")` | Métodos do executor para liberar e conferir logs de erro esperados |
| `_tree.call(&"get_errors_since", count)` | Método do executor que devolve mensagens de erro inesperadas registradas após `count` |
| `_find_non_finite(found)` | Vasculha nós 3D da cena principal atrás de transformações com `INF`/`NAN` |
| `_same_values(a, b)` | Se dois arrays contêm os mesmos valores, um a um; ao contrário de `==` entre arrays, um `NAN` nunca corresponde a um `NAN` |
| `_median()`, `_min()`, `_max()`, `_first_time_at_most()` | Estatísticas resumidas sobre métricas amostradas |

Nunca referencie classes que dependam do autoload `Settings` como tipos estáticos dentro de scripts de teste — os testes
compilam antes de existirem os globais de autoload. Obtenha o nó via `_tree.root.get_node(^"Settings")` e use acesso não
tipado.

---

*Esta página corresponde ao Iso & Orbit 2.0.0.*

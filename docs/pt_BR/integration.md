<!-- translation of docs/en/integration.md @ f84c5c1ef50c -->
# Usando no seu projeto

> Esta é uma tradução do [original em inglês](../en/integration.md).
> Onde houver diferenças, a versão em inglês é a correta.

[← Índice da documentação](index.md)

Comece pelo herói jogável montado se quiser o movimento e a câmera da demo em outro projeto. Pegue addons avulsos se já
tiver seu próprio controlador de personagem ou precisar apenas da câmera. Todos os pacotes são classes GDScript comuns
(`class_name`): nenhum plugin de editor precisa ser ativado e nenhum autoload `Settings` é necessário.

| Objetivo | Comece aqui |
|---|---|
| Herói completo com entrada e câmera | [Transferindo o herói da demo para o seu projeto](#transferindo-o-herói-da-demo-para-o-seu-projeto), depois [escolha uma configuração](configurations.md) |
| Câmera orbital para um personagem existente | [Apenas a câmera](#apenas-a-câmera) |
| Movimento do projeto com seu próprio modelo de personagem | [Clicar para mover com o corpo pronto](#clicar-para-mover-com-o-corpo-pronto), depois [use seu próprio modelo](systems/characters.md#usando-seu-próprio-modelo-com-o-herói-jogável) |
| Movimento com navegação para controlador próprio ou IA | [Seu próprio corpo](#seu-próprio-corpo) e [Comandando o controlador de deslocamento](#comandando-o-controlador-de-deslocamento) |

Os caminhos de arquivo abaixo são relativos à raiz do projeto (ao lado de `project.godot`); `res://` refere-se a essa
mesma raiz no Godot. Mantenha os caminhos de pasta fornecidos durante sua primeira integração funcional.

## Os addons

| Addon | Classes | Requisitos |
|---|---|---|
| `orbit_camera` | `OrbitCameraRig`, `CameraArm` | Ações `camera_rotate`, `camera_zoom_in`, `camera_zoom_out` no **Input Map** (Mapa de Entrada); camadas de física para `CameraArm` |
| `click_to_move` | `LocomotionSettings`, `GroundMotion`, `NavigationMover`, `MoverState`, `PointClickMoveInput`, `ClickMarker`, `NavigationPathView`, `PatrolController` | Uma `NavigationRegion3D` gerada no nível (sem ela, o controlador de deslocamento recai em movimento em linha reta). Para entrada do jogador: qualquer `Camera3D` e ações `move_to_cursor`, `camera_rotate`, `move_forward`, `move_back`, `move_left`, `move_right` |
| `ground_character` | `GroundCharacter`, `CharacterDrive`, `GroundSurface`, `CharacterState`, `CharacterDriveState`, `CharacterTickComponent`, `CharacterComponentState`, `FallSettings`, `LedgeGuard`, `Stamina`, `StaminaState`, `CharacterActionInput`, `CharacterSounds`, `HandSway`, `CharacterHover`, `DampedSpring`, `CharacterAppearance`, `CharacterMonitor`, `StaminaBar` | Uma `CharacterDrive` (`NavigationMoverDrive` do adaptador abaixo ou uma fonte de movimento própria). Para teclas: ações `sprint` e `jump`. Para áudio: seus próprios arquivos ou `shared/audio/character/`. Para `HandSway` e `CharacterAppearance`: modelos voltados para −Z com ponto de encaixe da mão |
| `occluded_silhouette` | `OccludedSilhouette` (com shaders e materiais) | Nenhum — funciona em qualquer modelo 3D |
| `points_of_interest` | `PointOfInterest`, `DiscoveryToast` | Corpo do jogador no grupo `player` em uma camada de física vista pelas áreas |
| `interactables` | `Interactable`, `InteractablePointer`, `InteractableDebugView` | Camada de física dedicada (camada 5 por padrão) para volumes clicáveis de `Interactable` e uma `Camera3D` ativa |
| `cursors` | `CursorStyle`, `CursorBinding`, `CursorController` | Apenas a engine. Vincule assets `CursorStyle` aos espaços `Input.CursorShape` em `CursorController` |
| `ui_screens` | `UiRoot`, `UiScreen`, `FpsCounter`, `InputNames`, `ActionTexts` | Ação nativa `ui_cancel`; `toggle_settings` para abrir uma janela por tecla. A formatação de teclas lê o **Input Map** (Mapa de Entrada) |
| `debug_panels` | `DebugPanel`, `DebugPanelLayout` e seus widgets, `DebugPanelStyle`, `DebugPanelDock` | Apenas a engine. Uma origem para cada painel: um nó, a engine ou `set_data()`; o plugin do editor só para as pré-visualizações no editor |
| `levels` | `LevelHost`, `LevelSet`, `LevelPortal`, `SpawnPoint`, `LoadingScreen` | Apenas a engine. Corpo viajante no grupo `player` em uma camada de física vista pelos portais |
| `network` | `NetSession`, `PlayerSlot`, `NetSessionSettings`, `NetReturnFile`, `NetTransport`, `ENetTransport`, `LoopbackNetwork`, `NetWorld`, `NetSpace`, `NetKinds`, `NetSchemaRegistry`, `NetSchema`, `NetProperty`, `NetStateCodec`, `NetInputSource`, `NetPredictor`, `NetOperation`, `NetEvent`, `NetConnectionOverlay` | Apenas a engine. `NetSession` deve estar na árvore de cenas (executa em ticks de física); servidor e clientes devem compartilhar taxa de ticks de física, tipos, esquemas e comandos. Os clientes carregam e descrevem (`describe_space()`) os níveis anunciados pelo mundo |
| `adapter_click_to_move_to_ground_character` | `NavigationMoverDrive`, `NavigationMoverDriveState` | `click_to_move` + `ground_character`: conecta `NavigationMover` a `GroundCharacter` |
| `adapter_click_to_move_to_interactables` | `ClickToInteract` | `click_to_move` + `interactables`: leva o personagem pela navegação até interagíveis clicados e os ativa ao chegar |
| `adapter_ground_character_to_network` | `GroundCharacterNetCodec`, `GroundCharacterNetInput` | `ground_character` + `network`: replica o estado de `GroundCharacter` para réplicas de rede e transmite/prediz a entrada do jogador |
| `adapter_levels_to_network` | `NetLevels`, `NetLevelLoad` | `levels` + `network`: expõe níveis de `LevelSet` do servidor como espaços do mundo e sincroniza transições de `LevelHost` no cliente (regras de viagem ficam no código do jogo, ex. `gdscript/network/demo_travel_policy.gd`) |

Cada pasta de addon inclui seus próprios `README.md`, `module.json` e `LICENSE`. Addons independentes nunca dependem uns
dos outros — apenas pacotes `adapter_<one>_to_<other>` dependem dos dois addons indicados no nome. Copie cada pasta de
addon por inteiro: classes internas referenciam umas às outras por tipo, e arquivos não usados não custam nada. Mantenha
as pastas sob `res://addons/iso_orbit/<addon>/` porque cenas e materiais incluídos referenciam assets irmãos por
caminho; para realocar um addon depois, mova-o pelo painel **FileSystem** (Arquivos) para que o Godot reescreva os
caminhos internos.

Os widgets de HUD (`StaminaBar`, `DiscoveryToast`, `FpsCounter`) procuram entradas `theme_type_variation`
correspondentes em `shared/ui/ui_theme.tres` e recaem no tema padrão do Godot caso ele não exista.

Arquivos específicos da demo ficam fora de `addons/` porque ligam a demo entre si: `gdscript/settings/game_settings.gd`,
`gdscript/ui/settings/` (veja [Configurações](#configurações)), `gdscript/ui/ui_root.tscn`,
`gdscript/player/playable_hero.tscn` (veja [O herói jogável](#o-herói-jogável)), `gdscript/ui/action_prompt.tscn`,
`gdscript/main.gd` e `gdscript/demo/settings_applier.gd`.

Os objetos interativos de exemplo são a alavanca e o braseiro (scripts em `gdscript/things/`, prefabs em
`shared/world/levels/world/brazier/`), os NPCs em patrulha (`gdscript/npc/`) e o barco (`gdscript/things/boat.tscn`).
Cada objeto interativo anexa um `Interactable` reutilizável (`addons/iso_orbit/interactables/`) que valida a
elegibilidade e emite `interacted(actor)` quando confirmado; a estrutura escolhe o portal ou `Interactable` próximo de
maior prioridade e menor distância (com histerese e desempate pela direção do olhar) e o passa para
`ActionPrompt.show_for(source, text, arguments)`, que retraduz ao trocar de idioma e emite `confirmed(source)` com E ou
com um clique com BEM. Copie-os como referência — nenhum addon depende deles.

## Apenas a câmera

Funciona com qualquer alvo `Node3D` e requer apenas `addons/iso_orbit/orbit_camera/`.

1. Adicione um `Node3D` com `orbit_camera_rig.gd` como irmão do alvo (não como filho dele).
2. Adicione um filho `Node3D` com `camera_arm.gd` e um filho `Camera3D` sob o braço.
3. No **Inspector** (Inspetor), atribua `target` do suporte ao corpo em movimento e `arm` ao nó do braço. Ative
   **Camera3D → Current** na câmera pelo **Inspector** (Inspetor). Opcionalmente, atribua `fade_target` do braço à raiz
   do modelo que deve ficar transparente de perto (ou deixe vazio).
4. Adicione as ações de câmera no **Input Map** (Mapa de Entrada) e as camadas de física de
   [Configuração do projeto](project-setup.md).

Mantenha o suporte, o braço, a câmera e todos os seus ancestrais com **Transform → Scale** em `(1, 1, 1)` e deixe a
transformação local da `Camera3D` na identidade (`CameraArm` a controla em execução). Ajuste o enquadramento pelas
propriedades do suporte em vez da escala dos nós.

Você pode omitir `CameraArm` e colocar `Camera3D` diretamente sob `OrbitCameraRig` se não precisar de colisão com
obstáculos. Como o suporte executa em `_process()` usando `target.get_global_transform_interpolated()`, ative **Project
→ Project Settings → General → Physics → Common → Physics Interpolation** (Projeto → Configurações do Projeto → Geral →
Física → Comum → Interpolação de Física; sob **Advanced Settings** / Configurações Avançadas) sempre que o alvo se mover
em ticks de física. Detalhes: [Câmera](systems/camera.md).

## Clicar para mover com o corpo pronto

Copie `addons/iso_orbit/click_to_move/`, `addons/iso_orbit/ground_character/` e
`addons/iso_orbit/adapter_click_to_move_to_ground_character/`.

1. Gere uma `NavigationMesh` para o seu nível: selecione `NavigationRegion3D` no painel **Scene** (Cena) e clique em
   **Bake NavigationMesh** (Gerar NavigationMesh) na **barra de ferramentas da viewport 3D**, ajustando raio do agente e
   subida máxima ao seu personagem (veja
   [Camadas de física e navegação](systems/world-and-navigation.md#camadas-de-física-e-navegação)).
2. Crie um `CharacterBody3D` com `ground_character.gd`, uma `CollisionShape3D`, um nó `Visual` contendo seu modelo
   voltado para −Z e estes filhos: `NavigationMover` (`Node` com `navigation_mover.gd`), `Drive` (`Node` com
   `navigation_mover_drive.gd`, apontando sua propriedade `mover` para `NavigationMover`) e, opcionalmente, `LedgeGuard`
   e `Stamina`. Atribua `drive`, `visual`, `ledge_guard` e `stamina` em `GroundCharacter` no **Inspector** (Inspetor).
3. Atribua um recurso `LocomotionSettings` a `NavigationMover.settings`, ou deixe vazio para os padrões do script.
4. Adicione um `Node` com `point_click_move_input.gd` em qualquer ponto da cena e atribua suas propriedades `mover` e
   `camera`.
5. Opcionalmente, adicione um `Node` com `character_action_input.gd` e atribua sua propriedade `character` para corrida
   rápida (sprint) e pulo.

`gdscript/player/player.tscn` traz exatamente essa montagem, além de `CharacterSounds`, `HandSway`, `CharacterHover`
(desativado por padrão, com `player_floating_fall.tres`), `CharacterAppearance` e `OccludedSilhouette`. Instancie-o e
remova as partes de que não precisar. Erros de configuração geram avisos na inicialização, e a ausência de `drive` ou
`Drive.mover` exibe um aviso de configuração em tempo real no painel **Scene** (Cena).

## O herói jogável

`gdscript/player/playable_hero.tscn` empacota o herói completo controlado pelo jogador: `Character` (`player.tscn`, no
grupo `player`), `PointClickMoveInput`, `CharacterActionInput`, `OrbitCameraRig` + `CameraArm` + `Camera3D`,
`ClickMarker` e `NavigationPathView`, já conectados por cena e por script. Instancie-o uma vez na cena principal como
irmão dos seus níveis (nunca dentro de um nível). Seu script (`playable_hero.gd`) usa apenas classes dos addons:

- `place_at(marker, turn_camera = true)` e `teleport(place, facing = Vector3.ZERO, turn_camera = true)` cancelam a
  entrada ativa do mouse, reposicionam o personagem sem solavanco (`GroundCharacter.teleport()`), opcionalmente alinham
  a rotação horizontal da câmera e ajustam a câmera imediatamente. Passar `turn_camera = false` preserva a rotação atual
  da câmera (como na inicialização da demo).
- Definir `controls_enabled = false` cancela a entrada ativa do mouse e desativa movimento, corrida rápida e pulo,
  mantendo ativa a órbita da câmera e permitindo que qualquer caminho já iniciado por clique termine (chame
  `hero.mover.stop()` para frear ou `hero.mover.halt()` para parar na hora). A pausa da árvore de cenas é separada.
- Referências tipadas de nós: `character`, `mover`, `input`, `actions`, `camera_rig`, `camera_arm`, `camera`,
  `click_marker`, `path_view`, além de `sounds`, `appearance`, `hover` e `silhouette`.

Para usar seu próprio modelo, duplique `playable_hero.tscn` e troque `Character`, ou monte os nós manualmente. A única
conexão de sinal exigida para o acompanhamento da câmera é `PointClickMoveInput.run_requested` →
`OrbitCameraRig.end_follow_wait` (para encerrar a espera pós-órbita em um novo comando de movimento). As demais conexões
mostram, alinham à inclinação e ocultam `ClickMarker` (conexões originadas dentro da instância de `Character` são feitas
em `playable_hero.gd` para que salvar a cena do herói nunca as perca; veja
[Conexões feitas na cena](architecture.md#conexões-feitas-na-cena)). Não conecte `hold_pending_changed` a
`set_follow_paused()` (como faziam versões anteriores à 1.3.0). Mantenha `CameraRig.sharp_turn_speed` em metade de
`LocomotionSettings.turn_speed` ou menos (`PlayableHero` emite um aviso na inicialização quando ela não está abaixo de
`turn_speed`).

## Transferindo o herói da demo para o seu projeto

Use o Godot 4.7.2 ou 4.8 com Jolt Physics e o renderizador Forward+ para corresponder à configuração testada da demo.
Verifique o herói transferido em um nível de teste mínimo primeiro; só então substitua modelos, níveis e ajustes
pelos seus.

1. **Copie as pastas necessárias nos caminhos originais.** Copie estas pastas para a raiz do seu projeto (ao lado de
   `project.godot`) sem renomeá-las:
   - `addons/iso_orbit/click_to_move/`, `addons/iso_orbit/ground_character/`,
     `addons/iso_orbit/adapter_click_to_move_to_ground_character/`, `addons/iso_orbit/orbit_camera/` e
     `addons/iso_orbit/occluded_silhouette/`;
   - `gdscript/player/`: a cena do herói jogável, a cena do personagem, o script do herói e os recursos de configuração
     do personagem;
   - `shared/characters/`: os dez modelos do herói, seus cajados e livros, e todos os materiais de personagem
     (`materials/` e `materials/looks/`, autocontidos sem dependências externas de materiais);
   - `shared/audio/character/`: sons de passos, pulo, aterrissagem e corrida rápida.

   Inclua os arquivos `.uid` e `.import` irmãos para que as cenas resolvam scripts, materiais e áudio tanto por UID
   quanto por caminho. Não copie `.godot/`: o editor recria seu cache automaticamente. Se quiser outra organização de
   pastas depois, copie primeiro nos caminhos originais, abra o projeto e mova os arquivos pelo painel **FileSystem**
   (Arquivos) para que o Godot atualize as referências internas.

2. **Configure Project Settings (Configurações do Projeto).** Abra **Project → Project Settings** (Projeto →
   Configurações do Projeto) e ajuste os itens abaixo (veja [Configuração do projeto](project-setup.md) para a
   referência completa de atalhos e camadas):
   - Aba **Input Map** (Mapa de Entrada): adicione `move_to_cursor`,
     `camera_pan`, `camera_pan_modifier`, `camera_pan_drag`, `camera_rotate`, `camera_zoom_in`,
     `camera_zoom_out`, `move_forward`, `move_back`, `move_left`, `move_right`, `sprint` e `jump` (use eventos de tecla
     física para WASD). Qualquer ação ausente registra um erro na inicialização e deixa aquele atalho inativo.
   - **General → Navigation → 3D → Default Cell Height** (Geral → Navegação → 3D → Altura de Célula Padrão;
     `navigation/3d/default_cell_height`): defina como `0.025` para coincidir com a altura de célula da malha de
     navegação no passo 4. O mapa de navegação e cada `NavigationMesh` atribuída a ele devem usar o mesmo tamanho e
     altura de célula.
   - **General → Physics → Common → Physics Interpolation** (Geral → Física → Comum → Interpolação de Física;
     `physics/common/physics_interpolation`): ative **Advanced Settings** (Configurações Avançadas) no canto superior
     direito da janela e então marque essa opção para que a câmera acompanhe suavemente a posição interpolada do
     personagem.
   - **General → Physics → 3D → Physics Engine** (Geral → Física → 3D → Engine de Física; `physics/3d/physics_engine`):
     selecione `Jolt Physics` (o backend testado; alterar essa opção reinicia o editor).
   - **Camadas de física** (opcionalmente nomeie-as em **General → Layer Names → 3D Physics** / Geral → Nomes das
     Camadas → Física 3D): importam os números das camadas, não os nomes. `Character` fica na camada 2 e colide com as
     camadas 1, 2 e 4; raycasts de clique com BEM leem a camada 1; `CameraArm` colide com as camadas 1 e 3. Coloque
     pisos e paredes do nível na camada 1 ou ajuste essas máscaras na sua cópia de `playable_hero.tscn`.

3. **Monte um nível de teste sob `NavigationRegion3D`.** Crie uma nova cena 3D (raiz `Node3D` chamada `Game`), adicione
   um filho `NavigationRegion3D` e coloque estes filhos sob `NavigationRegion3D`:
   - `Ground`: um `StaticBody3D` com camada de colisão 1 (**Inspector → CollisionObject3D → Collision → Layer**), uma
     `CollisionShape3D` usando `BoxShape3D` de 20 × 1 × 20 m e uma `MeshInstance3D` com `BoxMesh` equivalente,
     posicionado em `(0, -0.5, 0)` para que o topo caminhável fique em Y = 0.
   - `Obstacle`: um `StaticBody3D` na camada de colisão 1 com `BoxShape3D` e `BoxMesh` de 2 × 2 × 2 m, posicionado em
     `(0, 1, -4)` para bloquear o caminho reto de `(0, 0, 4)` até `(0, 0, -8)`.
   - Degrau de teste opcional: um `StaticBody3D` na camada 1 com uma caixa de 3 × 0,2 × 3 m em `(5, 0.1, 0)`.

   Adicione uma `DirectionalLight3D` a `Game`. Uma `MeshInstance3D` sozinha não tem colisão física.

4. **Crie e gere a malha de navegação.** Selecione `NavigationRegion3D` no painel **Scene** (Cena). Em
   **NavigationRegion3D → Navigation Mesh** no **Inspector** (Inspetor), escolha **New NavigationMesh** (Novo
   NavigationMesh), clique no novo recurso para expandi-lo e defina estas propriedades:

   | Grupo → propriedade no Inspector | Valor no nível de teste | Motivo |
   |---|---|---|
   | **Geometry → Parsed Geometry Type** | `Static Colliders` | Gera a malha a partir da mesma geometria de colisão que detém o corpo |
   | **Geometry → Collision Mask** | Camada 1 | Inclui chão e obstáculo, exclui o herói na camada 2 |
   | **Agents → Radius** | `0.5 m` | Folga ao redor do raio de 0,35 m da cápsula do herói |
   | **Agents → Height** | `1.8 m` | No mínimo a altura total da cápsula; confira em relação ao teto mais baixo |
   | **Agents → Max Climb** | `0.3 m` | Coincide com `GroundCharacter.max_step_height` |
   | **Agents → Max Slope** | `40°` | Fica abaixo do limite de 45° de `floor_max_angle` do corpo |
   | **Cells → Cell Height** / **Cell Size** | `0.025 m` / `0.25 m` | Coincide com `default_cell_height` para boa resolução em degraus |
   | **Filters → Walkable Low Height Spans** | **Ligado** (`true`) | Exclui áreas de piso com altura livre menor que **Agents → Height** |

   Confirme que `Ground` e `Obstacle` são filhos de `NavigationRegion3D`, clique em **Bake NavigationMesh** (Gerar
   NavigationMesh) na **barra de ferramentas da viewport 3D** (no topo do editor 3D enquanto `NavigationRegion3D` está
   selecionado) e salve a cena. Os níveis pré-calculados da demo usam altura de agente de 1,75 m com **Walkable Low
   Height Spans** desativado; em níveis novos com tetos, use a altura completa de 1,8 m e mantenha o filtro ativado. A
   malha de navegação apenas planeja caminhos e não substitui colisões físicas: sem um caminho válido, `NavigationMover`
   recai em movimento em linha reta e não contorna paredes (veja
   [Camadas de física e navegação](systems/world-and-navigation.md#camadas-de-física-e-navegação)).

5. **Instancie o herói e adicione um marcador de entrada.** No painel **Scene** (Cena), instancie
   `gdscript/player/playable_hero.tscn` como irmão de `NavigationRegion3D` e dê o nome `Hero`. Adicione um `Marker3D`
   chamado `Spawn` em `(0, 0, 4)`. Mantenha **Transform → Scale** de `Hero` em `(1, 1, 1)` e confirme que
   `Hero/CameraRig/CameraArm/Camera3D` tem **Camera3D → Current** ativado no **Inspector** (Inspetor). Sua árvore de
   cenas mínima deve ficar assim:

   ```text
   Game (Node3D)
   ├── NavigationRegion3D
   │   ├── Ground (StaticBody3D com CollisionShape3D e MeshInstance3D)
   │   └── Obstacle (StaticBody3D com CollisionShape3D e MeshInstance3D)
   ├── Hero (instância de playable_hero.tscn)
   ├── Spawn (Marker3D)
   └── DirectionalLight3D
   ```

   Anexe este script a `Game` e execute a cena:

   ```gdscript
   extends Node3D

   @onready var hero: PlayableHero = $Hero


   func _ready() -> void:
       hero.place_at($Spawn, false)
   ```

   Passar `false` mantém a rotação horizontal inicial de 45° da câmera; omita (ou passe `true`) para alinhar a câmera
   atrás da direção −Z de `Spawn`. Sempre mova ou teletransporte o personagem por `PlayableHero.place_at()` ou
   `PlayableHero.teleport()`. O nó raiz `Hero` é um contêiner estacionário e não acompanha o corpo; leia a posição do
   jogador no mundo por `hero.character.global_position`.

6. **Verifique todos os controles antes de personalizar.** Dê um clique com BEM no chão perto de `(0, 0, -8)` atrás do
   obstáculo: o herói deve contorná-lo e parar no ponto clicado (role a roda do mouse para baixo para afastar a câmera
   se precisar). Segure BEM: o herói deve guiar diretamente em direção ao cursor e frear ao soltar. Teste órbita com
   BDM, zoom na roda do mouse, BDM + WASD, Shift e Space (Espaço). Com o `LocomotionSettings` fornecido, a velocidade
   base é 5,5 m/s, a velocidade em corrida rápida é 8,25 m/s, a altura do pulo é 1 m e o degrau opcional de 0,2 m é
   subido sem pular. Verifique os painéis **Debugger** (Depurador) e **Output** (Saída) quanto a ações ausentes,
   recursos ausentes ou avisos de configuração.

Sem o sistema de configurações da demo, a cena do herói copiada usa os padrões definidos nela: `TURN` para ambos os
modos de teclas com BDM, acompanhamento de câmera e alinhamento de pitch/altura desligados, flutuação desligada, sons de
corrida rápida desligados e aparência 8 (Necromante). Veja [Configurações do herói](configurations.md) para os caminhos
exatos dos nós, camadas padrão e predefinições de controle prontas.

### Solução de problemas na transferência

| Sintoma | Verifique primeiro |
|---|---|
| Classe global ou recurso ausente | Confirme que todas as cinco pastas de addons e as pastas de assets foram copiadas nos caminhos originais e aguarde o Godot terminar a importação |
| O herói cai através do chão | Confirme que o `StaticBody3D` do piso tem uma `CollisionShape3D` na camada de física 1; uma `MeshInstance3D` sozinha é apenas visual |
| Cliques com BEM não fazem nada | Verifique `move_to_cursor` no **Input Map** (Mapa de Entrada), **Camera3D → Current**, `PlayerInput.camera` e `PointClickMoveInput.ground_mask`; confira se nenhum `Control` visível intercepta a entrada do mouse |
| O herói anda contra a parede em vez de contorná-la | Confirme que os colisores são filhos de `NavigationRegion3D`, verifique as camadas de navegação na região e em `NavigationMover` e inspecione a malha gerada na viewport 3D |
| O caminho cruza um degrau que o herói não consegue subir | Iguale **Agents → Max Climb** a `GroundCharacter.max_step_height`, use **Cells → Cell Height** fino, gere a malha novamente e teste a geometria real de colisão |
| Edições da cena somem na inicialização | Um `SettingsApplier` copiado pode sobrescrever propriedades a partir de `user://settings.cfg`: desative `use_saved_settings` ou remova `SettingsApplier`, do qual o herói independente não precisa |
| A câmera gira de forma inesperada após editar o movimento | Compare `LocomotionSettings.turn_speed` com `OrbitCameraRig.sharp_turn_speed` (mantenha `sharp_turn_speed` em metade de `turn_speed` ou menos); veja [Ajustes sem quebrar a configuração](configurations.md#ajustes-sem-quebrar-a-configuração) |

Observações:

- Os addons e `playable_hero.gd` registram tipos globais via `class_name` (`GroundCharacter`, `NavigationMover`,
  `OrbitCameraRig`, `PlayableHero` e as classes listadas em [Os addons](#os-addons)). Se o seu projeto já definir uma
  classe com o mesmo nome, renomeie uma das duas.
- Ao mudar `LocomotionSettings.turn_speed`, mantenha `CameraRig.sharp_turn_speed` em metade de `turn_speed` ou menos;
  caso contrário, uma meia-volta em direção à câmera pode ser interpretada como curva lateral. `PlayableHero` registra
  um aviso na inicialização se `sharp_turn_speed` não for estritamente menor que `turn_speed`.
- Nem o autoload `Settings` nem a janela de configurações são obrigatórios. O HUD (`StaminaBar`, `DiscoveryToast`) não
  faz parte de `playable_hero.tscn`: a demo o adiciona em `gdscript/main.tscn` (veja a nota sobre tema em
  [Os addons](#os-addons)).
- Todos os modelos de personagem e arquivos de áudio são licenciados sob a licença MIT do projeto, junto com o código.

## Níveis

Copie `addons/iso_orbit/levels/`. Coloque um `LevelHost` na sua cena principal com o nível inicial como filho (defina
`initial_level` se o host tiver vários filhos 3D), seu herói jogável como irmão e `loading_screen.tscn`. Conecte os
sinais de `LevelHost` no seu script principal: desative controles em `level_change_started`, posicione o herói em
`spawn` em `level_loaded(level, spawn)`, restaure controles em `level_change_finished` e `level_change_failed` (em caso
de falha, o nível anterior permanece e `level_change_finished` não dispara), e exiba/oculte seu aviso de ação em
`portal_entered` / `portal_exited` (`gdscript/main.gd` implementa esse padrão). Todo nível precisa de um `SpawnPoint`
com `spawn_name = &"default"`; portais são áreas `LevelPortal` que apontam para caminhos de cenas de destino.

Com seu próprio carregador de níveis, leve apenas `PlayableHero` e chame `place_at()` assim que o nível carregar (ou
chame `GroundCharacter.teleport()` em um herói próprio). Detalhes: [Níveis](systems/levels.md).

## Seu próprio corpo

Para manter seu próprio controlador de personagem, copie apenas `addons/iso_orbit/click_to_move/`. O contrato é mínimo:

- Coloque `NavigationMover` como filho direto do seu corpo (`Node3D` ou `CharacterBody3D`); ele lê automaticamente a
  posição do corpo e o mapa de navegação do mundo 3D.
- Chame `mover.compute_velocity(delta)` uma vez por tick de física antes de `move_and_slide()` e aplique seus
  componentes X e Z; `NavigationMover` nunca move o corpo por conta própria.
- Mantenha a velocidade vertical (gravidade, pulos, recuo) no script do seu próprio corpo.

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

Adicione sua própria `CollisionShape3D`, chão, câmera e um filho `Visual` orientado ao longo de −Z (aponte −Z na direção
de `mover.get_facing()` em espaço de mundo para encarar o movimento; `GroundCharacter` trata pais rotacionados e giro
visual suave automaticamente se preferir não escrever isso por conta própria).

`LedgeGuard` é opcional (`addons/iso_orbit/ground_character/`): adicione-o como filho do corpo e chame
`velocity = ledge_guard.constrain(velocity, delta)` antes de `move_and_slide()`. Para corrida rápida, defina
`mover.sprinting = true` para elevar o limite de velocidade por `LocomotionSettings.sprint_speed_multiplier`. Pulo,
fôlego, degraus, sinais de estado e suavização visual ficam sob seu controle.

## Comandando o controlador de deslocamento

Entrada do jogador, IA, cenas de corte ou camadas de rede podem comandar `NavigationMover` pelos mesmos métodos:

| Chamada | Efeito |
|---|---|
| `move_to(point)` | Segue um caminho de navegação até um ponto global (um ponto inalcançável pode terminar no ponto alcançável mais próximo; um caminho vazio recai em movimento reto). Alvos dentro de `retarget_tolerance` (0,1 m) do destino atual pulam a reconstrução |
| `steer(direction, facing = Vector3.ZERO)` | Move diretamente em uma direção horizontal sem busca de caminho até chegar outro comando; passar `facing` olha nessa direção enquanto se move (deslocamento lateral ou recuo) |
| `stop()` | Freia suavemente até parar |
| `halt()` | Zera a velocidade horizontal imediatamente (por exemplo, ao ser atordoado) |
| `face(direction)` | Gira imediatamente a direção de deslocamento e a orientação de um personagem parado (por exemplo, ao surgir) |

Para reposicionar o personagem inteiro sem picos de velocidade, chame `GroundCharacter.teleport(position, facing)`: ele
reinicia imediatamente sua fonte de movimento (`CharacterDrive.reset()`, que para um `NavigationMoverDrive` é
`NavigationMover.reset()`), gira corpo e modelo e ajusta a interpolação. Todo comando de movimento emite
`NavigationMover.command_given(command, first, second)` e pode ser reexecutado via `apply_command()` (veja
[Controle externo e replays](systems/locomotion.md#controle-externo-e-replays)).

Sinais: `destination_changed(point)`, `path_changed`, `arrived`, `destination_cancelled` (abandonado por `steer()` ou
`stop()`), `command_given(command, first, second)`. Consultas: `is_moving()`, `is_steering()`, `has_destination()`,
`get_destination()`, `get_distance_left()`, `get_speed()`, `get_heading()`, `get_facing()`, `get_remaining_path()`.
Detalhes: [Locomoção](systems/locomotion.md).

## Um NPC

Instancie `gdscript/player/player.tscn` (ou sua cena de corpo com `NavigationMover` e `NavigationMoverDrive`), remova os
nós exclusivos do jogador `Silhouette` e `Appearance` e omita todos os nós de entrada: chame `NavigationMover.move_to()`
pela IA (ou anexe `PatrolController`) e conecte-se a `arrived`. Coloque qualquer modelo de personagem da demo sob
`Visual/Hover` como `Model`. Girar o NPC no editor define sua orientação inicial; em execução, use
`GroundCharacter.teleport()` ou `NavigationMover.face()`. Observe que os NPCs parados nos marcos da demo são objetos
`StaticBody3D` em vez de personagens móveis (veja [Lugares e NPCs](systems/world-and-navigation.md#lugares-e-npcs)).

## Configurações

Os componentes do framework nunca leem `Settings` — cada um lê apenas suas propriedades exportadas. Exponha opções no
seu próprio menu escrevendo propriedades quando uma configuração mudar (`gdscript/demo/settings_applier.gd` mostra um
único `match` mapeando chaves para propriedades de nós). Para reutilizar também o sistema de configurações da demo,
copie `gdscript/settings/game_settings.gd`, registre-o como autoload `Settings` em **Project → Project Settings →
Globals → Autoload** (Projeto → Configurações do Projeto → Globais → Autoload), substitua suas chaves e `DEFAULTS` e
reaproveite os controles vinculados em `gdscript/ui/settings/` (veja [UI: Configurações](systems/ui.md#configurações)).

---

*Esta página corresponde ao Iso & Orbit 2.0.1.*

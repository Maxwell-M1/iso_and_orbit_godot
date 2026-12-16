<!-- translation of docs/en/migration-2.0.md @ 73131a1f5b45 -->
# Migrando de 1.3.0 para 2.0.0

> Esta é uma tradução do [original em inglês](../en/migration-2.0.md).
> Onde houver diferenças, a versão em inglês é a correta.

[← Índice da documentação](index.md)

Este guia cobre a atualização a partir do código lançado da 1.3.0 (`d6cacf6`). Duas mudanças do framework exigem
mudanças no código: o vínculo entre `GroundCharacter` e `NavigationMover` (agora `GroundCharacter` recebe uma
`CharacterDrive` (fonte de movimento), e um adaptador separado a conecta ao `NavigationMover`) e, só numa subclasse
GDScript que sobrescreve `LevelHost.change_level()`, o novo quarto argumento do método (passo 6). Os padrões de
movimento existentes e as ações no **Input Map** (Mapa de Entrada) permanecem inalterados.

Todos os caminhos abaixo são relativos à raiz do seu projeto (ao lado de `project.godot`); `res://` refere-se a essa
mesma raiz no Godot. Preserve suas próprias cenas e recursos `.tres` ajustados ao atualizar pastas de addons, faça as
alterações de cena no editor do Godot e salve cada cena depois de reatribuir as referências.

## 1. Atualize as pastas dos pacotes

Para a configuração de personagem de clicar para mover, atualize as duas primeiras pastas de addon e adicione o novo
adaptador:

```text
addons/iso_orbit/click_to_move/
addons/iso_orbit/ground_character/
addons/iso_orbit/adapter_click_to_move_to_ground_character/
```

Copie cada pasta por inteiro — incluindo arquivos `.gd.uid`, recursos, `LICENSE` e `module.json` (que registra ID do
pacote, tipo, versão e dependências explícitas; confira ali a versão de cada pacote). O adaptador declara os dois
pacotes que conecta, e `ground_character` não depende mais de `click_to_move`.

Se você usa apenas `NavigationMover` com seu próprio controlador de corpo, atualize somente `click_to_move` (todos os
métodos de movimento existentes mantêm suas assinaturas). Se o seu personagem já usa código próprio de condução, você
pode implementar `CharacterDrive` diretamente sem adotar `click_to_move` nem o adaptador (veja
[CharacterDrive](systems/locomotion.md#characterdrive-a-fonte-de-movimento-do-personagem)).

## 2. Conecte cada GroundCharacter existente por uma fonte de movimento

`NavigationMover` continua como filho direto do corpo para ler a posição do corpo e o mapa de navegação. Adicione
`Drive` como filho irmão sob o mesmo corpo:

Antes (1.3.0):

```text
Character (CharacterBody3D, ground_character.gd)
├── CollisionShape3D
├── Visual
└── NavigationMover (Node, navigation_mover.gd)

Character.mover = NavigationMover
```

Depois (2.0.0):

```text
Character (CharacterBody3D, ground_character.gd)
├── CollisionShape3D
├── Visual
├── NavigationMover (Node, navigation_mover.gd)
└── Drive (Node, navigation_mover_drive.gd)

Drive.mover = NavigationMover
Character.drive = Drive
```

1. Abra a cena base que define o personagem (não uma cena não relacionada que contenha apenas uma instância dela).
2. No painel **Scene** (Cena), adicione um nó filho `Node` chamado `Drive` sob `Character` e anexe
   `addons/iso_orbit/adapter_click_to_move_to_ground_character/navigation_mover_drive.gd`.
3. Selecione `Drive` e atribua **Mover** no **Inspector** (Inspetor) ao filho `NavigationMover` existente.
4. Selecione `Character` e atribua **Drive** no **Inspector** (Inspetor) a `Drive`.
5. Salve a cena; em seguida, abra quaisquer cenas herdadas ou instâncias e limpe substituições locais que ainda atribuam
   a antiga propriedade `mover` (mantenha os recursos `NavigationMover.settings` existentes).
6. Confirme que não há avisos de configuração no painel **Scene** (Cena) em `Character` nem em `Drive`, execute a cena e
   confirme que não aparece nenhum erro de mover legado em **Debugger** (Depurador) / **Output** (Saída).

Os arquivos fornecidos `gdscript/player/player.tscn` e `gdscript/npc/patrol_actor.tscn` já incluem essa ligação;
atualizá-los basta se você não tiver cópias independentes ou sobrescritas deles. Aplique a mesma alteração às suas
cenas de personagem, NPCs e personagens instanciados por código.

A antiga propriedade `GroundCharacter.mover` permanece apenas para detectar cenas não migradas: ela emite um único erro
de migração em tempo de execução e exibe um aviso de configuração no editor sem conectar o controlador. Conclua a
configuração da fonte de movimento acima em vez disso.

## 3. Atualize código que acessa via character.mover

Mantenha uma referência direta a `NavigationMover` sempre que o código invocar métodos de navegação ou editar
`LocomotionSettings`.

Antes:

```gdscript
character.mover.move_to(destination)
character.mover.settings.max_speed = 6.0
var run_speed := character.mover.settings.max_speed
```

Depois (com `NavigationMoverDrive`):

```gdscript
var mover := (character.drive as NavigationMoverDrive).mover
mover.move_to(destination)
mover.settings.max_speed = 6.0
var run_speed := character.get_run_speed()
```

`get_run_speed()` devolve a velocidade base de corrida da fonte de movimento (excluindo o multiplicador de corrida
rápida (sprint)); leia `character.get_move_speed()` para a velocidade horizontal real. Código genérico de parada ou
reinicialização pode chamar `CharacterDrive` diretamente; caminhos e `LocomotionSettings` pertencem ao
`NavigationMover`.

Em `PlayableHero`, use sua propriedade exportada `mover`:

```gdscript
hero.mover.move_to(destination)
hero.mover.stop()
```

`gdscript/player/playable_hero.tscn` atribui `mover` a `Character/NavigationMover`; defina essa referência em quaisquer
cópias personalizadas da cena do herói. `PointClickMoveInput`, `PatrolController`, `NavigationPathView` e `ClickMarker`
continuam trabalhando diretamente com `NavigationMover`, e `CharacterActionInput` continua apontando para
`GroundCharacter`.

`GroundCharacter` continua decidindo a corrida rápida: leia `character.is_sprinting()` em vez de consultar `mover` pela
propriedade removida. Fontes de movimento próprias recebem atualizações de corrida rápida por `set_sprinting()` e
informam a velocidade base por `get_run_speed()`.

## 4. Verifique conexões de cena e arquivos copiados da demo

Em `gdscript/player/playable_hero.tscn`, `PlayableHero._ready()` agora conecta três sinais do marcador em código:
`PlayerInput.destination_picked` (consultando `character.get_ground_surface()` para que
`ClickMarker.show_at(point, normal)` alinhe-se às inclinações), `NavigationMover.arrived` e
`NavigationMover.destination_cancelled` (mantendo as conexões do controlador seguras ao salvar a cena). Se o seu script
próprio do herói já conecta esses manipuladores, mantenha apenas uma conexão por sinal.
`PlayerInput.hold_started → ClickMarker.fade_out` e `PlayerInput.run_requested → CameraRig.end_follow_wait` permanecem
na cena.

`NavigationPathView` agora estende `Node3D` em vez de `MeshInstance3D` e desenha sua linha com um filho interno, de
modo que o **Inspector** (Inspetor) mostra apenas suas próprias configurações, **Mover** e **Color**. Uma visualização
de caminho salva com a 1.3.0 ainda é um nó `MeshInstance3D` e mostra dois avisos: uma malha ausente e um pedido do tipo
`Node3D`. Clique com BDM no nó no painel **Scene** (Cena), escolha **Change Type...** (Alterar Tipo...) e selecione
`Node3D`; o script, **Mover**, **Color** e as referências ao nó são mantidos. O `playable_hero.tscn` da demo já está
convertido.

O aviso de viagem da demo foi generalizado em `ActionPrompt`:

| Demo 1.3.0 | Demo 2.0.0 |
|---|---|
| `gdscript/ui/travel_prompt.gd`, `.tscn` | `gdscript/ui/action_prompt.gd`, `.tscn` |
| `TravelPrompt` | `ActionPrompt` |
| `Main.travel_prompt`, `Hud/TravelPrompt` | `Main.action_prompt`, `Hud/ActionPrompt` |
| `show_for(portal)` | `show_for(source, text, arguments)`; para um portal: `show_for(portal, "Teleport to %s", [portal.title])` |
| `text_format` exportado no aviso | Passado como `text` para `show_for()`, com marcadores de formato em `arguments` |
| `get_portal() -> LevelPortal` | `get_offer() -> Node` (chamadores exclusivos de portal podem converter via `get_offer() as LevelPortal`) |
| `confirmed(portal)` | `confirmed(source)`; a estrutura principal do jogo despacha viagem de portal ou interação `Interactable` |

O UID do script foi preservado na renomeação. Atualize juntos os caminhos de cenas copiados, nomes de classes,
referências exportadas e pontos de chamada (jogos com aviso próprio não precisam de alteração). A demo mantém os
scripts de sua alavanca, braseiro e veleiro em `gdscript/things/`; os prefabs da alavanca e do braseiro ficam em
`shared/world/levels/world/brazier/`.

`application/run/main_scene` agora é `gdscript/boot.tscn`, que inicia o modo solo em uma sessão local quando o addon de
rede está presente e recorre a `gdscript/main.tscn` caso contrário. Projetos baseados em `main.tscn` mantêm sua própria
cena principal.

`PlayableHero.teleport()` preserva exatamente a ordem e os valores padrão dos parâmetros (o primeiro parâmetro foi
renomeado para `place`), então as chamadas posicionais `teleport(point, facing, turn_camera)` e
`place_at(marker, turn_camera)` funcionam como antes.

A predefinição `shared/world/world_environment.tres` da 1.3.0 foi substituída por
`shared/world/lighting/world_environment_vibrant.tres`. Se um nível copiado ainda referenciar o caminho antigo, mantenha
seu próprio recurso de ambiente ou atribua a predefinição atualizada no **Inspector** (Inspetor); os pacotes
reutilizáveis de câmera e movimento não são afetados. Copiar os níveis atualizados da demo também traz a nova
iluminação definida neles, então mantenha seu próprio recurso de ambiente se quiser o visual anterior do seu jogo. A
aba **Configurações (F10) → Imagem** da demo usa a raiz `WorldLighting` de cada nível (veja
[Configurações: Imagem](settings.md#imagem)).

Se você copiou níveis ou objetos da demo, note que `shared/` foi reorganizado (regras em
[shared/README.pt_BR.md](../../shared/README.pt_BR.md)): `shared/world/world.tscn` agora é
`shared/world/levels/world/world.tscn`, a ilha foi movida de `shared/world/island/` para `shared/world/levels/island/`,
a montanha para `shared/world/levels/world/mountain/`, todos os shaders e includes do mundo para
`shared/world/shaders/`, e as predefinições de ambiente para `shared/world/lighting/`. Materiais usados por um único
nível ou objeto foram movidos para junto dele, enquanto os compartilhados por vários ficam em `shared/world/materials/`;
os objetos foram movidos para subpastas de `shared/world/props/` (por exemplo `house/house.tscn`, `trees/`, `stones/`).
Copie as pastas de novo por inteiro, ou mova seus próprios arquivos pelo painel **FileSystem** (Arquivos) para que o
Godot reescreva as referências deles. Um jogo que carrega esses níveis em segundo plano também precisa do autoload
`ShaderIncludes` (`res://shared/world/shaders/shader_includes.gd`), que mantém carregados os includes de shader do
mundo; sem ele, o Godot 4.7 relata vazamentos ao sair (veja
[Problemas conhecidos](known-issues.md#arquivos-do-projeto)). A demo em rede adiciona a ação `watch_player` (Tab) no
**Input Map** (Mapa de Entrada): `DemoNetClient` passa a câmera para o próximo jogador no nível e de volta. Ela também
adiciona `toggle_net_debug` (F3), que exibe e oculta seu painel de depuração (`DemoNetDebugPanel`). Adicione-as apenas
se copiar a demo em rede (veja [Configuração do projeto](project-setup.md#ações-de-entrada)).

A janela de configurações da demo agora preserva a aba ativa e a rolagem via `get_view_state()` /
`restore_view_state(state)` e vincula atualizações via `setup_updates(checker)`. Copie cena e script juntos se usar a
interface de configurações da demo. `GameSettings` adiciona preferências de imagem, gráficos e atualização opcional,
além de `supports_render_setting(key)`; as chaves existentes mantêm o mesmo significado e os addons seguem independentes
de `Settings`.

## 5. Considere as duas mudanças de temporização

- **Foco inicial adiado em janelas:** `UiRoot.open()` emite `screen_opened` imediatamente após adicionar a tela e então
  atribui `initial_focus` no quadro seguinte, quando o layout termina (respeitando qualquer foco definido dentro de um
  manipulador de `screen_opened`). Código que verifica o foco automático logo após `open()` deve aguardar um quadro ou
  definir o foco explicitamente no manipulador.
- **Elevação de `CharacterHover` acoplada ao tick:** `CharacterHover` agora avança seu progresso de subida e acomodação
  dentro do tick de simulação de `GroundCharacter`, enquanto as molas visuais continuam rodando depois do corpo.
  `snap()` e `GroundCharacter.teleport()` continuam concluindo a elevação imediatamente; `reset_physics_interpolation()`
  ou deslocamentos diretos maiores que 1 m agora reiniciam apenas o deslizamento visual e as molas, preservando uma
  elevação em andamento. Use o teletransporte do personagem para um teletransporte de fato, e `hover.snap()` para
  pular a elevação sem mover o personagem.

A pré-visualização no editor de `OrbitCameraRig` preserva a escala definida sem deriva de arredondamento, e
`CameraArm.occlusion_points` usa uma constante padrão compartilhada — nenhum dos dois exige reajuste.

## 6. Atualize as sobrescritas de `LevelHost.change_level()`

Chamadas com três argumentos continuam funcionando. Se uma subclasse em GDScript sobrescreve o método, adicione o
quarto argumento opcional `held` à sobrescrita e repasse-o ao método base, para que `adapter_levels_to_network` possa
terminar de carregar um nível de rede antes que o host o mostre:

```gdscript
func change_level(path: String, spawn_name := &"default", title := "", held := false) -> Error:
	return super(path, spawn_name, title, held)
```

## Novas APIs, sem equivalente na 1.3.0 para migrar

Todas as APIs abaixo são adições; jogos solo existentes não precisam adotar replays nem rede.

| Área | Novidades na 2.0.0 |
|---|---|
| Fonte de movimento do personagem | `CharacterDrive`, `CharacterDriveState`, `NavigationMoverDrive`, `NavigationMoverDriveState`, `GroundCharacter.get_run_speed()` |
| Simulação do personagem | `simulation_mode` (`AUTOMATIC` por padrão, `MANUAL`, `REPLICA`), `simulate()`, `show_state()`, `is_on_ground()` |
| Consultas de superfície do chão | `GroundSurface`, `GroundCharacter.get_ground_surface()`, `get_ground_normal()`, `get_ground_angle()` (seguras para réplicas) |
| Observabilidade da proteção de borda | `LedgeGuard.constraining_changed`, `is_constraining()`, `reset()`; para replays, `notify_restored()`, `set_replaying()`, `notify_replayed()` (chamados por `GroundCharacter`) |
| Comandos e instantâneos do personagem | `command_given`, `apply_command()`, `get_commands()`, `CharacterState`, `create_state()`, `capture_state()`, `restore_state()`, `notify_replayed()`, `set_replaying()`, `is_replaying()` |
| Componentes de tick | `CharacterTickComponent`, `CharacterComponentState`, `add_tick_component()`, `remove_tick_component()` (usado por `CharacterHover`) |
| Observabilidade de controlador e patrulha | `NavigationMover.get_distance_left()`, `command_given`, `COMMANDS`, `reset()`, `apply_command()`, `MoverState`, `capture_state()`, `restore_state()`, `notify_replayed()`; `PatrolController.state_changed`, `get_blocker()` |
| Entrada e marcador de clique | `PointClickMoveInput.hold_ended`, `is_holding()`, `HoldSteer`, `get_hold_steer()`, `hold_steer_changed`; `ClickMarker.show_at(point, normal = Vector3.UP)` |
| Deslocamento da câmera | Nas câmeras existentes, ative `pan_enabled` para permitir o deslocamento. Ative `pan_require_button` para exigir um botão do mouse junto com a tecla modificadora. O atalho direto continua funcionando. Chame `recenter()` para voltar ao alvo. |
| Observabilidade da câmera | `OrbitCameraRig.rotating_changed`, `end_rotation()` (libera uma órbita quando uma janela abre sobre um jogo que continua rodando, como no jogo em rede); `CameraArm.get_fade()` (e limpeza automática de transparência ao mudar `fade_target`) |
| Fôlego e monitor | `StaminaState`, `recovers_by_itself`, `advance()`, `capture_state()`, `restore_state()`, `notify_replayed()`; troca de `character` em execução no `CharacterMonitor` e leitura de inclinação em réplicas |
| Aparência | Propriedade `CharacterAppearance.look` (`get_look()`/`set_look()`); `get_model()` retorna `null` quando `slot` não está definido |
| Níveis e pontos de entrada | `LevelSet`; `LevelHost.pause_game`, `portals_change_level`, `portal_travel_requested`; `LevelPortal.has_body()`, `is_traveller()`; `SpawnPoint.spacing`, `keep_out_of_areas`, `find(level, point_name)`, `find_free_place(body, ignored)`, `find_free_place_with_basis()`, `find_free_place_around()` |
| Pontos de interesse | `DiscoveryToast.own_world_only` |

`GroundCharacter` mantém o relato da proteção de borda coerente entre estados restaurados e replays: um estado
restaurado não traz nenhum sinal `constraining_changed`, `is_constraining()` retorna `false` até a proteção rodar de
novo, e os ouvintes ouvem apenas uma mudança em relação ao que ouviram por último.

`DiscoveryToast.own_world_only` vem como `true` por padrão para que mundos de servidor hospedados juntos não disparem
faixas no cliente; desative-o se a viewport do seu HUD viver em um `World3D` diferente dos seus nós `PointOfInterest`.

Atribuir `GroundCharacter.stamina` configura `Stamina.recovers_by_itself` automaticamente (`true` no modo `AUTOMATIC`,
`false` no modo `MANUAL`, em que `simulate()` chama `Stamina.advance()`). Não acione ambos os caminhos de recuperação
no mesmo tick.

Para animações, VFX, áudio ou UI que também precisem oferecer suporte a réplicas de rede (`REPLICA`), consulte
`GroundCharacter.is_on_ground()`, `get_ground_normal()` e `get_ground_angle()` em vez dos métodos locais
`is_on_floor()`/`get_floor_normal()`/`get_floor_angle()` de `CharacterBody3D`.

Os instantâneos usam objetos tipados e `StreamPeerBuffer` (novo na 2.0.0); revise
[Controle externo e replays](systems/locomotion.md#controle-externo-e-replays) antes de escrever fontes de movimento ou
componentes de tick próprios.

## Verifique o jogo migrado

1. Reimporte as pastas de addon atualizadas e confirme que todas as classes e recursos carregam sem erro.
2. Execute a cena do seu personagem sem erros de mover legado nem avisos de configuração em **Scene** (Cena) /
   **Debugger** (Depurador); teste clique com BEM por caminho, condução segurando BEM, parada, corrida rápida, pulo,
   degraus e teletransporte.
3. Verifique cada NPC e cena de personagem copiada separadamente, não apenas o herói principal.
4. Confira o alinhamento de `ClickMarker`, seu desaparecimento ao chegar e no cancelamento, além do foco por teclado ao
   abrir e fechar janelas.
5. Se você usa UI ou níveis copiados da demo, verifique os caminhos de `ActionPrompt`, os recursos de ambiente e
   `WorldLighting`.
6. Se uma subclasse de `LevelHost` sobrescreve `change_level()`, confira que ela repassa `held` ao método base
   (passo 6).
7. Veja [Testes](testing.md) para executar as suítes headless de regressão da demo.

---

*Esta página corresponde ao Iso & Orbit 2.0.1.*

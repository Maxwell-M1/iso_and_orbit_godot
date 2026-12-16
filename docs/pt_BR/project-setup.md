<!-- translation of docs/en/project-setup.md @ 002441231696 -->
# Configuração do projeto

> Esta é uma tradução do [original em inglês](../en/project-setup.md).
> Onde houver diferenças, a versão em inglês é a correta.

[← Índice da documentação](index.md)

Tudo o que os componentes do framework esperam de `project.godot` e da sua cena. Ao levar addons independentes para
outro projeto, copie apenas os itens de configuração usados pelos addons que você escolher.

Se estiver transferindo o herói montado, siga primeiro
[Transferindo o herói da demo para o seu projeto](integration.md#transferindo-o-herói-da-demo-para-o-seu-projeto). Ele
exige as ações de movimento, câmera, corrida rápida (sprint) e pulo no **Input Map** (Mapa de Entrada), configurações de
navegação compatíveis e camadas de física alinhadas. Os autoloads, o tema de interface, as traduções, as configurações
de exibição e o sistema de níveis da demo são todos opcionais.

## Camadas de física

Nomes opcionais das camadas podem ser configurados em **Project → Project Settings → General → Layer Names → 3D
Physics** (Projeto → Configurações do Projeto → Geral → Nomes das Camadas → Física 3D) — apenas os números das camadas
afetam as colisões em tempo de execução:

| Camada | Nome | O que fica nela | Quem a lê |
|---|---|---|---|
| 1 | `world` | Chão, paredes, objetos sólidos, a montanha e NPCs parados do nível | Raycast de clique com BEM (`PointClickMoveInput.ground_mask`), corpos do jogador e das patrulhas, `LedgeGuard` (cujo `floor_mask = 0` herda a máscara do corpo), `CameraArm.collision_mask` e geração da malha de navegação |
| 2 | `characters` | Corpo do jogador e personagens em patrulha (`collision_layer = 2`) | Áreas `PointOfInterest` e `LevelPortal` (`collision_mask = 2`); corpos do jogador e das patrulhas (para que bloqueiem uns aos outros, e indiretamente o `LedgeGuard` pela máscara do corpo); ignorada por `CameraArm` |
| 3 | `camera` | Bloqueadores exclusivos da câmera, como `RoofCameraBlocker` em `shared/world/props/house/house.tscn` | Apenas `CameraArm.collision_mask` |
| 4 | `bounds` | Paredes invisíveis de limite do nível, como `Edge` na Ilha Solitária | Corpos do jogador e das patrulhas (`collision_mask` = camadas 1, 2 e 4), `LedgeGuard` e geração da malha de navegação onde habilitada explicitamente (Ilha Solitária) |
| 5 | `interactables` | Volumes `Area3D` clicáveis de `Interactable` (`collision_layer = 16`, `collision_mask = 0`) | Apenas `InteractablePointer.interactable_mask` |

`CameraArm.collision_mask` usa por padrão as camadas 1 e 3 (`0b101`), de modo que personagens na camada 2 nunca empurram
a câmera. Um corpo na camada 3 detém a câmera enquanto permanece invisível para cliques com BEM, geração de navegação e
personagens (útil para manter a câmera fora de telhados sem torná-los caminháveis). A camada 4 age de forma inversa:
bloqueia personagens enquanto cliques com BEM e `CameraArm` a atravessam, para que clicar no chão ou na água atrás de um
limite invisível nunca acerte a parede de limite.

A camada de navegação 1 chama-se `ground` (**General → Layer Names → 3D Navigation** / Geral → Nomes das Camadas →
Navegação 3D), e `NavigationMover.navigation_layers` aponta para ela por padrão. Camadas de física e camadas de
navegação são independentes: a camada de física de um colisor controla raycasts e colisões de corpos, enquanto as
camadas de navegação de uma `NavigationRegion3D` definem por quais regiões `NavigationMover` pode traçar caminhos. Em
código, máscaras são campos de bits: camadas 1, 2 e 4 equivalem a `1 | 2 | 8 = 11`, e camadas 1 e 3 equivalem a
`1 | 4 = 5`. No **Inspector** (Inspetor), marque diretamente as caixas numeradas.

## Ações de entrada

Adicione estas ações em **Project → Project Settings → Input Map** (Projeto → Configurações do Projeto → Mapa de
Entrada), usando eventos de tecla física para as teclas de letra:

| Ação | Padrão | Usada por |
|---|---|---|
| `move_to_cursor` | BEM | `PointClickMoveInput.move_action` |
| `camera_rotate` | BDM | `OrbitCameraRig.rotate_action`, `PointClickMoveInput.camera_steer_action` |
| `camera_zoom_in` | Roda do mouse para cima | `OrbitCameraRig.zoom_in_action` |
| `camera_zoom_out` | Roda do mouse para baixo | `OrbitCameraRig.zoom_out_action` |
| `move_forward`, `move_back`, `move_left`, `move_right` | W, S, A, D | `PointClickMoveInput` (ativas enquanto BDM está segurado) |
| `sprint` | Shift | `CharacterActionInput.sprint_action` |
| `jump` | Space (Espaço) | `CharacterActionInput.jump_action` |
| `toggle_settings` | F10 | `UiRoot.settings_action` |
| `interact` | E | `ActionPrompt.action`: confirma o aviso de ação ativo (plataforma de teletransporte ou objeto utilizável na demo) |
| `ui_cancel` | Esc (nativa) | `UiRoot`: fecha a janela no topo |
| `watch_player` | Tab | `DemoNetClient` da demo em rede: alterna a câmera entre outros jogadores no nível e de volta |
| `toggle_net_debug` | F3 | `DemoNetDebugPanel` da demo em rede: exibe e oculta o painel de depuração de rede |
| `camera_pan` | BMM | `OrbitCameraRig.pan_action` |
| `camera_pan_modifier` | C (tecla física) | `OrbitCameraRig.pan_modifier_action` |
| `camera_pan_drag` | BEM | `OrbitCameraRig.pan_drag_action` |

A demonstração atribui as três ações de deslocamento para que o jogador possa alternar os controles. Com `pan_enabled`
ativado, a tecla C só exige `camera_pan_drag` se `pan_require_button` estiver ativado.

O herói jogável independente requer as sete primeiras linhas (dez ações). `toggle_settings`, `interact` e `ui_cancel`
pertencem à interface e camada de interação opcionais da demo, e `watch_player` e `toggle_net_debug` pertencem à demo em
rede. Você também pode copiar as entradas necessárias da seção `[input]` deste repositório para o seu `project.godot` —
nunca sobrescreva todo o arquivo do seu projeto.

As teclas de letra são vinculadas pela posição física para que WASD permaneça no mesmo grupo físico em qualquer layout
de teclado. Cada componente expõe seus nomes de ação como propriedades exportadas, permitindo vincular seus próprios
nomes de ação. Se uma ação configurada faltar no **Input Map** (Mapa de Entrada), o componente (assim como `UiRoot` e
`ActionPrompt`) registra um único erro na inicialização e deixa de ler aquela ação depois: o atalho não faz nada sem
encher o log de erros, e todas as outras teclas de movimento existentes continuam funcionando.

O HUD, a janela de configurações e as dicas de carregamento geram rótulos de teclas dinamicamente a partir dessas ações.
Se você alterar `InputMap` em tempo de execução, chame `get_tree().call_group(ActionTexts.GROUP, &"refresh")` para
atualizar esses rótulos. A demo não inclui menu interno de remapeamento de teclas (veja
[Nomes de teclas nos textos](systems/ui.md#nomes-de-teclas-nos-textos)).

## Grupos

| Grupo | Significado |
|---|---|
| `player` | Corpo do personagem do jogador. `PointOfInterest` (`player_group`), `LevelPortal` (`traveller_group`) e `Interactable` (`user_group`) filtram por ele. Atribuído a `Character` em `gdscript/player/playable_hero.tscn` |
| `camera_ignore` | Corpos ignorados por `CameraArm` (`CameraArm.ignored_groups`). Aplica-se recursivamente a todos os descendentes, bastando defini-lo uma vez na raiz de um objeto ou pasta do nível (não usado pela demo) |
| `points_of_interest` | Adicionado automaticamente por cada `PointOfInterest`; `DiscoveryToast` e a estrutura principal da demo descobrem locais por ele |
| `level_portals`, `spawn_points` | Adicionados automaticamente por cada `LevelPortal` e `SpawnPoint`; `LevelHost` descobre portais e pontos de entrada por eles |
| `interactables` | Adicionado automaticamente por cada `Interactable`; `InteractablePointer`, `InteractableDebugView` e a estrutura principal da demo descobrem interagíveis ativos no nível por ele |

## Autoloads

Configurados em **Project → Project Settings → Globals → Autoload** (Projeto → Configurações do Projeto → Globais →
Autoload):

- `Settings` → `res://gdscript/settings/game_settings.gd`: usado pela janela de configurações da demo e seus controles
  (`gdscript/ui/settings/`), por `DemoUiRoot` (`gdscript/ui/demo_ui_root.gd`, para a verificação opcional de
  atualizações) e pelos aplicadores de configurações e imagem (`gdscript/demo/settings_applier.gd`,
  `image_settings_applier.gd`). O `UiRoot` do addon, o verificador de atualizações, os demais addons reutilizáveis e o
  herói jogável independente funcionam sem ele (veja [Configurações](settings.md)).
- `ShaderIncludes` → `res://shared/world/shaders/shader_includes.gd` (sem `class_name` global): mantém os arquivos de
  inclusão de shaders do mundo carregados na inicialização para que o carregamento de níveis em segundo plano nunca
  dispare o vazamento do carregador de includes em thread do Godot 4.7 (veja
  [Problemas conhecidos](known-issues.md#arquivos-do-projeto)). Nada faz referência a ele no código; projetos próprios
  com níveis em segundo plano podem pré-carregar seus `.gdshaderinc` da mesma forma.

## Outras configurações do projeto

Configuradas em **Project → Project Settings → General** (Projeto → Configurações do Projeto → Geral; ative **Advanced
Settings** (Configurações Avançadas) no canto superior direito da janela para exibir
`physics/common/physics_interpolation`):

| Configuração | Valor | Observações |
|---|---|---|
| `application/run/main_scene` | `res://gdscript/boot.tscn` | Inicializador da demo: roda o modo solo em uma sessão local, recorrendo a `res://gdscript/main.tscn` se a rede estiver ausente |
| `physics/3d/physics_engine` | `Jolt Physics` | Integrado ao Godot. Todos os testes, inclusive os de `CameraArm`, passaram com o Jolt no Godot 4.7.2 e 4.8. |
| `physics/common/physics_interpolation` | `true` (**Advanced Settings** / Configurações Avançadas) | Suaviza corpos físicos entre ticks na taxa de quadros do monitor; alternável em jogo em **Configurações (F10) → Exibição** |
| `navigation/3d/default_cell_height` | `0.025` | Deve coincidir com **Cells → Cell Height** de cada `NavigationMesh` para degraus; veja [Mundo e navegação](systems/world-and-navigation.md) |
| `display/window/stretch/mode` | `canvas_items` | A escala da interface ajusta o 2D por `content_scale_factor` sem escalar a viewport 3D |
| `display/window/stretch/aspect` | `expand` | Compatível com qualquer proporção de janela |
| `gui/theme/custom` | `res://shared/ui/ui_theme.tres` | Tema para janelas e widgets do HUD da demo |
| `internationalization/locale/translations` | `res://l10n/ui/*.po` | Traduções da interface; veja [UI](systems/ui.md) |
| `rendering/rendering_device/driver.windows` | `d3d12` | Backend Direct3D 12 no Windows |
| `rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality` | `5` (`Ultra`) | Sombras suaves; o sol em `shared/world/levels/world/world.tscn` também usa `shadow_blur = 1.25` e distância de 70 m |
| `rendering/anti_aliasing/quality/msaa_3d` | `2` (`4×`) | Antisserrilhamento multiamostra |

A física roda no padrão de 60 ticks por segundo (`physics/common/physics_ticks_per_second`).

## Dados salvos

As configurações da demo são salvas em `user://settings.cfg` na pasta de dados do usuário do projeto (abra pelo editor
em **Project → Open User Data Folder** / Projeto → Abrir Pasta de Dados do Usuário). Exclua o arquivo para voltar aos
padrões ou clique em **Redefinir tudo** em **Configurações (F10)**.

---

*Esta página corresponde ao Iso & Orbit 2.0.1.*

<!-- translation of README.md @ 5e6e5c48118b -->
# Iso & Orbit - Template de câmera e controlador de personagem

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · **Português (Brasil)** · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Esta é uma tradução do [original em inglês](README.md). Onde houver diferenças, a versão em inglês é a correta.

Versão 2.0.0 · Godot 4.7 (testado na 4.7.2 e 4.8) · GDScript · MIT

Um framework de controlador de personagem de clicar para mover e câmera orbital para RPGs isométricos e de visão
superior. Dê um clique com BEM no chão e o herói contorna obstáculos até o ponto escolhido; segure BEM e o herói segue o
cursor. A câmera orbita com BDM, aproxima e afasta com a roda do mouse e se mantém fora das paredes.

**Novo no projeto?** [Execute a demo](docs/pt_BR/getting-started.md),
[transfira o herói da demo](docs/pt_BR/integration.md#transferindo-o-herói-da-demo-para-o-seu-projeto) e depois
[escolha uma configuração de movimento e câmera](docs/pt_BR/configurations.md).

**Atualizando um jogo da versão 1.3.0?** Siga o [guia de migração para 2.0.0](docs/pt_BR/migration-2.0.md) para conectar
`NavigationMoverDrive` e atualizar cenas e código copiados.

![Clique para mover, segure para guiar, orbite e dê zoom na câmera, descubra um local](docs/images/demo.gif)

Sem assets de terceiros: os modelos de personagem são montados a partir de primitivas por script, os padrões de
superfície são gerados por shaders e pré-calculados em texturas sem emendas, e os efeitos sonoros são sintetizados. A
visão padrão usa uma `Camera3D` em perspectiva com campo de visão de 45°. Todos os pacotes reutilizáveis são componentes
em GDScript puro (`class_name`), sem nenhum plugin de editor para ativar.

**Zoom com a roda do mouse.** No editor de curvas do Inspetor do Godot, ajuste a distância e a inclinação
da câmera para cada nível de zoom. Arraste o controle deslizante para ver quanto do terreno à frente do
personagem fica visível.

![Edição das curvas de zoom e prévia do movimento da câmera com o controle deslizante](docs/images/wheel-zoom.gif)

## Primeiros passos

1. Instale o Godot 4.7.2 ou 4.8 (versão padrão ou .NET). O Jolt Physics já vem integrado à engine e o renderizador é o
   Forward+.
2. Clone o repositório, abra o **Project Manager** (Gerenciador de Projetos), clique em **Import** (Importar), selecione
   `project.godot` e abra o projeto. Aguarde a conclusão da importação inicial (`.godot/` não é versionado no git).
3. Pressione F5 para executar a demo (`res://gdscript/boot.tscn`, que roda o modo solo localmente e recorre a
   `res://gdscript/main.tscn` se a parte de rede estiver ausente).

A dica de controles ativa aparece no canto superior esquerdo. Para ocultá-la, abra **Configurações (F10) → Interface** e
desative **Dica de controles e velocidade**. O idioma da interface é escolhido na mesma aba.

## Controles

| Entrada | Ação |
|---|---|
| Clique com BEM no chão | Corre por um caminho de navegação até esse ponto |
| Clique com BEM em um interagível | Passar o cursor o destaca e troca o cursor; clicar com BEM caminha até ele e o ativa |
| Segurar BEM | Guia continuamente seguindo o cursor |
| Segurar BEM e depois BDM | Olha em volta correndo enquanto o herói mantém o rumo |
| Segurar BDM e depois BEM | Corre na direção frontal da câmera; A e D desviam na diagonal para frente |
| BDM + mouse | Orbita a câmera ao redor do herói |
| BMM ou C | [Deslocar a câmera](docs/pt_BR/systems/camera.md#deslocar-a-câmera). O cursor permanece na posição inicial. Com **Manter BEM pressionado** ativado, use C + BEM ou BMM. |
| BDM + WASD | Move-se em relação à câmera |
| Roda do mouse | Zoom: rolar para cima abaixa e aproxima; rolar para baixo eleva e afasta |
| Shift | Corrida rápida (sprint) enquanto segurado (ou alterna ao apertar, configurável em **Configurações**) |
| Space (Espaço) | Pula |
| E | Confirma o aviso de ação ativo (plataforma de teletransporte, alavanca próxima ou NPC em patrulha) |
| Tab | Na partida em rede, acompanhe o próximo jogador no seu nível ou volte ao seu herói. |
| F10 | Abre ou fecha **Configurações** (pausa o modo solo; Esc também fecha) |

Modos de entrada e combinações completos: [Controles](docs/pt_BR/controls.md).

## Recursos

**Movimento**

- Clique com BEM para traçar caminhos ao redor de obstáculos sobre uma `NavigationMesh`; um marcador de clique alinhado
  à inclinação sinaliza o destino.
- Segurar BEM para seguir o cursor: condução direta por padrão (deslizando ao longo de obstáculos) ou acompanhamento
  contínuo por caminho de navegação.
- Um `hold_delay` de 0,2 s separa cliques com BEM de segurar BEM, garantindo que iniciar o movimento contínuo nunca
  desvie o herói para o ponto inicial do clique.
- Segure BDM e depois BEM (ou ambos dentro de 0,2 s) para correr para onde a câmera olha; segure BEM e depois BDM para
  olhar em volta mantendo o rumo; use BDM + WASD para se mover em relação à câmera no modo **Lateral** ou **Virar**.
- Aceleração e frenagem constantes, paradas exatas sem ultrapassar o destino, taxa de giro limitada e giro instantâneo
  partindo do repouso.
- Corrida rápida com `Stamina`, pulo com margem após sair de uma borda (coyote time) e buffer de pulo (altura
  independente da taxa de ticks) e `FallSettings` configurável (escala de gravidade, velocidade terminal e tempo de
  frenagem).
- `LedgeGuard`: detém o personagem diante de desníveis maiores que `max_drop` ou desliza corridas em ângulo ao longo da
  borda, com estado e sinal de restrição em tempo real.
- Sobe e desce degraus de até 0,3 m sem perder contato com o chão e escala encostas de até 45°.
- Modo de flutuação opcional (`CharacterHover`): eleva o modelo acima do chão, desliza suavemente sobre degraus, oscila
  e inclina com o movimento, suprime passos e aplica configurações de queda mais lentas.
- `PatrolController`: percorre uma rota `Path3D` do nível, aguarda entre ciclos, pausa e expõe qualquer personagem que
  bloqueie o caminho e emite sinais de mudança de estado e bloqueio prolongado.
- Simulação externa determinística (`MANUAL`), captura/restauração/replay de estado com sinais adiados e reprodução de
  instantâneos `REPLICA` para replays ou multijogador.

**Câmera**

- Órbita com BDM e zoom com a roda do mouse. A distância e a inclinação vertical da câmera (pitch) seguem uma curva
  vinculada que nivela suavemente de perto para manter o chão à frente visível. Perfis de enquadramento a substituem
  por curvas próprias, moldadas em um editor no **Inspector** (Inspetor) que move a câmera do editor ao longo do seu
  trajeto e mostra quanto do chão à frente continua à vista.
- Acompanhamento automático opcional para rotação horizontal, pitch e zoom — cada um em uma mola independente com
  temporização independente da taxa de quadros e proteções contra corridas em direção à câmera e meias-voltas bruscas.
- Enquanto a câmera gira com BEM segurado, o cursor oculto acompanha o mesmo ponto no chão (`keep_aim_on_camera_turn`)
  para que o herói mantenha o curso reto em vez de correr em círculos.
- `CameraArm`: detém-se diante de paredes, montanhas e telhados atrás da câmera, aproxima opcionalmente quando há
  oclusão e aplica transparência gradual ao personagem de perto (`get_fade()`). `OrbitCameraRig` informa quando uma
  órbita com o mouse começa e termina (`rotating_changed`).
- `OccludedSilhouette`: renderiza o herói atrás de obstáculos como uma silhueta plana única com equipamentos contornados
  e borda destacada.

**Níveis**

- `LevelHost` troca níveis por trás de uma `LoadingScreen` desfocada (título, barra de progresso, dicas de controle)
  enquanto `PlayableHero` e a interface permanecem fora do nível.
- `LevelPortal` oferece suporte tanto a avisos de confirmação (as plataformas "E Teletransporte: …" da demo) quanto a
  transições instantâneas.
- `PlayableHero` reúne personagem, entrada, suporte de câmera, braço, câmera, marcador de clique e visualização de
  caminho em uma única cena reutilizável com os auxiliares `place_at()` e `teleport()`.

**No editor**

- Os componentes validam sua própria configuração e exibem avisos de configuração em tempo real no painel **Scene**
  (Cena) para referências ausentes, nós-pai inválidos ou ações ausentes no **Input Map** (Mapa de Entrada).
- Pré-visualizações no editor mostram a visão inicial da câmera, modelo e rótulo da patrulha, título da placa do portal
  e dimensões de `StaticProp` sem gravar estado de pré-visualização nos arquivos `.tscn`.

**Também incluído**

- Janela interna **Configurações (F10)** (Controles, Câmera, Personagem, Interface, Exibição, Gráficos, Imagem, Som,
  Rede opcional e Atualizações) salva em `user://settings.cfg`, com troca do idioma da interface em tempo real.
- Observabilidade do personagem para animações, VFX, áudio e UI: sinais de estado, consultas de passo/pé/ciclo
  de marcha, vetores locais de movimento e aceleração, taxa de giro, consultas de superfície/normal/inclinação do chão
  (`GroundSurface`) e `get_debug_facts()` para um painel de depuração (**Configurações (F10) → Interface → Estado do
  personagem e eventos**).
- Painéis de depuração descritos em recursos `.tres` e pré-visualizados no **Inspector** (Inspetor): a taxa de
  quadros, o estado do personagem, os interagíveis, a dica de controles e a rede, separados nos cantos da tela e
  dimensionados em pixels da tela (**Configurações (F10) → Interface → Tamanho dos painéis de depuração**).
- Três níveis de demonstração conectados por transições `LevelPortal` (demonstrando navegação, degraus e encostas,
  rotas de patrulha, pontos de interesse, objetos interativos por clique e priorização por proximidade, cursores
  personalizados com DPI, silhuetas sob oclusão e aparências selecionáveis do herói), além de uma demo em rede para até
  8 jogadores (`gdscript/network/net_launcher.tscn`).
- Suíte de testes headless cobrindo movimento, entrada, ações, observabilidade de estado, degraus/encostas, câmera e
  braço, aparências, configurações/l10n, painéis de depuração, níveis, patrulhas, interagíveis, cursores
  personalizados, objetos sólidos, replays e rede, além de verificações no editor.

**Não incluído:** suporte a controle (gamepad), menu interno de remapeamento de teclas ou animações esqueléticas de
personagens. Os atalhos são editados em **Project → Project Settings → Input Map** (Projeto → Configurações do Projeto →
Mapa de Entrada); a interface lê os atalhos atuais dinamicamente. Os modelos de personagem são montagens estáticas de
primitivas.

## Como tudo se conecta

```
mouse, WASD ──► PointClickMoveInput ──move_to(point)────► NavigationMover ──► GroundMotion
                                    ──steer(direction)──► (caminho ou          (aceleração, frenagem,
                                                           direção)             giro: matemática pura)
                                                               │ velocidade via NavigationMoverDrive
                                                               ▼
Shift, Space ──► CharacterActionInput ──────────────────► GroundCharacter
                                                          (CharacterBody3D: gravidade, pulo, corrida rápida,
                                                           move_and_slide, rotação do modelo)

mouse ──► OrbitCameraRig ──► CameraArm ──► Camera3D
```

- **Apenas `GroundCharacter` move o corpo.** As fontes de movimento devolvem a velocidade horizontal e nunca chamam
  `move_and_slide()`, mantendo gravidade, pulos, restrição de borda e futuro recuo em um só lugar.
- **`GroundMotion` é matemática pura sem nós de cena**, por isso pode ser testado isoladamente.
- **O personagem nada sabe sobre entrada do jogador.** Os nós de entrada vivem em `playable_hero.tscn`, não em
  `player.tscn`. Para um NPC, instancie `player.tscn` sem `Silhouette` e `Appearance` e acione
  `NavigationMover.move_to()` pela IA.
- **O herói vive fora dos níveis.** Em `gdscript/main.tscn`, `Hero` é irmão de `LevelHost` para que os níveis sejam
  trocados ao redor dele.
- **Addons nunca leem `Settings`.** Cada nó lê apenas suas propriedades exportadas; apenas os arquivos da demo
  `settings_applier.gd`, `image_settings_applier.gd`, `demo_ui_root.gd` e a janela de configurações usam o autoload
  `Settings`.

Detalhes: [Arquitetura](docs/pt_BR/architecture.md).

## Usando no seu projeto

Copie os pacotes de `addons/iso_orbit/` que quiser usar para o mesmo caminho no seu projeto. Os 11 pacotes
independentes funcionam sozinhos ou juntos. Há 4 adaptadores opcionais. Cada um requer os dois pacotes listados
em `dependencies` no arquivo `module.json` do adaptador. Para mover um personagem com um clique no chão, instale
`click_to_move`, `ground_character` e `adapter_click_to_move_to_ground_character`.

| Addon | O que oferece |
|---|---|
| `orbit_camera` | `OrbitCameraRig` e `CameraArm`; funciona com qualquer alvo `Node3D` |
| `click_to_move` | `NavigationMover`, `GroundMotion`, `LocomotionSettings`, `PointClickMoveInput`, `ClickMarker`, `NavigationPathView` e `PatrolController` |
| `ground_character` | `GroundCharacter`, `CharacterDrive`, `GroundSurface`, `FallSettings`, `LedgeGuard`, `Stamina`, `CharacterActionInput`, `CharacterSounds`, `HandSway`, `CharacterHover`, `CharacterAppearance`, `CharacterMonitor` e `StaminaBar` |
| `occluded_silhouette` | Sobreposição por shader de silhueta plana + contorno de equipamento + borda atrás de obstáculos |
| `points_of_interest` | Áreas `PointOfInterest` e notificações `DiscoveryToast` |
| `interactables` | `Interactable`, `InteractablePointer` e `InteractableDebugView`: destaques ao passar o cursor, oclusão por paredes, verificações unificadas de alcance/proximidade e seleção por prioridade |
| `cursors` | `CursorStyle`, `CursorBinding` e `CursorController`: cursores de mouse por hardware estáticos e animados com DPI ligados a `Input.CursorShape` |
| `ui_screens` | Pilha de janelas pausável `UiRoot`, `FpsCounter`, `InputNames` e `ActionTexts` |
| `debug_panels` | `DebugPanel`, seus recursos de layout, `DebugPanelStyle` e `DebugPanelDock`: painéis de depuração sobre o jogo descritos em arquivos `.tres`, com pré-visualização no **Inspector** (Inspetor) |
| `levels` | `LevelHost`, `LevelSet`, `LevelPortal`, `SpawnPoint` e `LoadingScreen` |
| `network` | Rede cliente-servidor autoritativa (`ENetTransport`, `LoopbackNetwork`, predição, reconexão, esquemas de mundo/espaço, sobreposição de conexão) |
| `adapter_click_to_move_to_ground_character` | `NavigationMoverDrive`: conecta `click_to_move` a `ground_character` |
| `adapter_click_to_move_to_interactables` | `ClickToInteract`: conecta `click_to_move` a `interactables` para interação por clique à distância |
| `adapter_ground_character_to_network` | `GroundCharacterNetCodec` e `GroundCharacterNetInput`: conecta `ground_character` a `network` |
| `adapter_levels_to_network` | `NetLevels` e `NetLevelLoad`: conecta `levels` a `network` |

Para a integração funcional mais rápida, siga
[Transferindo o herói da demo para o seu
projeto](docs/pt_BR/integration.md#transferindo-o-herói-da-demo-para-o-seu-projeto) com seu nível de teste mínimo e
lista de verificação. O herói funciona sem a janela de configurações ou o sistema de níveis da demo.

Para um corpo próprio ou IA, chame `NavigationMover.move_to(point)` ou `steer(direction)` e aplique
`compute_velocity(delta)` uma vez por tick de física; veja
[Seu próprio corpo](docs/pt_BR/integration.md#seu-próprio-corpo).

Veja [Configurações do herói](docs/pt_BR/configurations.md) para comparar predefinições e
[Configuração do projeto](docs/pt_BR/project-setup.md) para ações necessárias, camadas de física e dependências
opcionais da demo.

## Documentação

- **Início:** [Primeiros passos](docs/pt_BR/getting-started.md) · [Controles](docs/pt_BR/controls.md) ·
  [Configurações do herói](docs/pt_BR/configurations.md) · [Configurações](docs/pt_BR/settings.md)
- **Código:** [Arquitetura](docs/pt_BR/architecture.md) · [Usando no seu projeto](docs/pt_BR/integration.md) ·
  [Configuração do projeto](docs/pt_BR/project-setup.md) · [Migrando para 2.0.0](docs/pt_BR/migration-2.0.md)
- **Sistemas:** [Locomoção](docs/pt_BR/systems/locomotion.md) · [Câmera](docs/pt_BR/systems/camera.md) ·
  [Entrada](docs/pt_BR/systems/input.md) · [Personagens](docs/pt_BR/systems/characters.md) ·
  [Áudio](docs/pt_BR/systems/audio.md) · [UI](docs/pt_BR/systems/ui.md) ·
  [Mundo e navegação](docs/pt_BR/systems/world-and-navigation.md) · [Níveis](docs/pt_BR/systems/levels.md)
- **Manutenção:** [Testes](docs/pt_BR/testing.md) · [Problemas conhecidos](docs/pt_BR/known-issues.md) ·
  [Glossário](docs/pt_BR/glossary.md) · [Roteiro](docs/pt_BR/roadmap.md)

## Estrutura do repositório

| Pasta | Conteúdo |
|---|---|
| `addons/iso_orbit/` | Addons independentes reutilizáveis e pacotes `adapter_*` explícitos |
| `gdscript/` | Aplicação da demo que reúne os addons: `boot.tscn`, `main.tscn`, `playable_hero.tscn`, configurações, HUD, NPCs, objetos interativos e demo em rede |
| `shared/` | Conteúdo compartilhado da demo para GDScript e um futuro exemplo em C#: níveis (`shared/world/levels/`), objetos (`shared/world/props/`), personagens, equipamentos, shaders, texturas, áudio e tema da UI (veja [shared/README.pt_BR.md](shared/README.pt_BR.md)). Também contém `WorldLighting`, o autoload `ShaderIncludes` e três scripts de objetos; os níveis posicionam personagens da demo de `gdscript/npc/` e objetos de `gdscript/things/` |
| `l10n/` | Traduções da interface (gettext `.po`) |
| `tests/` | Suítes de verificação headless |
| `docs/` | Documentação multilíngue |

## Testes

```bash
godot --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd
```

Substitua `godot` pelo seu executável do Godot 4.7.2 ou 4.8 (no Windows, use a versão `_console.exe` para saída padrão e
códigos de retorno). Para rodar suítes específicas, passe filtros de nome após `--`, como `-- camera input`. Encerra
com código `1` se houver qualquer falha. Detalhes: [Testes](docs/pt_BR/testing.md).

## Roteiro

- Um exemplo em C# em `csharp/` compartilhando os níveis de `shared/world/levels/`.
- Animações esqueléticas controladas por sinais e consultas de `GroundCharacter` em uma `AnimationTree`.

## Licença

MIT — veja [LICENSE](LICENSE). Exceção: `icon.svg`, o logotipo do Godot por Andrea Calabró, licenciado sob CC BY 4.0.

---

*Esta página corresponde ao Iso & Orbit 2.0.0.*

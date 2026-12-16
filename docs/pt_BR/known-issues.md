<!-- translation of docs/en/known-issues.md @ 5339a8efc4d1 -->
# Problemas conhecidos

> Esta é uma tradução do [original em inglês](../en/known-issues.md).
> Onde houver diferenças, a versão em inglês é a correta.

[← Índice da documentação](index.md)

Limitações atuais do projeto e peculiaridades da engine Godot, com soluções práticas.

## Limitações

- **Somente mouse e teclado:** Não há suporte a controle (gamepad).
- **Sem menu interno de remapeamento de teclas:** Edite atalhos em **Project → Project Settings → Input Map** (Projeto →
  Configurações do Projeto → Mapa de Entrada) ou via `InputMap` no código. A interface atualiza os nomes das teclas
  automaticamente, mas não há tela de remapeamento, checagem de conflitos nem arquivo de salvamento de atalhos (veja
  [Nomes de teclas nos textos](systems/ui.md#nomes-de-teclas-nos-textos)).
- **Sem animações esqueléticas:** Os modelos de personagem incluídos são primitivas estáticas com balanço procedural do
  cajado (`HandSway`). `GroundCharacter` expõe todos os sinais e consultas de que uma `AnimationTree` precisa — estado,
  misturas de locomoção, movimento e aceleração locais, ciclo de marcha e superfícies do chão (veja
  [O que o personagem informa](systems/locomotion.md#o-que-o-personagem-informa)).
- **Rolamento da borda da cápsula em degraus:** Como a base arredondada da cápsula toca as quinas dos degraus em ângulos
  íngremes, a velocidade horizontal cai para ~70% por cerca de um tick por degrau e a subida posiciona o corpo alguns
  centímetros além da borda. Use um colisor de rampa invisível para escadarias longas (veja
  [Escadas e rampas](systems/locomotion.md#escadas-e-rampas)).
- **A flutuação é apenas visual:** `CharacterHover` eleva o modelo sem elevar a cápsula de colisão; por isso, tetos
  baixos podem atravessar o modelo, `OrbitCameraRig.focus_height` e `CameraArm.occlusion_points` permanecem na altura do
  corpo, e o corpo ainda cai em vãos.
- **O eixo superior deve ser +Y:** `GroundCharacter` e seus auxiliares exigem `up_direction = Vector3.UP`.
- **Sem desvio dinâmico entre personagens em movimento:** `NavigationMover` não usa desvio RVO. Personagens móveis na
  camada de física 2 colidem e bloqueiam uns aos outros, e `PatrolController` pausa até o caminho ficar livre. NPCs
  parados nos marcos ficam na camada 1 e são incluídos na geração da malha de navegação.
- **As malhas de navegação são pré-calculadas:** Movimentos de obstáculos em tempo de execução não atualizam caminhos;
  gere a malha novamente no editor após alterar a geometria do nível (veja
  [Regenerando a malha de navegação](systems/world-and-navigation.md#regenerando-a-malha-de-navegação)).
- **Engine e renderizador testados:** A demo completa é verificada no Godot 4.7.2 e 4.8, Jolt Physics e Forward+. As
  suítes principais de locomoção, personagem, replay e fontes de movimento também passam em GodotPhysics3D (veja
  [Taxas de física e suítes opcionais](testing.md#taxas-de-física-e-suítes-opcionais)). `OccludedSilhouette` requer
  suporte a buffer de estêncil.

## Entrada

- **Cliques com BEM executam ao soltar:** Como `PointClickMoveInput` aguarda até `hold_delay` (0,2 s) para distinguir
  clique de segurar, um clique dispara ~0,1 s depois do pressionamento em vez de no momento do toque. Isso evita que
  segurar BEM vire primeiro em direção ao ponto inicial do clique (veja
  [Clicar ou segurar](systems/input.md#clicar-ou-segurar)).
- **Restrições ao reposicionamento do cursor em algumas plataformas:** `keep_aim_on_camera_turn` move o ponteiro do
  sistema operacional por `Viewport.warp_mouse()`. Em servidores gráficos que bloqueiam mover o cursor (como Wayland), o
  rumo da corrida continua preservado enquanto o cursor visível permanece fixo na tela.
- **Alternância de rotas no modo segurar `FOLLOW_POINT`:** A reconstrução contínua de caminhos perto de rampas ou
  plataformas elevadas pode alternar entre rotas; use o modo padrão `STEER` quando precisar de controle direto em
  mudanças de elevação.
- **Soltura de tecla modificadora na aba integrada Game (Jogo):** Trocar o foco da aba integrada **Game** (Jogo) do
  Godot para o editor pode engolir eventos de soltura de tecla. `CharacterActionInput` limpa corridas rápidas (sprint)
  travadas por tecla modificadora no próximo evento de mouse ou teclado. Se as Teclas de Aderência do Windows forem
  ativadas (cinco toques em Shift), desative as Teclas de Aderência nas configurações do Windows (veja
  [Shift não fica preso](systems/input.md#shift-não-fica-preso)).

## Câmera

- **Colisores adjacentes atrás de um obstáculo:** Os shape casts do Jolt não relatam colisores já sobrepostos no início
  do lançamento. Quando outro colisor está logo atrás do obstáculo que contém a câmera (como uma cerca antes de um
  penhasco), `CameraArm` testa o volume inicial separadamente e busca mais perto do alvo (veja
  [Detecção de obstáculos da
  câmera](systems/camera.md#como-o-braço-distingue-espaço-livre-atrás-de-um-obstáculo-de-estar-dentro-de-um-corpo)).
- **Movimento em degraus sem interpolação de física:** A interpolação de física vem ativada por padrão. Desativá-la
  (**Configurações (F10) → Exibição → Interpolação de física**) faz as posições do personagem e da câmera avançarem a
  60 Hz, parecendo irregulares em monitores acima de 60 Hz e causando oscilação em curvas durante o acompanhamento
  automático da câmera.

## Testes

- **Esgotamento da fila de tarefas do Jolt sob `--fixed-fps`:** O Jolt libera uma tarefa física apenas depois que o pool
  de threads de trabalho conclui sua execução (limite do pool: 2048 tarefas). Sob `--fixed-fps` em modo headless, os
  quadros rodam em sequência mais rápido do que o pool acorda, imprimindo *"Jolt Physics job system exceeded the maximum
  number of jobs"* e fazendo falhar executores de teste que contam avisos. `tests/run_checks.gd` evita isso
  sincronizando uma tarefa enfileirada por quadro de física em `_physics_process()`; um executor ou ferramenta própria
  que avance a física dessa forma precisa da mesma espera. Jogos em tempo real não são afetados.

## Renderização

- **Buffer de estêncil experimental:** `OccludedSilhouette` lê o buffer de estêncil em passagens transparentes (recurso
  experimental no Godot 4.5+); verifique primeiro este addon se versões futuras do Godot mudarem a sintaxe de shaders de
  estêncil.
- **Eixo Y de projeção invertido nos shaders no Godot 4.7:** Em D3D12 e Vulkan, `PROJECTION_MATRIX[1][1]` é negativo nos
  shaders. O shader de borda da silhueta usa `abs()` para que a conversão de fração de tela para metros nunca fique
  negativa e oculte o contorno.

## Arquivos do projeto

- **Rotações arredondadas disparam avisos de "escala não uniforme":** Salvar valores de base de `Transform3D` em `.tscn`
  com apenas 4 dígitos causa desvio no comprimento dos eixos > `1e-5`. Serialize sempre valores `Transform3D` com
  precisão completa (9 dígitos significativos).
- **`shared/` ainda mantém alguns acoplamentos em GDScript:** As cenas de nível, `teleport_pad.tscn` e
  `brazier_lever.tscn` anexam `point_of_interest.gd`, `spawn_point.gd`, `level_portal.gd` e `interactable.gd`; os níveis
  da demo instanciam patrulhas de `gdscript/npc/` e o barco de `gdscript/things/`; os prefabs da alavanca e do braseiro
  anexam `lever.gd` e `brazier.gd` de `gdscript/things/`; e `shared/world/` contém `WorldLighting`,
  `shader_includes.gd` e quatro scripts de objetos (`static_prop.gd`, `flicker.gd`, `hover_spin.gd`,
  `interact_zone_ring.gd`). Um porte em C# precisará de componentes C# equivalentes ou marcadores independentes de
  linguagem.
- **Vazamento de reprodução de áudio em saída imediata no modo headless:** Sob `--fixed-fps`, o tempo simulado do jogo
  ultrapassa a reprodução de áudio em tempo real, de modo que sair imediatamente após passos pode relatar objetos
  `AudioStreamPlayback` vazados. Libere a cena e aguarde brevemente antes de encerrar (`tests/run_checks.gd` aguarda
  0,1 s).
- **Vazamento de include de shader em thread ao sair (Godot 4.7):** Carregar um nível em segundo plano via
  `LevelHost.change_level()` ou `LevelSet.add_level()` quando um include `.gdshaderinc` nunca foi carregado na thread
  principal vaza um `RefCounted` por include ao encerrar
  ([godotengine/godot#120661](https://github.com/godotengine/godot/issues/120661)). Mantenha todos os includes de shader
  pré-carregados na inicialização (como faz `shared/world/shaders/shader_includes.gd` via **Project → Project Settings →
  Globals → Autoload** / Projeto → Configurações do Projeto → Globais → Autoload; liste os includes do seu próprio jogo
  da mesma forma). `tests/level_load_leak_checks.gd` carrega cada nível da demo em um processo Godot separado e falha
  em qualquer vazamento ao sair, então detecta um include ausente dessa lista.

---

*Esta página corresponde ao Iso & Orbit 2.0.1.*

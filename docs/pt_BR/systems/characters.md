<!-- translation of docs/en/systems/characters.md @ da7ef4bb0fab -->
# Personagens

[← Índice da documentação](../index.md)

> Esta é uma tradução do [original em inglês](../../en/systems/characters.md). Onde houver diferenças, a versão em
> inglês é a correta.

Os modelos de personagens são montados a partir de malhas primitivas (cápsulas, cilindros, esferas, prismas) por um
script e mantidos separados da lógica de jogo em `shared/characters/`. Qualquer modelo pode servir como o herói do
jogador ou como um NPC do nível. Para copiar o herói jogável montado para outro projeto, siga
[Transferindo o herói da demo para o seu projeto](../integration.md#transferindo-o-herói-da-demo-para-o-seu-projeto);
para predefinições de movimento e câmera, veja [Configurações](../configurations.md).

## Modelos e equipamentos

| Modelo (`shared/characters/models/`) | Aparência | Equipamento |
|---|---|---|
| `knight.tscn` | Cavaleiro: armadura de placas, elmo fechado com visor em T e crista vermelha, sobreveste vermelha com cruz, ombreiras | Espada, escudo redondo com cruz |
| `ranger.tscn` | Patrulheiro: capuz verde com cauda, olhos pálidos na sombra, aljava de flechas nas costas | Arco |
| `mage.tscn` | Mago: manto roxo em sino com debrum dourado, chapéu pontudo dobrado, barba branca | Orbe brilhante flutuante com anéis, grimório |
| `dwarf.tscn` | Anão: baixo e largo, barba ruiva com conta, nariz, elmo com chifres | Machado de duas mãos |
| `rogue.tscn` | Ladino: capuz escuro, olhos amarelos, máscara vermelha, capa de três painéis, bolsa no cinto | Duas adagas (esquerda em empunhadura invertida) |

Convenções compartilhadas pelos cinco modelos independentes acima:

- O modelo aponta para −Z com os pés na posição local `(0, 0, 0)`.
- As mãos são soquetes vazios `Node3D` chamados `RightHand` e `LeftHand`. Instancie uma arma ou item de `equipment/`
  (cajado, espada, escudo, arco, machado, adaga, livro, orbe) como filho de um nó de mão; a origem da cena do
  equipamento é o ponto de empunhadura. Troque armas substituindo o filho do nó de mão no editor ou em tempo de
  execução; gire o filho para ajustar a inclinação da arma.
- Materiais compartilhados de equipamentos (aço, latão, couro, osso, gemas e olhos brilhantes) ficam em
  `shared/characters/materials/`; materiais de shader específicos de aparência ficam em
  `shared/characters/materials/looks/`. As cores de corpo e vestes vêm desses shaders, não dos materiais compartilhados
  do mundo.

## Aparências do herói

O herói jogável usa uma de dez aparências de mago (aparência 8, Necromante, por padrão), colocada em
`Hero/Character/Visual/Hover/Model` para girar com `Visual` e flutuar com `Hover`. Todas as dez aparências cabem na
cápsula de colisão do jogador, fornecem `EyeRight` e `EyeLeft` e carregam um cajado em `RightHand`.

| # | Aparência | Destaques |
|---|---|---|
| 1 | Mago da Tempestade | Manto ardósia com raios e barra brilhante, nuvens de tempestade nos ombros, crista do capuz e olhos faiscantes, cajado de raio globular |
| 2 | Cronomante | Manto turquesa e bronze, mostrador de relógio no peito, auréola de relógio, engrenagens flutuantes, óculos de latão com lentes âmbar, cajado de ampulheta |
| 3 | Místico Encapuzado | Capuz fundo e capa; sem rosto exceto por dois olhos âmbar brilhantes na sombra |
| 4 | Astrólogo | Manto azul-noturno estrelado, chapéu de lua, olhos largos voltados para o alto, cajado de estrela com anéis |
| 5 | Piromante | Manto escarlate com chamas na barra, nos ombros e na coroa, olhos ígneos, cajado de fogo |
| 6 | Criomante | Manto branco com pele na barra, coroa de gelo e cristais nos ombros, olhos azul-brilhantes, cajado de cristal |
| 7 | Druida | Manto marrom, capa de folhas, galhadas ramificadas, olhos âmbar de pupila vertical, cajado retorcido de semente |
| 8 | Necromante | Manto preto e violeta esfarrapado, gola em leque, luzes verdes nas órbitas, crânio no ombro e no cajado |
| 9 | Arquimago | Mantos branco e dourado, barba, chapéu alto de safira, olhos de safira com monóculo, anel rúnico na cintura |
| 10 | Mago de Batalha | Manto curto, ombreiras de placas, capa, poções no cinto, livro no quadril, olhos dourados sob sobrancelhas severas, cajado-lança |

Os modelos ficam em `shared/characters/models/mage_options/` e seus cajados em
`shared/characters/equipment/staff*.tscn`. `RightHand` fica a 0,52 m do eixo do corpo para os cajados não tocarem os
mantos (0,55 m no Arquimago, 0,49 m no Mago de Batalha). As aparências do herói fornecem apenas `RightHand`; o livro do
Mago de Batalha se prende a `LeftHip`.

No nível inicial (`shared/world/levels/world/world.tscn`), todas as dez aparências ficam em fila numerada ao sul do muro
sul (a leste da abertura), olhando para o sul com uma passagem desobstruída à frente.

## CharacterAppearance

Alterna o modelo do herói em tempo de execução (**Configurações (F10) → Personagem → Aparência do herói**).
`set_look(number)` libera o modelo atual, instancia o novo sob o mesmo `model_name`, redefine sua interpolação de física
(evitando um deslizamento de um quadro a partir da origem do mundo) e passa o `RightHand` do novo modelo para
`HandSway`. `OccludedSilhouette` detecta novas malhas automaticamente.

| Propriedade | Padrão | Significado |
|---|---|---|
| `slot` | — | Nó contêiner que guarda o modelo (`Visual/Hover` no jogador, abaixo do nó `Visual` girado por `GroundCharacter`) |
| `model_name` | `Model` | Nome de nó atribuído ao modelo instanciado dentro de `slot` |
| `models` | — | Lista de modelos `PackedScene` selecionáveis; os números de aparência são índices iniciados em 1 nesta lista |
| `hand_sway` | — | `HandSway` opcional redirecionado para a mão do novo modelo ao trocar |
| `hand_path` | `RightHand` | Caminho relativo dentro da cena do modelo até o nó da mão do item segurado |

`get_look()` retorna o índice ativo iniciado em 1 (`0` se o modelo atual não estiver em `models`), e `get_model()`
retorna o nó do modelo ativo ou `null`. Sinal: `look_changed(model)`. A propriedade `look` encapsula `get_look()` e
`set_look()`, permitindo que sistemas de salvamento ou esquemas de rede vinculem a aparência por um caminho de
propriedade.

### Usando seu próprio modelo com o herói jogável

1. Abra sua cópia de `gdscript/player/player.tscn` (ou substitua a instância `Character` dentro de `playable_hero.tscn`
   preservando caminhos de nós ou reatribuindo os vínculos exportados de `PlayableHero`). Substitua `Visual/Hover/Model`
   pela cena do seu modelo e nomeie sua raiz como `Model`. Coloque os pés em `(0, 0, 0)` local e oriente a frente ao
   longo de −Z dentro da própria cena do modelo, deixando `Visual` livre para `GroundCharacter` girar. Redimensione a
   `CollisionShape3D` do corpo e regenere a malha de navegação se o personagem exigir folga diferente (veja
   [Camadas de física e navegação](world-and-navigation.md#camadas-de-física-e-navegação)).
2. Para oferecer aparências selecionáveis, preencha `Appearance.models` no **Inspector** (Inspetor) (números de
   aparência iniciados em 1) e dê a cada modelo um nó de mão em `Appearance.hand_path` (`RightHand` por padrão). Sem um
   item segurado, remova `RightHandSway` e limpe `Appearance.hand_sway`. `CharacterAppearance.set_look()` redireciona
   `HandSway` e `OccludedSilhouette` automaticamente.
3. Para um único modelo estático, remova `Appearance` e limpe `PlayableHero.appearance` (além de `RightHandSway` se não
   for usado). Se você mantiver `Appearance` dentro da demo completa, substitua `Appearance.models` também — caso
   contrário, `SettingsApplier` chama `set_look()` com o índice salvo na inicialização e volta para uma aparência de
   mago.

Verifique se o modelo cabe na cápsula de colisão e sob os tetos dos níveis. Quando `CharacterHover.enabled` é `true`, o
modelo visual sobe acima do corpo sem elevar seu colisor, portanto deixe folga extra nos tetos ou mantenha
`Hover.enabled` desligado. `Silhouette.target` e `CameraArm.fade_target` já apontam para `Visual`, portanto modelos
substitutos sob `Visual` são incluídos automaticamente.

## HandSway: um cajado na mão, não colado ao lado

`HandSway` (`RightHandSway` no jogador) desloca e inclina o nó da mão do modelo em relação à sua transformação de
repouso:

- **Balanço da passada:** dirigido por `GroundCharacter.get_step_phase()` em sincronia com os passos. A cada passo, a
  mão atinge um extremo alternado para a frente/trás (±7 cm) e desce 2,5 cm; a meio caminho entre os passos ela passa
  pelo centro. A inclinação do item acompanha com leve atraso (±7°). A amplitude escala com a velocidade, cresce 1,5× na
  corrida rápida (sprint) e retorna suavemente ao repouso ao parar, no ar ou quando os passos não são contados
  (`is_counting_steps()` é `false`).
- **Inclinação para a frente na corrida:** inclina o item 6° para a frente na velocidade de corrida.
- **Inércia de mola:** uma `DampedSpring` (1,8 Hz, amortecimento 0,45) lê `GroundCharacter.get_local_acceleration()`
  para que a ponta do item fique para trás na aceleração, avance na frenagem e abra para fora nas curvas sem tranco em
  escadas. Tocar o chão (`touched_floor`, incluindo pousos suaves) abaixa a mão proporcionalmente à velocidade de queda;
  pular a abaixa levemente. `tilt_per_acceleration` positivo (0,45°) atrasa em relação à aceleração; negativo inclina a
  favor dela.

`HandSway` executa no tick de física após `GroundCharacter`, portanto a interpolação de física o suaviza da mesma forma
que o corpo. A fase de passo permanece contínua entre paradas: retomar após parar no meio de um passo dispara o próximo
passo em `first_step_distance` sem salto de fase. Adicione nós `HandSway` extras para uma segunda mão ou NPCs. As
propriedades de ajuste ficam em **Inspector** (Inspetor) → **Swing** e **Inspector** (Inspetor) → **Inertia**. Como
`HandSway` lê consultas públicas de `GroundCharacter`, ele funciona de forma idêntica em réplicas de rede (veja
[Controle externo e replays](locomotion.md#controle-externo-e-replays)).

## CharacterHover: flutuando acima do chão

`CharacterHover` faz o modelo visual de um `GroundCharacter` flutuar a `height` acima do chão, deslizando suavemente
sobre escadas, oscilando levemente, inclinando-se na direção do movimento e da aceleração e cedendo ao tocar o chão.
Apenas o modelo visual se move — o corpo de colisão continua andando em rampas, subindo escadas, pulando, obedecendo a
`LedgeGuard` e conduzindo a câmera normalmente. Um recurso `FallSettings` opcional sobrescreve a velocidade de queda
descendente (usado na demo para uma descida flutuante lenta). Alterne na demo em
**Configurações (F10) → Personagem → Flutuar acima do chão**.

Coloque `CharacterHover` entre `Visual` e `Model`:

```
Player (GroundCharacter)   Hero/Character na demo
└── Visual                 girado por GroundCharacter na direção de orientação do movimento
    └── Hover              CharacterHover: eleva, oscila e inclina a si mesmo
        └── Model          aparência ativa; CharacterAppearance.slot aponta para Visual/Hover
```

Como `GroundCharacter` grava apenas a rotação de `Visual` e `CharacterHover` grava apenas sua própria transformação, os
dois nunca disputam controle. Modelos colocados em `CharacterAppearance.slot` (`Visual/Hover`) são captados
automaticamente por `OccludedSilhouette` e `CameraArm.fade_target`. A inclinação do modelo é calculada nos eixos locais
de `Visual`, portanto girar `Hover` para um modelo orientado de outra forma ainda inclina corretamente ao longo do
deslocamento.

### Passos

Enquanto flutua, `CharacterHover` suprime passos via `GroundCharacter.set_steps_suppressed(self, true)` — silenciando
`stepped`, o áudio de passos e o balanço de passada do cajado — e libera a supressão assim que pousa de volta no chão.
Ele nunca altera `steps_enabled`, permitindo que chaves de jogabilidade e vários componentes supressores coexistam;
sair da árvore libera a supressão e reentrar a reaplica. Ative `steps_while_floating` para criaturas que se
impulsionam ritmicamente do chão enquanto flutuam. Consulte `GroundCharacter.is_counting_steps()` para saber se os
passos estão ativos no momento.

### A queda

Quando `fall` (`FallSettings`; veja [Locomoção: A queda](locomotion.md#a-queda)) está atribuído, `CharacterHover`
registra uma sobrescrita de queda de prioridade `0` (`GroundCharacter.set_fall_override(self, fall)`) do início da
subida até o modelo pousar novamente. A subida do pulo não muda; a aceleração descendente desacelera e se limita a
`fall.max_speed`. Ativar a flutuação no meio da queda freia a velocidade descendente excedente ao longo de
`braking_time`; desativar a flutuação mantém a descida lenta até o modelo assentar, restaurando então a gravidade
normal. Sair da árvore de cena libera a sobrescrita, e deixar `fall` vazio preserva a gravidade normal.
`CharacterHover` registra sua sobrescrita de novo no início de cada subida, então ela passa a ser a mais recente das
quedas de prioridade `0` e vence os empates entre elas; qualquer sobrescrita de jogabilidade registrada em prioridade
`1` ou superior prevalece sobre ela. Reatribuir `fall` enquanto flutua atualiza a sobrescrita ativa no lugar.

A demo atribui `gdscript/player/player_floating_fall.tres` (`gravity_scale = 0.5` contra `3` do corpo, `max_speed =
2 m/s`). Do ápice de um pulo de 1 m, o herói flutuante desce em 0,68 s em vez de 0,25 s e toca o chão a 2 m/s — abaixo
de `landing_min_speed` (2,5 m/s), produzindo um `touched_floor` suave sem `landed` nem áudio de aterrissagem.

### Como acompanha o chão

No chão, `CharacterHover` desliza em direção a uma altura de chão à frente com constante de tempo `glide_time`. Como a
distância de antecipação corresponde ao atraso de suavização, rampas exibem atraso zero e escadarias traçam uma diagonal
suave sem afundar entre degraus (cerca de meio degrau abaixo de `height` estático sobre cada quina de degrau).

As sondas de antecipação avançam em incrementos ≤ 0,15 m até 0,9 m à frente; cada segmento permite variação de altura de
chão de no máximo `max_step_height` ou da rampa transitável mais íngreme, e raios que começam dentro de geometria
falham, interrompendo a varredura em paredes, cercas, vãos e bordas protegidas. Em transições de rampa, o deslizamento
arredonda cantos suavemente (queda de ~0,05 m nas dobras de 15° da rampa da demo).

Enquanto estiver no ar e no tick de pouso, o modelo acompanha o corpo 1 para 1 para que arcos de pulo e quedas sigam a
física exatamente; o deslocamento residual de deslizamento decai ao longo de `glide_time`.

Orçamento de raycast: até 7 raios por tick de física enquanto flutua e corre, 1 parado e 0 no ar ou desativado.
`GroundCharacter.teleport()` encaixa a flutuação imediatamente (concluindo qualquer subida em curso) independentemente
da interpolação de física; chame `snap()` para fazer o mesmo manualmente. `reset_physics_interpolation()` ou um salto
horizontal de mais de 1 m em um único tick também encaixa a altura deixando uma subida ativa continuar.

### A oscilação

A oscilação vertical funciona pelo tempo decorrido (`bob_period = 2.4 s`, `bob_height = 4 cm` parado) e se mistura
suavemente com a velocidade: na velocidade base de corrida ela roda `run_bob_rate` (1,5×) mais rápido com amplitude
`run_bob_scale` (0,5×) para uma flutuação mais calma e viva. A fase integra continuamente para que mudanças de
velocidade nunca causem saltos no modelo, e `random_bob_phase` dessincroniza múltiplos personagens flutuantes. A
oscilação é limitada a `height` para que o modelo nunca afunde no chão.

### Inclinação do modelo e inércia

- **Inclinação de movimento:** inclina `run_lean` (8°) na direção do deslocamento horizontal à velocidade base de
  corrida (para a frente, de lado ou para trás), escalando até `max_lean_scale` (1,5×) na corrida rápida.
- **Inércia de aceleração:** aplica `tilt_per_acceleration` por 1 m/s² de `GroundCharacter.get_local_acceleration()`,
  limitado a `max_inertia_tilt` (15°). Usa a mesma convenção de sinal de `HandSway`: positivo atrasa em relação à
  aceleração, negativo (padrão −0,25°) inclina a favor da aceleração como uma nave flutuante.
- Tanto a inclinação de movimento quanto a inércia passam por `DampedSpring` (`spring_frequency = 1.5 Hz`,
  `spring_damping = 0.5`) pivotando ao redor de `tilt_pivot_height` (0,9 m acima dos pés, perto da cintura) para que os
  pés não balancem demais.
- **Afundamento no pouso e no pulo:** `touched_floor` empurra o modelo para baixo por `landing_kick` a cada 1 m/s de
  velocidade de queda, e `jumped` aplica `jump_kick`, retornando por mola. O afundamento é limitado a `max_drop`
  (0,15 m) e à altura atual de flutuação (`landing_kick = 0.2` da demo cede ~2 cm em um pouso a 2 m/s).

### Ligando e desligando

Ativar `enabled` eleva o modelo suavemente até `height` ao longo de `rise_time` (0,5 s); desativar o assenta de volta no
mesmo tempo e restaura os passos ao tocar o chão. Oscilação, inclinação do modelo e afundamento escalam com o progresso
da subida. Definir `enabled` antes do primeiro tick de física (na cena ou pelas configurações iniciais) inicia
totalmente flutuando, sem animação de subida.

`floating_changed(floating)` é emitido no início da subida (`true`) e quando totalmente assentado (`false`).
`is_floating()` informa o estado atual e `get_hover_height()` retorna o deslocamento vertical atual do modelo acima dos
pés do corpo.

A progressão de subida/descida — junto com a supressão de passos e a sobrescrita de queda que ela alterna — registra-se
como um `CharacterTickComponent` (`GroundCharacter.add_tick_component()`; veja
[Controle externo e replays](locomotion.md#controle-externo-e-replays)), avançando deterministicamente em replays de
rollback e réplicas de rede e serializando dentro de `CharacterState`. O deslizamento visual, a oscilação e a inclinação
por mola rodam no tick de física após o corpo.

### Propriedades

| Grupo | Propriedade | Padrão | Significado |
|---|---|---|---|
| | `character` | — | `GroundCharacter` alvo (ancestral mais próximo se vazio) |
| | `enabled` | `true` (`false` em `player.tscn`) | Ativa a flutuação |
| | `height` | 0,35 m | Altura de flutuação dos pés do modelo acima do chão |
| | `rise_time` | 0,5 s | Duração da subida e do pouso (`0` é instantâneo) |
| | `steps_while_floating` | `false` | Continua contando passos enquanto flutua |
| | `fall` | — (`player_floating_fall.tres` na demo) | Sobrescrita opcional de `FallSettings` enquanto flutua |
| **Glide** | `glide_time` | 0,3 s | Tempo para cobrir 95% de uma mudança de altura do chão (`0` acompanha cada degrau diretamente) |
| **Sway** | `bob_height` | 0,04 m | Amplitude de oscilação vertical parado |
| **Sway** | `bob_period` | 2,4 s | Duração de um ciclo completo de oscilação parado (mínimo 0,5 s) |
| **Sway** | `run_bob_scale` | `0.5` | Escala de amplitude da oscilação na velocidade de corrida |
| **Sway** | `run_bob_rate` | `1.5` | Multiplicador de frequência da oscilação na velocidade de corrida |
| **Sway** | `random_bob_phase` | `true` | Aleatoriza a fase inicial da oscilação |
| **Tilt** | `run_lean` | 8° | Ângulo de inclinação na direção do deslocamento na velocidade de corrida |
| **Tilt** | `max_lean_scale` | `1.5` | Multiplicador máximo de inclinação na corrida rápida |
| **Tilt** | `tilt_pivot_height` | 0,9 m | Altura do pivô acima dos pés para inclinação |
| **Inertia** | `tilt_per_acceleration` | −0,25° por m/s² | Positivo atrasa; negativo inclina a favor da aceleração |
| **Inertia** | `max_inertia_tilt` | 15° | Inclinação máxima causada por aceleração |
| **Inertia** | `landing_kick` | `0.05` (`0.2` na demo) | Impulso descendente por 1 m/s de velocidade de queda em `touched_floor` |
| **Inertia** | `jump_kick` | 0,3 m/s | Impulso descendente na decolagem do pulo |
| **Inertia** | `max_drop` | 0,15 m | Afundamento máximo (também limitado pela altura atual de flutuação) |
| **Inertia** | `spring_frequency`, `spring_damping` | 1,5 Hz, `0.5` | Ajuste de `DampedSpring` para inclinação e afundamento |

### Pontos importantes

- Como o modelo flutua `height` mais alto que o corpo enquanto `OrbitCameraRig.focus_height` e
  `CameraArm.occlusion_points` medem a partir da origem do corpo, eleve-os se configurar uma flutuação alta.
- Tetos baixos podem cruzar um modelo flutuante porque a cápsula de colisão não sobe junto com o visual.
- `CharacterHover` suaviza escadas apenas para o modelo; use `OrbitCameraRig.height_follow_time` (0,15 s na demo) para
  suavizar a câmera.
- Se `fall.max_speed < GroundCharacter.landing_min_speed`, pulos flutuantes emitem `touched_floor` sem `landed`. Aumente
  `fall.max_speed` ou reduza `landing_min_speed` se quiser sons de aterrissagem enquanto flutua.
- Para cima deve ser +Y (`Vector3.UP`), combinando com `GroundCharacter`.
- Quando `Engine.time_scale` é `0`, tanto `CharacterHover` quanto `HandSway` mantêm suas poses (veja
  [GroundCharacter](locomotion.md#groundcharacter)).
- Réplicas de rede flutuam exatamente como personagens simulados porque `CharacterHover` lê
  `GroundCharacter.is_on_ground()` e se encaixa em teletransportes de réplica; replays de rollback avançam o progresso
  de subida em sincronia com os ticks de física.
- Configurações inválidas imprimem avisos na inicialização (flutuação fora de `Visual`, modelo ausente, flutuação
  duplicada em um personagem ou `CharacterAppearance.slot` não apontando para o hover).
- `DampedSpring` (compartilhada por `CharacterHover` e `HandSway`) expõe `update(target, frequency, damping, delta)`,
  `value`, `speed`, `keep_within(limit)` e `reset()`, subdividindo passos automaticamente em molas rígidas para manter
  estabilidade.

### Comportamento medido

Verificado em `tests/character_state_checks.gd` com padrões da demo a 60 ticks de física por segundo (oscilação
desativada nas medições de trajetória):

- Parado: 0,31–0,39 m acima dos pés (0,35 m de altura ± 4 cm de oscilação).
- Escadas a leste da plataforma: variação vertical ≤ 0,031 m por tick (contra 0,100 m subindo e 0,138 m descendo do
  corpo), monotônica ao longo do percurso, mantendo folga ≥ 0,17 m acima dos degraus.
- Ao longo da rampa: 0,347–0,350 m acima do chão com atraso zero; cede para ~0,30 m nas dobras.
- Pulo sem impulsos: mantém a altura dentro de 0,6 mm no ar e no pouso; com impulsos, cede 0,021 m em um pouso a 2 m/s.
- Queda mais lenta: pulo de 1 m atinge ápice de 1,000 m e toca o chão a 2,00 m/s sem `landed`. Ativado no meio da queda
  a 6,4 m/s, desacelera para 2,2 m/s em 0,3 s (≤ 0,67 m/s por tick); desativado no meio da queda, mantém 2 m/s por 30
  ticks de pouso antes de retomar gravidade de 29,4 m/s².
- Na borda protegida da plataforma, contra um bloco de 0,4 m e diante de um terraço murado: zero queda ou elevação
  indevida.
- Alternado no meio da corrida: ≤ 0,018 m por tick; assenta em 31 ticks (`rise_time = 0.5 s`) e restaura passos. Salvo
  ligado na inicialização, o herói flutua desde o quadro 1.

## OccludedSilhouette: uma forma, a arma contornada, uma borda

Quando paredes, montanhas, casas ou árvores escondem o herói, `OccludedSilhouette` desenha uma silhueta azul-clara plana
com o equipamento segurado contornado por cima e uma borda externa luminosa ao redor de toda a figura.

`OccludedSilhouette` (`Silhouette` em `player.tscn`) atribui `material_overlay` a toda malha sob `target` — incluindo
malhas adicionadas depois via `SceneTree.node_added` (como aparências ou armas trocadas) — sem modificar os materiais
base do modelo, portanto o mesmo modelo colocado em outro lugar do nível não tem silhueta. Malhas do corpo e malhas sob
`gear_nodes` (`RightHand`, `LeftHand`) recebem cadeias de passes distintas; atualize `gear_nodes` para nomes de soquetes
personalizados (nós não correspondentes usam a cadeia do corpo). Qualquer `material_overlay` pré-existente nessas malhas
é substituído.

Um buffer de estêncil garante que cada pixel da tela seja sombreado uma vez: cada passe desenha apenas onde o valor do
estêncil é menor que o seu e grava imediatamente seu próprio valor (`stencil_mode read, write, compare_greater, N`). Os
shaders e materiais ficam em `addons/iso_orbit/occluded_silhouette/`:

| Passe | `render_priority` | Estêncil | Finalidade |
|---|---|---|---|
| `silhouette_mask` | `1` | grava `4` | Passe invisível com teste de profundidade que marca pixels visíveis do personagem para os passes de silhueta pularem |
| `silhouette_body` | `2` | `< 2` → `2` | Preenchimento plano do corpo fundindo partes sobrepostas em uma forma limpa |
| `silhouette_gear` | `3` | `< 3` → `3` | Preenchimento mais claro para equipamentos segurados desenhado sobre o corpo com seu próprio contorno |
| `silhouette_outline` | `4` | `< 1` → `1` | Borda externa inflada ao longo das normais de vértice em 0,4% da altura da tela, desenhada apenas fora da silhueta completa |

Os passes renderizam somente onde um oclusor está pelo menos 30 cm mais próximo que o fragmento (a linearização de
profundidade fica em `silhouette_common.gdshaderinc`). Como objetos transparentes ordenam primeiro por
`render_priority`, cada passe executa em todas as malhas antes do início do passe seguinte. Para mudar a folga de 30 cm,
edite `min_gap` juntos nos materiais de corpo, equipamento e contorno antes da cena iniciar (`OccludedSilhouette` monta
suas cadeias em `_ready()`).

`outline_enabled` (**Configurações (F10) → Exibição → Contorno da silhueta atrás de obstáculos**) alterna o passe final
de borda. A espessura da borda é `width` em `silhouette_outline.tres`; as cores são `color` no material de cada passe.

Verificado no renderizador Forward+. No Godot 4.5+, leituras de estêncil são experimentais e exigem passes
transparentes. No Godot 4.7 (D3D12 e Vulkan), o Y de projeção do shader é invertido (`PROJECTION_MATRIX[1][1] < 0`),
portanto o shader de contorno usa `abs()` ao converter fração de tela em metros para evitar que a borda inverta e
desapareça.

## Editando os modelos

Embora gerados originalmente a partir de primitivas por um script, os arquivos `.tscn` de personagens são cenas padrão
do Godot e podem ser editados diretamente no editor.

---

*Esta página corresponde ao Iso & Orbit 2.0.0.*

<!-- translation of docs/en/systems/input.md @ 953ad657409c -->
# Entrada

[← Índice da documentação](../index.md)

> Esta é uma tradução do [original em inglês](../../en/systems/input.md). Onde houver diferenças, a versão em inglês
> é a correta.

Dois nós traduzem a entrada do jogador em comandos de movimento e de ação. Nenhum deles move o corpo diretamente.

- `PointClickMoveInput`: BEM, BDM e BDM + WASD → `NavigationMover.move_to()`, `steer()` e `stop()`.
- `CharacterActionInput`: Shift e Space (Espaço) → `GroundCharacter.sprint_requested` e `jump()`.

Ambos ficam na cena do herói jogável (`gdscript/player/playable_hero.tscn`), e não em `player.tscn`, para que a mesma
cena de personagem possa ser controlada por IA. Para a visão voltada ao jogador, veja [Controles](../controls.md). Para
copiar o herói montado para outro projeto, siga
[Transferindo o herói da demo para o seu projeto](../integration.md#transferindo-o-herói-da-demo-para-o-seu-projeto);
para combinações predefinidas, veja [Configurações](../configurations.md).

## PointClickMoveInput

| Entrada | Comando |
|---|---|
| Clique com BEM no chão | `move_to(point)`: lança um raio de física a partir da câmera contra `ground_mask` |
| Segurar BEM | `steer()` em direção ao cursor, ou `move_to()` até o ponto no chão sob ele, conforme `hold_mode` |
| Segurar BDM e depois BEM (ou ambos dentro de `hold_delay`) | `steer()` na direção frontal da câmera; A e D desviam na diagonal para a frente (`keys_with_camera_steer`) |
| Segurar BEM e depois BDM | Nenhum novo comando: segurar BEM continua guiando pela sua mira enquanto BDM orbita a câmera (`look_around_while_held`) |
| BDM + WASD | `steer()` em relação à câmera no modo `SIDESTEP` ou `TURN` (`keys_with_camera`); `stop()` ao soltar |

A prioridade dos comandos em cada tick de física é resolvida em um único lugar (`_physics_process()`): segurar BEM tem
precedência; caso contrário, BDM + WASD controlam o personagem. Com isso, soltar BEM enquanto BDM e W continuam
pressionados não para o personagem — BDM + W assumem imediatamente.

Por outro lado, soltar BDM durante uma corrida com BEM + BDM preserva o rumo frontal da câmera (`keep_camera_course`). O
cursor assume o controle assim que o mouse se move mais de 8 px após `cursor_takeover_delay` (0,2 s, evitando a troca
acidental enquanto a mão termina de orbitar), começando por um ponto de mira 4 m à frente do personagem ao longo desse
rumo. Até lá, soltar BEM freia suavemente nesse mesmo rumo, de modo que soltar BEM e BDM em qualquer ordem faz parar
sem guinar para uma posição antiga do cursor. Quando `keep_camera_course` é `false`, o cursor assume
imediatamente ao soltar BDM a partir de sua posição na tela antes da órbita, o que pode fazer o personagem virar
bruscamente.

### Olhando em volta durante a corrida

Pressionar BDM enquanto segurar BEM já está guiando o personagem em direção ao cursor apenas orbita a câmera
(`look_around_while_held` é `true` por padrão): o jogador quer olhar em volta, não entregar o movimento à câmera. Quando
essa opção está desativada, pressionar BDM vira o personagem imediatamente para a direção frontal da câmera; com o
acompanhamento automático da câmera desligado, raramente é para lá que o jogador quer correr. A ordem dos botões é
registrada no instante em que BDM é pressionado:

- **Durante a condução pelo cursor (BEM segurado além de `hold_delay`):** modo olhar em volta — BDM apenas orbita a
  câmera.
- **Antes de BEM virar segurar (dentro de `hold_delay`, 0,2 s) ou com BDM pressionado primeiro:** corrida guiada pela
  câmera, seguindo sua direção frontal.
- **Durante segurar BEM que ainda mantém o rumo da câmera após soltar BDM (`keep_camera_course`):** retoma a corrida
  guiada pela câmera. Assim que o mouse se mover e a condução pelo cursor assumir, o próximo pressionamento de BDM entra
  no modo olhar em volta.

Esse comportamento pressupõe que `camera_steer_action` orbita a câmera por meio de `OrbitCameraRig.rotate_action` (ambos
usam `camera_rotate` por padrão), de modo que mover o mouse com BDM não desloca a mira do cursor. Se você usar outra
ação ou uma câmera que não orbita com `camera_steer_action`, defina `look_around_while_held` como `false`. Enquanto olha
em volta, WASD não têm efeito porque segurar BEM continua no comando.

Durante o modo olhar em volta, a direção não segue o movimento bruto do mouse: ela acompanha o ponto de mira no chão em
relação aos pés do personagem (o mesmo mecanismo usado por `keep_aim_on_camera_turn`). No modo `STEER`, o personagem
corre em direção a esse ponto no chão enquanto o mouse orbita a câmera. Ao soltar BDM, o cursor oculto retorna a esse
ponto e o movimento do mouse volta a guiar. Se uma órbita ampla levar o ponto de mira para fora da tela, o componente o
aproxima ao longo do mesmo rumo para evitar uma curva brusca na borda da janela.

No modo `FOLLOW_POINT`, o destino permanece fixo em relação aos pés do personagem enquanto se olha em volta e também
depois, até o mouse se mover (mais de 8 px após `cursor_takeover_delay`, igual a `keep_camera_course`), para que o
personagem mantenha seu rumo em vez de chegar cedo demais. Relançar o raio de um novo ângulo de câmera sobre a mesma
área do chão poderia atingir uma rampa ou plataforma no caminho. Se segurar BEM já tivesse chegado aos pés, não há
deslocamento a preservar e o personagem permanece parado. Depois de soltar BDM, o cursor mira o ponto preservado a
partir do novo ângulo, salvo se um obstáculo agora o encobrir.

Se BEM for solto enquanto BDM ainda orbita a câmera, o cursor oculto reaparece sobre seu ponto de mira preservado assim
que BDM é solto — e não na posição restaurada pelo rig da câmera antes da órbita.

Quando `keep_aim_on_camera_turn` é `false`, o cursor permanece fixo na tela e a órbita gira a corrida junto com a câmera
(uma órbita de 90° gira a corrida em 90°), assim como o acompanhamento automático da câmera. Para alternar do modo olhar
em volta para a corrida guiada pela câmera sem parar, solte e pressione BEM novamente mantendo BDM segurado. Quando
`look_around_while_held` é `false`, segurar BEM e BDM juntos guia pela visão da câmera independentemente da ordem de
pressionamento.

### Clicar ou segurar

Um pressionamento de BEM (`move_action`) passa a ser tratado como segurar após `hold_delay` (0,2 s). Até esse atraso
terminar, o personagem mantém seu estado atual (parado ou continuando o movimento em curso), e não aparecem marcador de
clique nem novo caminho.

- **Solto antes de `hold_delay` (clique):** o personagem corre por um caminho de navegação até o ponto no chão
  amostrado no momento em que BEM foi pressionado, mesmo que o cursor tenha se movido depois.
  `destination_picked(point)` é emitido, exibindo o marcador de clique até o personagem chegar ou até segurar BEM ou as
  teclas de movimento cancelarem o caminho.
- **Segurado além de `hold_delay` (segurar):** `hold_started` é emitido e o personagem passa a seguir o cursor
  imediatamente, sem primeiro se virar para o ponto pressionado. Calcular um caminho ao pressionar começaria a girar o
  personagem ao redor de obstáculos próximos, o que pode apontar para longe do cursor.

Como a detecção de clique aguarda a soltura de BEM, um clique começa cerca de 0,1 s mais tarde do que no instante do
pressionamento. Durante `hold_delay`, o cursor permanece onde o mouse o levou e o acompanhamento automático da câmera
continua sem interrupção. Quando o pressionamento vira segurar, a condução começa a partir da posição atual do cursor.
`hold_pending_changed(true)` sinaliza essa janela de espera e `hold_pending_changed(false)` a encerra; a cena do herói
jogável não se conecta a esse sinal. Não conecte `hold_pending_changed` a `OrbitCameraRig.set_follow_paused()` (como
versões anteriores à 1.3.0 faziam): cada clique pausaria e reiniciaria um giro de acompanhamento ativo da câmera.

Se BDM (`camera_steer_action`) já estiver segurado quando BEM for pressionado, a detecção de clique é ignorada e o
personagem passa imediatamente a seguir a direção frontal da câmera.

### Modos de segurar

`hold_mode` (**Configurações (F10) → Controles → BEM segurado**):

- `STEER` (padrão): guia diretamente em direção ao cursor, sem busca de caminho. O personagem desliza ao longo de
  obstáculos e sobe rampas na direção do cursor. Dentro de `steer_dead_zone` (0,5 m ao redor do personagem), a direção
  de condução fica travada para evitar trepidação causada por pequenos movimentos do cursor. Soltar BEM freia suavemente
  até parar.
- `FOLLOW_POINT`: segue um caminho de navegação até o ponto no chão sob o cursor. O caminho é reconstruído conforme o
  cursor se move, então perto de mudanças de elevação (como uma rampa ou borda de plataforma) a rota pode alternar entre
  caminhos alternativos. Soltar BEM deixa o personagem terminar a corrida até o último ponto amostrado e emite
  `destination_picked(point)`. Quando `stop_on_release` é `true`, soltar BEM freia no lugar; cliques curtos com BEM
  continuam correndo até o ponto escolhido. Se nenhum caminho for encontrado, o controlador de deslocamento recua para
  movimento em linha reta, e um caminho parcial pode parar antes do ponto solicitado (veja
  [Locomoção](locomotion.md#navigationmover)).

### Teclas com BDM

As teclas de movimento (WASD por padrão) só ficam ativas enquanto BDM (`camera_steer_action`) está segurado, quando a
câmera orbita com o mouse e o cursor fica capturado. Sem BDM, WASD não têm efeito. Selecione `OFF`, `SIDESTEP` ou `TURN`
separadamente para BDM sozinho (`keys_with_camera`) e para BEM + BDM juntos (`keys_with_camera_steer`) em
**Inspector** (Inspetor) → **Keys**.

| Entrada | `SIDESTEP` | `TURN` |
|---|---|---|
| BDM + W | Para a frente, ao longo da visão da câmera | Para a frente, ao longo da visão da câmera |
| BDM + A / D | De lado, olhando na direção frontal da câmera | Vira para a esquerda / direita e se move nessa direção |
| BDM + S | Para trás, olhando na direção frontal da câmera (mais lento) | Dá meia-volta e corre em direção à câmera |
| Duas teclas (W + A, S + D etc.) | Na diagonal, olhando na direção frontal da câmera | Na diagonal, olhando na direção do movimento |
| BEM + BDM + A / D | Na diagonal para a frente, olhando na direção frontal da câmera | Na diagonal para a frente, olhando na direção do movimento |

Ambas as propriedades têm padrão `SIDESTEP` no script; a demo e `playable_hero.tscn` sobrescrevem ambas para `TURN`.
Definir `keys_with_camera_steer` como `OFF` desativa A e D durante o movimento com BEM + BDM, enquanto BEM + BDM
continuam guiando pela visão da câmera. Desativar a própria condução com BEM + BDM exige limpar `camera_steer_action`, o
que também desativa o modo olhar em volta e o movimento com BDM + WASD.

O movimento diagonal usa velocidade total de corrida. O movimento para trás é mais lento: `NavigationMover` escala a
velocidade conforme o quanto a direção de movimento se opõe ao vetor de orientação (veja
[Locomoção](locomotion.md#navigationmover)). No modo `SIDESTEP`, `PointClickMoveInput` passa a direção frontal da câmera
como argumento `facing` de `steer(direction, facing)`. Após parar, o personagem mantém essa orientação até que um clique
ou segurar BEM o vire na nova direção de corrida.

Soltar as teclas de movimento ou BDM freia o personagem suavemente. Segurar apenas BDM (sem teclas de movimento) não
cancela um caminho de clicar para mover, permitindo orbitar a câmera enquanto corre até um ponto clicado. Pressionar
qualquer tecla de movimento com BDM cancela esse caminho e faz o marcador de clique esmaecer. As teclas de movimento
leem as ações `move_forward`, `move_back`, `move_left` e `move_right` de
**Project → Project Settings → Input Map** (Projeto → Configurações do Projeto → Mapa de Entrada), vinculadas pela
posição física da tecla (veja [Configuração do projeto](../project-setup.md#ações-de-entrada)).

### Comportamento do cursor ao segurar BEM

**Cursor oculto (`hide_cursor_while_held`, ativado por padrão).** Um clique curto mantém o cursor visível. Após
`hold_delay`, o cursor some e volta à posição de mira ao soltar o botão. No macOS, `MOUSE_MODE_CAPTURED` mantém o
ponteiro do sistema no centro da janela e o movimento relativo do mouse controla a direção do personagem. Nas demais
plataformas, o modo é `MOUSE_MODE_CONFINED_HIDDEN`. Ao soltar o BDM depois de girar a câmera com o BEM ainda pressionado,
o controle volta ao personagem com o cursor oculto. Ao pausar, o cursor reaparece imediatamente. Se a janela ou o
aplicativo perder o foco, o pressionamento também é cancelado. `is_cursor_hidden()` indica se o componente mantém
o cursor oculto.

**Cursor visível no macOS.** Com `hide_cursor_while_held` desativado, a demonstração desenha o cursor na mira e mantém
o ponteiro do sistema capturado. Isso impede que o Dock e as bordas da janela mudem o cursor, inclusive em tela cheia.
A mira para onde a seta ainda cabe por inteiro. Ao soltar o botão esquerdo, o ponteiro do sistema volta à mira.
Quando o componente é usado sem um recurso para desenhar o cursor, o ponteiro visível fica livre.

**Rastreamento de mira (`keep_aim_on_camera_turn`, `true` por padrão):** enquanto BEM está segurado, a direção de
condução vem da posição do cursor na tela. Se a câmera gira enquanto o cursor permanece parado na tela, outro ponto do
chão passa sob o cursor, fazendo personagem e câmera se perseguirem em círculos. Assim que um pressionamento de BEM vira
segurar, esta opção move o ponto de mira junto com o mundo para que o personagem mantenha um rumo firme enquanto a
câmera gira (tanto no acompanhamento automático quanto ao olhar em volta com BDM). Mover o mouse continua guiando
normalmente. Durante `hold_delay`, antes de iniciar o segurar, o cursor não é alterado.

Quando `keep_aim_on_camera_turn` é `false`, a condução se comporta como um volante: manter o cursor à direita curva o
personagem para a direita até o cursor ficar exatamente à frente. Em plataformas que não permitem reposicionar o cursor
(como Wayland), o rumo da corrida ainda é preservado enquanto o cursor visível permanece no lugar.

O ajuste do cursor roda em `_process()` depois que a câmera atualizou para o quadro renderizado (`process_priority = 1`
contra `0` do rig da câmera). `PointClickMoveInput` lê `Camera3D` diretamente e não tem dependência de `OrbitCameraRig`.

### Propriedades

| Grupo | Propriedade | Padrão | Significado |
|---|---|---|---|
| | `mover` | — | `NavigationMover` a comandar (obrigatório) |
| | `camera` | — | `Camera3D` para raios e direções de visão; se vazio, usa a câmera atual da viewport |
| | `move_action` | `move_to_cursor` | Ação de clicar e segurar com BEM |
| | `hold_mode` | `STEER` | Comportamento enquanto BEM está segurado (`STEER` ou `FOLLOW_POINT`) |
| | `keep_aim_on_camera_turn` | `true` | Mantém a mira sobre o mesmo ponto do chão enquanto a câmera gira |
| | `hide_cursor_while_held` | `true` | Oculta o cursor enquanto segurar BEM estiver ativo |
| | `camera_steer_action` | `camera_rotate` | Ação combinada com BEM para corrida guiada pela câmera, olhar em volta e BDM + WASD. Limpá-la desativa os três |
| | `look_around_while_held` | `true` | Pressionar BDM durante a condução pelo cursor apenas orbita a câmera mantendo o rumo; `false` guia pela visão da câmera em qualquer ordem |
| | `keep_camera_course` | `true` | Após soltar BDM durante BEM + BDM, mantém o rumo da câmera até o mouse se mover e então retoma a condução à frente do personagem; `false` entrega o controle imediatamente a partir da posição anterior do cursor |
| | `cursor_takeover_delay` | 0,2 s | Tempo mínimo após soltar BDM antes de o movimento do mouse assumir uma corrida com `keep_camera_course` |
| | `ground_mask` | camada 1 | Camadas de física atingidas pelos raios de clique com BEM. Exclua a camada de personagens (camada 2) e os limites invisíveis (camada 4) |
| | `hold_delay` | 0,2 s | Duração antes de um pressionamento de BEM passar a ser tratado como segurar |
| | `steer_dead_zone` | 0,5 m | `STEER`: raio ao redor do personagem dentro do qual a direção de condução permanece travada |
| | `stop_on_release` | `false` | `FOLLOW_POINT`: freia imediatamente ao soltar BEM em vez de terminar o caminho até o último ponto |
| | `ray_length` | 1000 m | Comprimento máximo do raio da câmera |
| **Keys** | `keys_with_camera` | `SIDESTEP` (`TURN` na demo) | Modo de BDM + WASD (`OFF`, `SIDESTEP` ou `TURN`) |
| **Keys** | `keys_with_camera_steer` | `SIDESTEP` (`TURN` na demo) | Modo de BEM + BDM + A/D (`OFF`, `SIDESTEP` ou `TURN`) |
| **Keys** | `move_forward_action` … `move_right_action` | `move_forward` … `move_right` | Ações de teclas de movimento em **Input Map** (Mapa de Entrada) |

`ground_mask` filtra colisores físicos para os raios de clique com BEM, enquanto `NavigationMover.navigation_layers`
filtra regiões de navegação transitáveis — são máscaras independentes. Sempre exclua personagens e limites invisíveis
de `ground_mask` para que os cliques atinjam o chão em vez de volumes de bloqueio.

A tabela mostra os padrões do script, indicando as sobrescritas `TURN` da demo. Na demo, `SettingsApplier` aplica na
inicialização os valores salvos em `user://settings.cfg` a `hold_mode`, `hide_cursor_while_held`, ambos os modos de
teclas, `look_around_while_held` e `keep_aim_on_camera_turn`. Uma cópia independente de `playable_hero.tscn` sem
`SettingsApplier` usa os valores definidos na cena.

### Sinais, consultas e cancelamento

| Membro | Tipo | Significado |
|---|---|---|
| `destination_picked(point)` | Sinal | Emitido quando um clique com BEM seleciona um ponto no chão, ou ao soltar BEM no modo `FOLLOW_POINT` (quando `stop_on_release` é `false`) |
| `hold_started` | Sinal | Emitido quando um pressionamento de BEM ultrapassa `hold_delay` (ou começa imediatamente com BDM segurado) |
| `hold_ended` | Sinal | Emitido quando um segurar ativo termina: ao soltar BEM, por meio de `cancel()` ou quando um novo pressionamento de BEM chega antes de a soltura ser vista (uma soltura e um pressionamento entre dois ticks de física). Todo `hold_started` recebe seu `hold_ended` |
| `hold_pending_changed(pending)` | Sinal | Emitido com `true` quando BEM é pressionado e aguarda `hold_delay`, e com `false` quando resolvido como clique, segurar ou cancelamento |
| `run_requested` | Sinal | Emitido quando a entrada do jogador inicia um novo comando de movimento: um clique em um novo ponto, um novo segurar ou BDM + WASD iniciando movimento a partir da parada. Não é emitido para um clique no destino atual nem quando BDM + WASD assumem após soltar BEM. Em `playable_hero.tscn`, conectado a `CameraRig.end_follow_wait()` (veja [Câmera](camera.md#modo-de-acompanhamento)) |
| `hold_steer_changed(steer)` | Sinal | Emitido quando muda o que conduz a corrida ao segurar (`get_hold_steer()`): um segurar começa ou termina, BDM é pressionado ou solto durante ele, ou o cursor assume o rumo da câmera. Chega depois de `hold_started` e depois de `hold_ended` |
| `is_holding()` | Consulta | Retorna `true` enquanto segurar BEM está ativo (entre `hold_started` e `hold_ended`) |
| `get_hold_steer()` | Consulta | O que conduz agora a corrida ao segurar (`HoldSteer`): `NONE` (nenhum segurar, também enquanto o pressionamento espera `hold_delay`), `CURSOR` (a corrida segue o cursor), `CAMERA` (BDM segurado primeiro ou pressionado antes de o pressionamento virar segurar, ou durante ele com `look_around_while_held` desligado; depois de soltar BDM, até o mouse assumir o rumo da câmera), `LOOK_AROUND` (BDM pressionado durante uma corrida atrás do cursor só gira a câmera). A própria corrida é conduzida pela mesma resposta |
| `is_cursor_hidden()` | Consulta | Retorna `true` enquanto este componente está ocultando o cursor |
| `click_filter` | Propriedade | `Callable(screen_position: Vector2) -> bool` opcional chamado em um pressionamento de BEM antes de qualquer outra coisa; se retornar `true`, ele fica com o pressionamento (sem marcador no chão nem segurar). `ClickToInteract` o define para escolher interagíveis |

Chamar `cancel()` redefine qualquer pressionamento ou segurar ativo tratado por `PointClickMoveInput`:

- Um pressionamento de BEM pendente dentro de `hold_delay` é descartado e não emite `destination_picked(point)` ao
  soltar.
- A condução ativa com BEM segurado (inclusive em `FOLLOW_POINT`, sem continuar até o último ponto) e com BDM + WASD
  freia suavemente até parar, emitindo `hold_ended` se um segurar estava ativo.
- Se o componente ocultou o cursor, o cursor reaparece na última posição de mira.
- Um BEM que continue pressionado é ignorado até ser pressionado novamente; as teclas BDM + WASD são consultadas a cada
  tick de física e voltam a agir assim que os controles continuam habilitados.
- Um caminho de clicar para mover já em andamento pertence ao `NavigationMover` e continua até `NavigationMover.stop()`
  ou `NavigationMover.halt()` ser chamado. `PlayableHero` chama `cancel()` automaticamente antes de teletransportar e
  quando `controls_enabled` é definido como `false`.

Na inicialização, `PointClickMoveInput` verifica se cada ação configurada existe em **Input Map** (Mapa de Entrada) e
registra um erro uma única vez para cada ação ausente. Ações ausentes são ignoradas depois disso para evitar erros
repetidos; se apenas algumas teclas de movimento faltarem, as demais continuam funcionando. `CharacterActionInput` e
`OrbitCameraRig` seguem a mesma regra.

## CharacterActionInput

| Propriedade | Padrão | Significado |
|---|---|---|
| `character` | — | `GroundCharacter` a comandar |
| `sprint_action` | `sprint` | Shift |
| `jump_action` | `jump` | Space |
| `sprint_mode` | `HOLD` | `HOLD`: corrida rápida (sprint) enquanto Shift estiver segurado. `TOGGLE`: pressione uma vez para ativar a corrida rápida e de novo para desativar; também desliga automaticamente ao ficar exausto e permanece desligada após o fôlego se recuperar |

`CharacterActionInput` apenas encaminha solicitações; `GroundCharacter` decide se o fôlego permite corrida rápida e se o
pulo é permitido. Ele executa com prioridade de física um nível antes de `GroundCharacter`
(`process_physics_priority = -1`), de modo que pressionamentos e solturas chegam ao corpo sem um tick extra de latência.
`is_sprint_toggled()` retorna o estado atual de `TOGGLE`.

### Shift não fica preso

No modo `HOLD`, o estado da corrida rápida é lido a cada tick de física, portanto soltar Shift normalmente encerra a
corrida rápida imediatamente. Ocasionalmente, um evento de soltura de tecla se perde dentro da aba embutida **Game**
(Jogo) do editor ou é interceptado pelo sistema operacional. Quando todas as teclas vinculadas a `sprint_action` são
modificadoras (Shift, Ctrl, Alt ou Meta), `CharacterActionInput` confere os sinalizadores de modificadores em eventos
subsequentes de mouse e teclado para limpar qualquer estado preso de corrida rápida. Os vínculos atuais são consultados
dinamicamente, cobrindo remapeamentos em tempo de execução; teclas de corrida rápida que não sejam modificadoras
dependem da leitura padrão da ação.

---

*Esta página corresponde ao Iso & Orbit 2.0.0.*

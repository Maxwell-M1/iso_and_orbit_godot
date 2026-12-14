<!-- translation of docs/en/systems/camera.md @ 4016d30d4947 -->
# Câmera

[← Índice da documentação](../index.md)

> Esta é uma tradução do [original em inglês](../../en/systems/camera.md). Onde houver diferenças, a versão em inglês
> é a correta.

`OrbitCameraRig` acompanha qualquer alvo `Node3D`, orbita em torno dele com BDM + mouse e ajusta distância e inclinação
vertical da câmera (pitch) em conjunto com a roda do mouse. Seu filho `CameraArm` posiciona `Camera3D` ao longo do eixo
local +Z, encurta o braço para manter a câmera fora da geometria próxima e, opcionalmente, esmaece o alvo de perto. O
acompanhamento automático de guinada (yaw), o alinhamento de pitch e o alinhamento de zoom enquanto o alvo corre são
três opções independentes.

```text
PlayableHero (raiz estática na cena do herói jogável)
├── Character (alvo em movimento)
└── CameraRig (OrbitCameraRig; target = ../Character)
    └── CameraArm (CameraArm)
        └── Camera3D (current = true)
```

Coloque `OrbitCameraRig` como irmão do alvo em movimento, e não como seu filho: o rig controla sua própria posição e
rotação globais. Mantenha o rig, o braço, a câmera e todos os seus ancestrais com **Transform → Scale** em `(1, 1, 1)`
para que os comprimentos do braço e os raios de colisão permaneçam precisos. A cada quadro renderizado (`_process()`), o
rig lê `target.get_global_transform_interpolated()` e desativa sua própria interpolação de física em `_ready()` (os
filhos herdam esse modo por padrão). Ative
**Project → Project Settings → General → Physics → Common → Physics Interpolation** (Projeto → Configurações do Projeto
→ Geral → Física → Comum → Interpolação de Física) (em **Advanced Settings** (Configurações Avançadas)) sempre que o
alvo se mover em ticks de física; caso contrário, o alvo dará passos visíveis uma vez por tick de física.
`height_follow_time` adiciona suavização vertical opcional sobre a interpolação (útil em escadas).

Deixe a transformação local de `Camera3D` na identidade porque `CameraArm` controla sua posição e rotação locais em
tempo de execução. Em `gdscript/player/playable_hero.tscn`, `Camera3D` tem **Inspector** (Inspetor) → **Camera3D →
Current** habilitado, campo de visão de 45° e plano distante de 300 m. Se outra câmera se tornar atual depois, reative
**Current** nesta câmera quando o herói precisar retomar a visão. Veja
[Apenas a câmera](../integration.md#apenas-a-câmera) para configuração independente e
[Configuração do projeto](../project-setup.md) para ações de **Input Map** (Mapa de Entrada) e camadas de física.

No editor do Godot, o rig exibe uma prévia de sua visão inicial: posicionado `focus_height` acima de `target`, girado
para `start_yaw` e com pitch/distância conforme `start_zoom`, com `CameraArm` mostrando `Camera3D` nesse comprimento.
Como a transformação do rig, a transformação de `Camera3D` e o `length` do braço (sob um rig) são controlados em tempo
de execução, alterações no editor voltam atrás, `CameraArm.length` é somente leitura sob um rig e salvar preserva os
valores originais da cena. Um rig sem `target` mantém a posição que você definir no editor (veja
[A câmera no editor](../editor_authoring.md#a-câmera-no-editor)).

## Quais valores estão ativos?

As tabelas de **Propriedades** abaixo mostram os padrões do script. `gdscript/player/playable_hero.tscn` sobrescreve
vários deles, e o `SettingsApplier` da demo aplica os valores salvos em `user://settings.cfg` na inicialização (defina
`SettingsApplier.use_saved_settings` como `false` para manter os valores definidos na cena). Uma cópia independente de
`playable_hero.tscn` funciona sem a janela de configurações da demo ou o autoload `Settings` e usa os valores da cena.

| Ajuste | Padrão do script | Cena do herói jogável / demo recém-iniciada |
|---|---:|---:|
| Acompanhamento de guinada, pitch e zoom na corrida | todos desligados | todos desligados |
| `follow_time` | 1,5 s | 1,1 s |
| `follow_pitch_angle`, `follow_pitch_time` | −40°, 1,5 s | −22°, 1,1 s |
| `follow_zoom_level`, `follow_zoom_time` | 0,55, 1,5 s | 0,55, 1,5 s |
| `follow_wait_after_rotate` | `false` | `true` |
| `height_follow_time` | 0 s | 0,15 s |

Os tempos e alvos de acompanhamento só têm efeito quando as chaves de acompanhamento correspondentes estão ativadas.
`height_follow_time` suaviza o rastreamento vertical o tempo todo, inclusive durante a órbita manual com BDM. Na demo,
`SettingsApplier` converte os graus positivos de **Inclinação para baixo** da janela de configurações em radianos
negativos para `follow_pitch_angle` e o controle deslizante **Altura** de 0–100% na faixa de zoom `0`–`1` do rig.

Distâncias e velocidades usam unidades de mundo do Godot (1 unidade = 1 m na demo). Ângulos e velocidades angulares
marcados com `radians_as_degrees` aparecem em graus no **Inspector** (Inspetor), mas o GDScript lê e grava radianos:
atribua `deg_to_rad(-22.0)` a `follow_pitch_angle` e `deg_to_rad(360.0)` a `sharp_turn_speed`. O valor serializado
`-0.383972...` em `playable_hero.tscn` equivale a −22°.

## Deslocar a câmera

Para olhar ao redor, mantenha BMM ou C pressionado e mova o mouse. A roda do mouse continua controlando o
zoom. A câmera acompanha a direção do mouse. Com **Velocidade de deslocamento da câmera** em 100%, um movimento de
100 pixels desloca o foco em 2,5 m em qualquer nível de zoom ou inclinação. Para inverter a direção, ative
**Configurações (F10) → Câmera → Inverter o deslocamento da câmera**. Se você desativar **Deslocamento da câmera**,
a câmera voltará imediatamente ao herói e C + BEM funcionará como um clique normal.

Ative **Manter BEM pressionado** para usar C + BEM. Nesse modo, ao pressionar C, o cursor indica que você pode
arrastar com BEM. Se continuar segurando C enquanto gira a câmera com BDM ou usa um menu, o modo escolhido volta a
funcionar ao terminar o giro ou fechar o menu. Se um controle da interface estiver com o foco do teclado, ele receberá
a tecla. Durante o deslocamento, a câmera captura o mouse para que a borda da janela não limite o movimento. Ao soltar
a tecla ou o botão, você pode continuar movendo o ponteiro a partir da posição inicial.

Por padrão, a câmera fica onde você a deixou. Clique em um destino visível para enviar o herói até lá. Quando ele se
move, a câmera volta suavemente para ele. Use **Centralizar no herói** para voltar sem mover o herói ou escolha
**Ao soltar** em **Voltar ao herói** para que a câmera volte assim que o arraste terminar.

No complemento, o deslocamento vem desativado por padrão. A demo ativa `pan_enabled`. Defina o raio do círculo ao
redor do alvo em `pan_radius` (16 m por padrão). Para limitar o foco ao nível, mantenha `pan_limit_to_bounds` ativo
e atribua uma caixa ou um cilindro vertical a `pan_bounds`. Na demo, a forma de colisão do chão pertence ao grupo
`camera_pan_bounds`.

Com `CameraArm`, o foco acompanha a superfície mais alta que bloqueia o braço, inclusive em telhados e penhascos. O
método `get_surface_height()` lança um raio de 100 m acima do ponto de amostragem até 100 m abaixo dele, levando em
conta `collision_mask` e `ignored_groups`. Se não houver interseção, o método retorna `NAN` e a câmera mantém a
altura anterior. A altura se ajusta no mesmo intervalo `height_follow_time` usado para acompanhar o herói. Com o
valor zero, a mudança é imediata. No último metro do retorno, o foco volta suavemente à altura do herói. Se o nó
tiver apenas uma `Camera3D` como filha, o foco permanece na altura do alvo durante todo o deslocamento.

`pan_inverted` inverte o sentido do arraste. `pan_return` permite escolher entre `ON_MOVEMENT` e `ON_RELEASE`.
`pan_return_time` define a duração (0,45 s por padrão). Um novo arraste interrompe o retorno na posição atual.
Mostre um botão quando `can_recenter()` for verdadeiro e conecte-o a `recenter()`.

## Órbita, pitch e zoom

Segure `camera_rotate` (BDM por padrão) e mova o mouse para orbitar. Ao soltar o botão ou pausar, o cursor volta ao
ponto inicial. Se a janela perder o foco, o jogo libera o mouse sem mover o ponteiro em outra janela. Quando
`mouse_pitch` é `false`, o movimento vertical
do mouse é ignorado e o pitch segue a curva de zoom da roda do mouse. Ative `mouse_pitch` para ajustar o pitch com o
movimento vertical do mouse; `invert_pitch` inverte esse eixo. Rolar a roda do mouse para cima abaixa e aproxima a
câmera; rolar para baixo eleva e afasta a câmera. Trackpads ou rodas de alta resolução podem avançar por uma fração de
`zoom_step`.

O zoom é normalizado de `0` (mais perto) a `1` (mais longe), avançando em passos de `zoom_step` (`0.1` por padrão). Sem
um [perfil de enquadramento](#perfis-de-enquadramento), o comprimento do braço interpola linearmente entre
`near_distance` (5 m) e `far_distance` (20 m), enquanto o pitch base segue uma curva de dois segmentos que achata
rapidamente de perto:

| Zoom | Distância | Pitch base |
|---:|---:|---:|
| `0` | 5 m | −22° |
| `0.2` (`flatten_end_zoom`) | 8 m | −22° |
| `0.5` (`flatten_start_zoom`) | 12,5 m | −38,5° |
| `0.55` (`start_zoom`) | 13,25 m | −40,15° |
| `1` | 20 m | −55° |

Entre o zoom `0.2` e `0.5`, o pitch achata rapidamente conforme a câmera desce para que você veja mais longe à frente;
abaixo de `0.2`, apenas a distância muda. O pitch pelo mouse e o acompanhamento de pitch adicionam um deslocamento a
essa curva, limitado a `[min_pitch, max_pitch]` (de −80° a −8°). Desativar `mouse_pitch` zera esse deslocamento, a menos
que `follow_pitch` esteja mantendo ativamente um alvo de pitch. `rotation_sharpness` e `zoom_sharpness` suavizam a
entrada manual do mouse e da roda do mouse (`0` aplica a entrada imediatamente).

### Perfis de enquadramento

Um recurso `OrbitCameraFraming` contém dois recursos `Curve` ao longo do zoom: `pitch_curve` (graus; valores negativos
olham para baixo, −90° olha diretamente para baixo) e `distance_curve` (metros do ponto de mira até a câmera).
Atribua-o à propriedade `framing` do rig, e cada curva substitui as configurações próprias do rig na sua parte:
`pitch_curve` substitui `near_pitch`, `far_pitch`, `flatten_start_zoom` e `flatten_end_zoom`, e `distance_curve`
substitui `near_distance` e `far_distance`. Uma curva vazia deixa a sua parte com essas configurações, e limpar
`framing` (também durante o jogo) traz de volta a curva própria do rig. `min_pitch`, `max_pitch`, o pitch pelo mouse e
o acompanhamento continuam funcionando sobre um perfil.

Todo o domínio de uma curva abrange o zoom de `0` (mais baixo) a `1` (mais alto), sejam quais forem seus
**Min Domain** e **Max Domain**. Um novo perfil começa com as curvas dos padrões do script do rig, portanto enquadra a
câmera exatamente como um rig sem perfil até que você o remodele. Um perfil é um arquivo de recurso: vários rigs podem
compartilhá-lo, e um jogo pode trocar de perfil durante a partida (a configuração **Perfil da câmera** da demo faz
isso, veja [Configurações](../settings.md#câmera)). Por código,
`OrbitCameraFraming.make_pitch_curve(near_pitch, far_pitch, flatten_start_zoom, flatten_end_zoom)` (ângulos em graus) e
`make_distance_curve(near_distance, far_distance)` constroem curvas que correspondem às configurações dadas do rig.

### O editor de enquadramento

O plugin de editor do pacote, **Iso & Orbit – Camera** (Iso & Orbit – Câmera), adiciona um editor de enquadramento
acima de **Framing** no **Inspector** (Inspetor) do rig. Ative-o em **Project → Project Settings → Plugins** (Projeto →
Configurações do Projeto → Plugins) (a demo o mantém ativado); os jogos precisam do plugin apenas para esse editor, não
para os perfis. Seus gráficos percorrem o trajeto da câmera de cima (à esquerda, zoom `1`) para baixo (à direita, zoom
`0`), no mesmo sentido em que rolar a roda do mouse para cima move a câmera:

- **Path from the top** (Trajeto a partir do topo) move a câmera ao longo desse trajeto na viewport 3D do editor, para
  que você veja o pitch e a visão reais em cada altura. Nada dessa prévia é salvo, e o jogo continua começando em
  `start_zoom`. A vista lateral logo abaixo do controle deslizante desenha a câmera, seu quadro até o chão e todo o seu
  trajeto.
- **Pitch** (Inclinação) e **Distance to the aim point** (Distância ao ponto de mira) mostram as curvas do perfil, com
  as configurações próprias do rig tracejadas para comparação. O gráfico de pitch sombreia o pitch além de `min_pitch`
  e `max_pitch` e marca o pitch em que o horizonte entra no topo do quadro (metade do campo de visão vertical da
  câmera).
- **Ground in view ahead** (Chão visível à frente) mostra a que distância à frente do alvo a borda superior do quadro
  encontra o chão (sombreado onde ela sobe acima do horizonte).

Arraste um ponto para movê-lo (os pontos das extremidades só se movem para cima e para baixo, os demais ficam entre
seus vizinhos); dê um clique duplo com BEM em um espaço vazio para adicionar um ponto; clique com BDM em um ponto para
removê-lo (pelo menos dois permanecem). Cada edição é um passo de **Undo** (Desfazer, Ctrl+Z) e é gravada no arquivo
`.tres` do perfil quando você salva a cena. Sem perfil, o painel mostra as configurações próprias do rig: para criar
um, clique no campo vazio **Framing**, escolha **New OrbitCameraFraming** e guarde-o em um arquivo com **Save As...**
(Salvar Como...) no menu do mesmo campo.

Para ver o que a câmera vê enquanto move o controle deslizante, ative **Cinematic Preview** (Visualização Cinemática)
no menu **Perspective** (Perspectiva), no canto superior esquerdo da viewport 3D. Avalie um perfil ao lado de objetos
de tamanho conhecido, em um de dois lugares:

- **O cenário de enquadramento** `gdscript/player/framing_stand/framing_stand.tscn`: o herói sobre grama com uma grade
  de 1 m (uma linha mais grossa a cada 10 m), os personagens da demo, barris, tendas, um poço, casas e árvores de 3 m a
  100 m à frente, e placas com a distância. Seu `Hero` já tem **Editable Children** (Filhos Editáveis) ativado:
  selecione `Hero/CameraRig`. Um perfil atribuído ali não altera nem a cena do herói nem o perfil padrão da demo.
- **Um nível real**: abra `gdscript/main.tscn`, clique com BDM em `Hero` no painel **Scene** (Cena), escolha
  **Editable Children** (Filhos Editáveis) e selecione `Hero/CameraRig`. Desative **Editable Children** (Filhos
  Editáveis) novamente antes de salvar a cena, para que `main.tscn` permaneça como estava.

## Modo de acompanhamento

Ative qualquer combinação de `follow_movement`, `follow_pitch` e `follow_zoom` para girar automaticamente atrás do
movimento horizontal, aproximar-se de um pitch alvo e aproximar-se de um zoom alvo durante a corrida. O rig calcula o
deslocamento horizontal por tick de física diretamente pela transformação de `target`, sem exigir nenhuma propriedade de
velocidade no personagem. O acompanhamento não entra em ação abaixo de `follow_min_speed` e cresce suavemente até força
total no dobro dessa velocidade. Parar redefine o rumo rastreado para a próxima corrida.

Cada eixo de acompanhamento opera em sua própria mola suave. Sua propriedade de tempo representa o tempo aproximado
para cobrir 95% de uma mudança a partir da parada durante uma corrida em velocidade total (supondo que
`follow_max_turn_speed` não a limite); `0` solicita mudança imediata. Quando o alvo para ou o acompanhamento pausa,
qualquer mola ativa desacelera suavemente até parar em `rotation_sharpness` / `zoom_sharpness` em vez de cortar
bruscamente. O acompanhamento dirige o rig diretamente, portanto a suavização da entrada manual não adiciona atraso
extra.

| Propriedade | Padrão do script | Efeito |
|---|---:|---|
| `follow_movement`, `follow_time` | `false`, 1,5 s | Gira automaticamente a guinada atrás do movimento horizontal; tempo aproximado de estabilização |
| `follow_max_turn_speed` | 0°/s | Velocidade máxima de guinada automática; `0` desativa o limite (inclusive para giros instantâneos) |
| `follow_toward_camera_angle` | 30° | Ignora corridas dentro desse ângulo direto em direção à câmera, chegando à força total no dobro do ângulo (`0` desativa a proteção) |
| `sharp_turn_speed` | 360°/s | Ignora rumos intermediários durante curvas mais rápidas ou inversões e retoma na nova direção (`0` desativa a proteção) |
| `teleport_speed` | 50 m/s | Velocidade horizontal entre ticks de física acima desse limite é tratada como teletransporte em vez de corrida |
| `follow_pitch`, `follow_pitch_angle`, `follow_pitch_time` | `false`, −40°, 1,5 s | Aproxima-se desse ângulo de pitch para baixo independentemente da guinada |
| `follow_zoom`, `follow_zoom_level`, `follow_zoom_time` | `false`, 0,55, 1,5 s | Aproxima-se desse nível de zoom `0`–`1` independentemente da guinada e do pitch |
| `follow_min_speed` | 1 m/s | Velocidade horizontal mínima para ativar o acompanhamento; força total no dobro dessa velocidade |
| `follow_wait_after_rotate` | `false` | Mantém a visão orbitada manualmente após soltar BDM até a velocidade cair abaixo de `follow_min_speed` ou `end_follow_wait()` ser chamado |

Tanto `follow_toward_camera_angle` quanto `sharp_turn_speed` afetam **apenas o acompanhamento de guinada**; o
alinhamento de pitch e de zoom continua durante corridas em direção à câmera e inversões, enquanto um giro de guinada em
curso desacelera suavemente até parar. Com o padrão de 720°/s de `LocomotionSettings.turn_speed` do herói,
`sharp_turn_speed` = 360°/s filtra meias-voltas bruscas permitindo arcos suaves. Sempre que alterar a velocidade de giro
do personagem, mantenha `sharp_turn_speed` na metade de `turn_speed` ou menos; `PlayableHero` emite um aviso na
inicialização se um limite positivo atingir `turn_speed`. Definir `follow_toward_camera_angle` como `0` permite que a
câmera gire para trás de uma corrida reta em sua direção.

Quando `follow_pitch` e `follow_zoom` estão ambos ativados, o zoom controla a distância do braço enquanto o
acompanhamento de pitch compensa a curva de zoom para que a visão se estabilize independentemente em
`follow_pitch_angle` e `follow_zoom_level`. A órbita manual com BDM e o zoom na roda do mouse continuam ativos durante a
corrida, e os eixos de acompanhamento habilitados retornam suavemente depois. `height_follow_time` independe do zoom:
ele suaviza o rastreamento da **coordenada Y global** do alvo (especialmente em escadas), em que `0` acompanha
exatamente e `0.15 s` (o padrão da cena do herói) cobre 95% de um degrau vertical aproximadamente nesse tempo.

### Quando o acompanhamento pausa

Todos os três movimentos de acompanhamento pausam enquanto BDM está segurado. Com `follow_wait_after_rotate` ativado,
concluir uma órbita com BDM que dure ao menos 0,2 s ou mova ao menos 2 px preserva o ângulo escolhido pelo restante da
corrida atual (inclusive se o foco for perdido ou o jogo pausar antes de soltar BDM; um toque mais curto não dispara a
espera). A espera termina quando o alvo desacelera abaixo de `follow_min_speed`, `end_follow_wait()` é chamado, `snap()`
é chamado, `target` muda ou um tick excede `teleport_speed`. Como uma nova corrida pode começar antes de a anterior
parar, conecte `PointClickMoveInput.run_requested` a `OrbitCameraRig.end_follow_wait()` ao habilitar
`follow_wait_after_rotate`; sem esse sinal, um alvo em movimento contínuo poderia manter a câmera esperando
indefinidamente.

Cliques com BEM não interrompem o acompanhamento da câmera. Durante `hold_delay` (0,2 s), o acompanhamento de guinada,
pitch e altura continua normalmente, e um clique em um novo destino apenas atualiza o rumo acompanhado. Não conecte
`PointClickMoveInput.hold_pending_changed` a `set_follow_paused()` (como faziam versões anteriores à 1.3.0): cada
clique interromperia e reiniciaria giros ativos da câmera. Em `playable_hero.tscn`, `run_requested` encerra a espera
pós-órbita em um novo clique com BEM, segurar BEM ou corrida com BDM + WASD, enquanto olhar em volta com BDM durante um
segurar BEM já ativo não conta como nova corrida ao soltar BDM. `PointClickMoveInput.keep_aim_on_camera_turn` mantém o
cursor oculto preso ao ponto de mira no chão enquanto a câmera gira para que o movimento nunca persiga a câmera.

Quando `Engine.time_scale` é `0`, as molas de acompanhamento congelam seu estado e retomam a partir dele quando o tempo
volta a avançar. Após uma mudança manual de posição ou um teletransporte curto abaixo de `teleport_speed`, chame
`snap()` para posicionar o rig e o braço imediatamente e zerar o histórico de movimento.

## Propriedades

| Grupo | Propriedade | Padrão do script | Significado |
|---|---|---:|---|
| **Target** | `target` | — | `Node3D` a acompanhar |
| **Target** | `arm`, `camera` | — | Primeiro filho direto correspondente se vazio; atribua `camera` apenas ao omitir `CameraArm` |
| **Input** | `rotate_action`, `zoom_in_action`, `zoom_out_action` | `camera_rotate`, `camera_zoom_in`, `camera_zoom_out` | Ações de **Input Map** (Mapa de Entrada); ações ausentes registram um erro na inicialização |
| **Input** | `mouse_sensitivity`, `mouse_pitch`, `invert_pitch`, `zoom_step` | 0,25°/px, `false`, `false`, `0.1` | Sensibilidade de órbita com BDM, alternância de pitch vertical pelo mouse, inversão de pitch, passo da roda do mouse |
| **Framing** | `focus_height` | 1,2 m | Altura do ponto de mira acima da origem de `target` |
| **Framing** | `framing` | — | Perfil `OrbitCameraFraming` opcional; suas curvas substituem as configurações de pitch e distância abaixo |
| **Framing** | `near_distance`, `far_distance` | 5 m, 20 m | Comprimentos do braço no zoom `0` e `1` |
| **Framing** | `near_pitch`, `far_pitch` | −22°, −55° | Pitches base no zoom `0` e `1` |
| **Framing** | `flatten_start_zoom`, `flatten_end_zoom` | `0.5`, `0.2` | Intervalo de zoom em que o pitch achata rapidamente |
| **Framing** | `min_pitch`, `max_pitch` | −80°, −8° | Limites finais de pitch incluindo deslocamentos de mouse e acompanhamento |
| **Framing** | `start_zoom`, `start_yaw` | `0.55`, 45° | Zoom inicial e guinada nos eixos do mundo (`look_along()` pode mudar a guinada depois) |
| **Smoothing** | `rotation_sharpness`, `zoom_sharpness` | `30`, `10` | Taxas de suavização da entrada (`0` é imediato) |
| **Smoothing** | `height_follow_time` | 0 s | Tempo de rastreamento vertical até ~95% (`0` acompanha o Y global exatamente) |

Sinais e métodos em `OrbitCameraRig`:

- `rotating_changed(rotating)`: emitido quando a órbita pelo mouse com BDM começa (`true`) ou termina (`false`),
  inclusive via `end_rotation()`, pausa ou perda de foco.
- `look_along(direction)`: aponta a câmera imediatamente ao longo da componente horizontal de uma direção em **espaço do
  mundo** e interrompe qualquer acompanhamento de guinada ativo.
- `snap()`: aplica imediatamente a posição do alvo, guinada, pitch, zoom e colisão de `CameraArm`; chame após
  teletransportar.
- `set_follow_paused(paused)`: pausa o acompanhamento automático até ser retomado (por exemplo, durante um diálogo); um
  acompanhamento ativo desacelera até parar e reinicia depois, portanto evite chamá-lo em eventos breves como cliques.
- `end_follow_wait()`: encerra a espera pós-órbita para que o acompanhamento retome em um novo comando de movimento.
- `end_rotation()`: cancela uma órbita ativa com BDM como se BDM tivesse sido solto e restaura o cursor. A pausa chama
  este método automaticamente; janelas sobrepostas abertas sobre uma sessão multijogador ativa chamam-no explicitamente.
- `get_turn_speed_warning(target_turn_speed)`: recebe a velocidade de giro de um alvo em radianos por segundo e retorna
  um texto de aviso quando a proteção está ativa e `sharp_turn_speed` não está abaixo dessa velocidade (os giros do alvo
  deixariam de contar como bruscos); caso contrário, uma string vazia. `PlayableHero` o informa como aviso de
  configuração.
- `get_zoom_pitch(zoom)` e `get_zoom_distance(zoom)`: o pitch base (radianos) e a distância (metros) que a roda do
  mouse dá em um zoom de `0` a `1`, a partir de `framing` ou das configurações do rig, antes do pitch pelo mouse, do
  acompanhamento e dos limites de pitch.
- `set_editor_preview_zoom(zoom)`: apenas no editor, mostra o rig nesse zoom em vez de `start_zoom` (um valor negativo
  volta a `start_zoom`); o controle deslizante **Path from the top** do editor de enquadramento o usa.
- Consultas: `get_zoom()`, `is_rotating()`, `is_follow_paused()`, `is_follow_waiting()`, `is_target_turning_sharply()`.

O rig requer um filho `CameraArm` ou `Camera3D` (ou referência explícita em `arm`/`camera`) e dispara asserção em builds
de depuração se nenhum existir. Como grava a rotação global, `start_yaw`, `look_along()` e o acompanhamento de guinada
sempre operam nos eixos do mundo mesmo que uma raiz pai estática (como `PlayableHero`) esteja girada.

## Obstáculos, oclusão e esmaecimento

Por padrão, `CameraArm` ativa `keep_out_of_geometry`: uma esfera de sonda de raio `probe_radius` na posição desejada da
câmera deve caber fora dos corpos físicos na máscara. Se uma parede, encosta ou telhado sobrepuser essa esfera, o braço
encurta imediatamente. Um obstáculo fino entre o alvo e a câmera (como uma cerca) não encurta o braço desde que o espaço
atrás dele esteja livre. Para puxar a câmera para a frente de obstáculos que escondem o alvo, ative
`pull_in_on_occlusion`: após `occlusion_delay`, o braço puxa para a frente (até pelo menos `min_pull_in_length`),
aguarda `return_delay` quando o caminho fica livre e se estende suavemente de volta (saltando sobre qualquer obstáculo
no trajeto de retorno em vez de atravessá-lo).

### Como o braço distingue espaço livre atrás de um obstáculo de estar dentro de um corpo

Primeiro o braço testa se a esfera da câmera cabe no ponto final desejado, permitindo que a câmera fique atrás de uma
cerca quando o ponto final em si está livre. Se a extremidade desejada tocar ou estiver dentro de um colisor, o braço
procura uma posição livre mais perto do alvo. Como projeções de forma do Jolt ignoram colisores já sobrepostos no início
da projeção, `CameraArm` testa o volume inicial separadamente e reinicia a busca mais perto do alvo quando dois
colisores ficam muito próximos (como uma cerca logo à frente de um penhasco).

Tanto a sonda esférica quanto os raios de visibilidade usam `collision_mask` (`0b101`, camadas 1 e 3 por padrão). Na
demo, a camada 1 guarda a geometria do mundo e a camada 3 guarda bloqueadores exclusivos da câmera, como
`RoofCameraBlocker`; personagens (camada 2) e limites invisíveis (camada 4) nunca empurram o braço. Corpos em
`ignored_groups` (`camera_ignore` por padrão) ou abaixo de qualquer nó nesse grupo são ignorados — adicione
`camera_ignore` à raiz de um adereço para excluir todas as instâncias. Lembre-se de que os números das camadas (não os
nomes) determinam o mascaramento em tempo de execução. Desativar `keep_out_of_geometry` desativa a proteção contra
paredes atrás da câmera independentemente de `pull_in_on_occlusion`.

Os cinco pontos padrão de `occlusion_points` correspondem ao peito, à cabeça, aos joelhos e às laterais do corpo. As
coordenadas partem da **origem do braço**. O eixo +X aponta para a direita da câmera, +Y para cima e +Z na
horizontal em direção à câmera. Ao deslocar a câmera, os pontos acompanham o foco. A opção `pull_in_on_occlusion`
mantém o foco visível. Se o herói estiver de lado, ele poderá continuar atrás de um obstáculo.
`occlusion_share = 0.75` exige que pelo menos quatro dos cinco pontos estejam bloqueados. Ajuste `focus_height` e
`occlusion_points` para modelos mais altos ou flutuantes (`CharacterHover` eleva o modelo do herói em 0,35 m por
padrão).

O nó da câmera define `target_offset` como o vetor da origem do braço até o ponto de acompanhamento no herói, nos
eixos globais. A transparência depende da distância da câmera até esse ponto. Com deslocamento zero, essa distância
equivale ao comprimento do braço. O parâmetro `fade_target` é opcional. Quando a distância fica abaixo de
`fade_start_length`, os descendentes do tipo `GeometryInstance3D` ficam mais transparentes até atingir
`fade_transparency` em `fade_end_length`. A demo usa `Character/Visual`. Reatribuir `fade_target` em tempo de
execução restaura a transparência para `0` no alvo anterior e aplica o esmaecimento atual ao novo alvo
automaticamente. `get_fade()` retorna o fator de esmaecimento atual (`0` até `fade_transparency`) mesmo quando
`fade_target` não está definido, para que shaders personalizados ou sobreposições 3D (como o indicador de conexão
perdida da demo em rede) acompanhem o esmaecimento do personagem. O esmaecimento de perto independe do addon
opcional `OccludedSilhouette`.

| Propriedade | Padrão do script | Significado |
|---|---:|---|
| `length`, `camera` | 10 m, — | Comprimento desejado do braço (controlado por `OrbitCameraRig` quando filho de um rig) e filho direto `Camera3D` se vazio |
| `keep_out_of_geometry`, `probe_radius` | `true`, 0,3 m | Mantém a esfera de sonda da câmera fora da geometria mascarada |
| `collision_mask`, `ignored_groups` | camadas 1 + 3, `camera_ignore` | Camadas de física e grupos de nós excluídos para colisão e oclusão |
| `pull_in_on_occlusion`, `min_pull_in_length`, `pull_in_sharpness` | `false`, 2,5 m, `10` | Alternância de aproximação por oclusão, comprimento mínimo de aproximação e nitidez do avanço (`0` é imediato) |
| `occlusion_points`, `occlusion_share`, `occlusion_delay` | 5 pontos, `0.75`, 0,25 s | Deslocamentos dos pontos de visibilidade, fração bloqueada limite e atraso antes de aproximar |
| `return_delay`, `return_sharpness` | 0,3 s, `4` | Atraso e suavidade ao retornar após o fim da oclusão (`0` é imediato após o atraso) |
| `fade_target`, `fade_start_length`, `fade_end_length`, `fade_transparency` | —, 1,5 m, 0,7 m, `0.75` | Esmaecimento opcional do alvo de perto; atinge `fade_transparency` total em `fade_end_length` |
| `debug_draw` | `false` | Desenha comprimentos desejado/atual do braço, esfera de sonda e raios de visibilidade (melhor visto de outra câmera) |

Métodos e consultas em `CameraArm`: `snap()` recalcula a colisão e reposiciona a câmera sem atrasos de retorno;
`get_current_length()` retorna o comprimento real do braço após obstáculos; `is_pulled_in_by_occlusion()` informa se a
oclusão do alvo está puxando o braço no momento; `get_fade()` retorna a transparência atual do esmaecimento de perto
(`0` até `fade_transparency`).

A cobertura automatizada fica em `tests/camera_checks.gd` e `tests/camera_arm_checks.gd`, exercitando tempos de
acompanhamento, proteções de corrida em direção à câmera e curva fechada, espera pós-órbita, `rotating_changed`,
alinhamento de pitch/zoom, perfis de enquadramento, suavização vertical em escadas, desvio de obstáculos, aproximação
por oclusão, grupos ignorados, `get_fade()` e troca de `fade_target` em tempo de execução.
`tests/editor_authoring_checks.gd` cobre o editor de enquadramento.

---

*Esta página corresponde ao Iso & Orbit 2.0.0.*

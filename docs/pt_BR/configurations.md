<!-- translation of docs/en/configurations.md @ 0a81aa8112c7 -->
# Configurando o herói jogável

> Esta é uma tradução do [original em inglês](../en/configurations.md).
> Onde houver diferenças, a versão em inglês é a correta.

[← Índice da documentação](index.md)

Parta de `gdscript/player/playable_hero.tscn` após concluir
[Transferindo o herói da demo para o seu projeto](integration.md#transferindo-o-herói-da-demo-para-o-seu-projeto). As
três predefinições abaixo mantêm intactas as dimensões da cápsula fornecida, o recurso `LocomotionSettings` e as
máscaras de colisão da câmera, mudando apenas como o jogador guia o herói e controla a câmera.

| Configuração | Ideal para | Principal compromisso |
|---|---|---|
| [Padrão: órbita manual](#padrão-órbita-manual) | Enquadramento estável com clique com BEM por caminho e condução direta ao segurar BEM | O jogador gira a câmera manualmente com BDM |
| [Movimento com mouse guiado por caminho](#movimento-com-mouse-guiado-por-caminho) | Contornar obstáculos pré-calculados enquanto segura BEM | Os caminhos podem alternar de rota perto de rampas e saliências |
| [Exploração com câmera em acompanhamento](#exploração-com-câmera-em-acompanhamento) | Percursos longos em que a câmera deve girar suavemente atrás da corrida | A câmera gira automaticamente quando a direção de deslocamento muda |

## Onde alterar uma configuração

Os valores vêm de três camadas — confirme qual delas você está editando:

| Origem | Quando se aplica | Exemplo |
|---|---|---|
| Padrões do script | Um nó recém-criado sem substituição na cena | `PointClickMoveInput.keys_with_camera` tem padrão `SIDESTEP` |
| Cena salva ou recurso `.tres` | Uma instância de `playable_hero.tscn` / `player_locomotion.tres` | `playable_hero.tscn` define `TURN` e `follow_time = 1.1 s` |
| Configurações da demo (`SettingsApplier`) | Inicialização e edições em **Configurações (F10)** dentro da demo | `user://settings.cfg` pode ativar o acompanhamento da câmera mesmo desligado na cena |

Na demo, clique em **Configurações (F10) → Redefinir tudo** antes de comparar predefinições. Mudanças no menu ficam
salvas em `user://settings.cfg`; edições em tempo real feitas em **Scene → Remote** (Cena → Remota) são temporárias.
Para um herói independente, edite a cena copiada ou crie uma cena herdada para cada variação (clique com BDM em uma
instância no painel **Scene** (Cena) e ative **Editable Children** (Filhos Editáveis) ao editar nós internos). Omita
`SettingsApplier`, salvo se quiser que configurações salvas da demo sobrescrevam as propriedades da cena.

Os caminhos de nó abaixo são relativos à raiz `PlayableHero`:

| O que ajustar | Nó ou recurso |
|---|---|
| Clique/segurar BEM, BDM + WASD, cursor | `PlayerInput` (`PointClickMoveInput`) |
| Modo de tecla de corrida rápida (sprint) e entrada de pulo | `PlayerActionInput` (`CharacterActionInput`) |
| Velocidade, aceleração, frenagem, taxa de giro | `Character/NavigationMover` → `settings` (`player_locomotion.tres`) |
| Ponte do controlador de deslocamento para o personagem | `Character/Drive` (`NavigationMoverDrive`, `mover = Character/NavigationMover`) |
| Pulo, gravidade, degraus, uso de fôlego | `Character` (`GroundCharacter`) |
| Proteção contra quedas de bordas / recuperação de fôlego | `Character/LedgeGuard` / `Character/Stamina` |
| Órbita com BDM, acompanhamento, inclinação vertical da câmera (pitch) e zoom | `CameraRig` (`OrbitCameraRig`) |
| Colisão da câmera, aproximação sob oclusão e transparência gradual | `CameraRig/CameraArm` (`CameraArm`) |
| Modo visual de flutuação | `Character/Visual/Hover` (`CharacterHover`) |

As propriedades angulares de `OrbitCameraRig` e `LocomotionSettings.turn_speed` aparecem em **graus no Inspetor**,
enquanto em GDScript recebem **radianos** (`deg_to_rad(30.0)`). `Camera3D.fov` usa graus tanto no **Inspector**
(Inspetor) quanto no código. O pitch voltado para baixo é negativo no código, enquanto **Configurações (F10) → Câmera →
Inclinação para baixo** exibe graus positivos, e **Altura** exibe 0–100% (`55%` corresponde a
`follow_zoom_level = 0.55`, não a metros).

## Padrão: órbita manual

Corresponde ao arquivo `playable_hero.tscn` sem modificações e à demo após **Redefinir tudo**. Clique com BEM traça
caminhos ao redor de obstáculos, segurar BEM guia diretamente e BDM + WASD move em relação à câmera. A câmera acompanha
a posição do corpo sem girar automaticamente.

| Parte | Valores principais |
|---|---|
| `LocomotionSettings` | `max_speed = 5.5`, `sprint_speed_multiplier = 1.5`, `acceleration_time = 0.18`, `stop_time = 0.22`, `turn_speed = 720°/s` |
| `GroundCharacter` | `jump_height = 1.0`, `gravity_scale = 3.0`, `max_step_height = 0.3`, `sprint_tires = true`, `sprint_duration = 5.0` |
| `PointClickMoveInput` | `hold_mode = STEER`, `hold_delay = 0.2`, ambos os modos de tecla em `TURN`, `look_around_while_held = true`, `keep_aim_on_camera_turn = true` |
| `OrbitCameraRig` | `follow_movement = false`, `follow_pitch = false`, `follow_zoom = false`, `mouse_pitch = false`, `height_follow_time = 0.15 s` |
| Enquadramento inicial | `start_yaw = 45°`, `start_zoom = 0.55`, `Camera3D.fov = 45°` |
| `CameraArm` | `keep_out_of_geometry = true`, `pull_in_on_occlusion = false`, `collision_mask` = camadas 1 e 3 |

Mantenha `LedgeGuard.enabled = true` e `CameraArm.fade_target = Character/Visual`. `OccludedSilhouette` renderiza o
herói através de paredes, enquanto `CameraArm` mantém a câmera fora da geometria — são papéis distintos.

**Verificação:** Dê um clique com BEM além de uma parede com rota ao redor dela, segure BEM em direção à parede e depois
segure BDM durante segurar BEM para olhar em volta. O clique deve contornar a parede, segurar BEM deve deslizar ou parar
na colisão, e olhar em volta deve manter o rumo. Teste um degrau de 0,2 m e um pulo com Space (Espaço) antes de alterar
valores de locomoção.

## Movimento com mouse guiado por caminho

Comece pela predefinição padrão e atualize estas propriedades em `PlayerInput`:

| Propriedade | Valor | Efeito |
|---|---|---|
| `hold_mode` | `FOLLOW_POINT` | Segurar BEM atualiza um destino de navegação em vez de conduzir diretamente |
| `stop_on_release` | `true` | Soltar BEM freia no lugar em vez de concluir o caminho |
| `keys_with_camera` | `OFF` | Desativa BDM + WASD |
| `keys_with_camera_steer` | `OFF` | Desativa desvio diagonal com A / D durante BEM + BDM |

Deixe os três interruptores de acompanhamento da câmera desligados para manter manual o ângulo da câmera. Não é preciso
alterar `LocomotionSettings`.

Cliques curtos com BEM continuam concluindo a corrida até o ponto clicado. `stop_on_release` vale **apenas ao segurar**
e é configurado no **Inspector** (Inspetor) ou por código (não aparece no menu de configurações da demo). Definir ambos
os modos de tecla como `OFF` **não** desativa a corrida guiada pela câmera com BEM + BDM (que continua em linha reta sem
busca de caminho).

Escolha esta predefinição quando seus níveis tiverem malhas pré-calculadas sem lacunas e raycasts de chão sem
ambiguidade. Perto de rampas ou plataformas sobrepostas, os raycasts podem mudar de altura e reconstruir rotas — prefira
`STEER` se quiser controle manual direto nesses trechos.
Lembre que um caminho vazio recai em movimento reto; inspecione a malha
gerada se o herói andar contra uma parede.

**Verificação:** Segure BEM no lado oposto de uma parede, deslize o cursor até outro ponto alcançável e solte no meio do
trajeto: o herói deve contornar a parede, atualizar o destino e frear ao soltar. Depois faça um clique curto com BEM e
confirme que ele corre até o marcador.

## Exploração com câmera em acompanhamento

Comece pelos ajustes padrão `STEER` e `TURN` de entrada e ative estas propriedades em `CameraRig`:

| Propriedade | Valor | Motivo |
|---|---|---|
| `follow_movement` | `true` | Suaviza a rotação horizontal da câmera atrás de corridas por clique com BEM e condução pelo cursor |
| `follow_time` | `1.1 s` | Tempo de acomodação ajustado na cena do herói |
| `follow_toward_camera_angle` | `30°` | Ignora corridas quase retas em direção à câmera |
| `sharp_turn_speed` | `360°/s` | Metade de `LocomotionSettings.turn_speed` (720°/s), filtrando meias-voltas bruscas |
| `follow_wait_after_rotate` | `true` | Mantém uma visão orbitada manualmente até o herói parar ou receber um novo comando de movimento |
| `follow_pitch` / `follow_pitch_angle` / `follow_pitch_time` | `true` / `−22°` / `1.1 s` | Nivela o pitch para um ângulo voltado à frente durante a corrida |
| `follow_zoom` / `follow_zoom_level` / `follow_zoom_time` | `true` / `0.55` / `1.5 s` | Retorna suavemente ao zoom padrão durante a corrida |

Os acompanhamentos de guinada, pitch e zoom são independentes: deixe `follow_zoom` desligado se o zoom da roda do mouse
dever permanecer fixo, e deixe `follow_pitch` desligado se a roda do mouse dever continuar controlando o pitch sozinha.

Na demo, ative **Virar a câmera para seguir a corrida**, **Alinhar a inclinação da câmera na corrida** e **Alinhar a
altura da câmera na corrida** em **Configurações (F10) → Câmera** (os alvos padrão coincidem com a tabela).

A órbita manual com BDM sempre tem prioridade sobre o acompanhamento, e corridas com BDM + WASD nunca são acompanhadas
porque BDM está segurado. Mantenha `PlayerInput.run_requested` conectado a `CameraRig.end_follow_wait` e
`PlayerInput.keep_aim_on_camera_turn = true` para encerrar a espera pós-órbita em novos comandos com BEM e impedir que a
rotação da câmera curve a condução pelo cursor.

**Verificação:** Corra atravessando a tela, vire 90° e depois dê meia-volta direto em direção à câmera: a curva de 90°
deve levar a câmera suavemente atrás de você, enquanto a meia-volta não deve girá-la bruscamente. Orbite manualmente com
BDM no meio da corrida e solte: o ângulo escolhido deve permanecer até parar ou dar um novo comando com BEM. Repita ao
lado de uma parede para verificar o `CameraArm`.

Equivalente em código para um herói independente (executado no `_ready()` da cena do seu jogo):

```gdscript
extends Node3D

@onready var hero: PlayableHero = $Hero


func _ready() -> void:
    hero.place_at($Spawn, false)
    var rig := hero.camera_rig
    rig.follow_movement = true
    rig.follow_time = 1.1
    rig.follow_toward_camera_angle = deg_to_rad(30.0)
    rig.sharp_turn_speed = deg_to_rad(360.0)
    rig.follow_wait_after_rotate = true
    rig.follow_pitch = true
    rig.follow_pitch_angle = deg_to_rad(-22.0)
    rig.follow_pitch_time = 1.1
    rig.follow_zoom = true
    rig.follow_zoom_level = 0.55
    rig.follow_zoom_time = 1.5
```

Na demo completa, altere preferências por **Configurações (F10)** ou `Settings.set_value()` para manter as configurações
salvas sincronizadas.

## Opcional: um herói flutuante

Qualquer predefinição acima combina com flutuação: ative `Character/Visual/Hover.enabled = true` no **Inspector**
(Inspetor), ou marque **Configurações (F10) → Personagem → Flutuar acima do chão** na demo. Mantenha `height = 0.35 m`,
`glide_time = 0.3 s` e `player_floating_fall.tres` (`gravity_scale = 0.5`, `max_speed = 2 m/s`).

Flutuar move apenas o modelo visual — o corpo de colisão ainda sobe degraus, cai em desníveis e obedece ao `LedgeGuard`.
Pulos atingem o mesmo ápice e descem suavemente a 2 m/s (abaixo de `landing_min_speed = 2.5 m/s`), suprimindo passos e
som de aterrissagem. Verifique a folga do teto porque o modelo elevado sobe acima da cápsula. Detalhes:
[Personagens](systems/characters.md) e [Locomoção](systems/locomotion.md).

## Ajustes sem quebrar a configuração

- **Torne recursos compartilhados únicos antes de editar por personagem:** No **Inspector** (Inspetor), clique em **Make
  Unique** (Tornar Único) em `NavigationMover.settings` e salve em um novo caminho `.tres` antes de alterar um único
  personagem; editar um recurso compartilhado afeta todos os controladores que o usam, enquanto substituir
  `mover.settings` afeta apenas aquele controlador imediatamente.
- **Considere a distância de frenagem na corrida rápida:** `acceleration_time` e `stop_time` referem-se à velocidade
  base. Como a corrida rápida mantém a mesma taxa de frenagem, uma corrida rápida de 1,5× leva 1,5× mais tempo para
  parar (~0,33 s e ~1,36 m a 8,25 m/s contra ~0,22 s e ~0,61 m a 5,5 m/s).
- **Mantenha `sharp_turn_speed` acoplado a `turn_speed`:** Conserve `OrbitCameraRig.sharp_turn_speed` em metade de
  `LocomotionSettings.turn_speed` ou menos sempre que ajustar a velocidade de giro.
- **Mantenha corpo, proteção de borda e navegação alinhados:** Redimensionar a cápsula ou mudar `max_step_height` /
  `floor_max_angle` exige revisar `LedgeGuard.max_drop` e as propriedades de **Agents** da `NavigationMesh`, e depois
  gerar a malha novamente.
- **Mude uma variável por vez:** Use **Configurações (F10) → Interface → Linha do caminho do personagem** e **Estado do
  personagem e eventos** (além de **Debug → Visible Navigation** / Depuração → Navegação Visível no editor) para isolar
  problemas de rota, colisão, entrada e câmera.

Referências completas: [Entrada](systems/input.md), [Locomoção](systems/locomotion.md) e [Câmera](systems/camera.md).

---

*Esta página corresponde ao Iso & Orbit 2.0.0.*

<!-- translation of addons/iso_orbit/ground_character/README.md @ f04163af6cd9 -->
# Ground Character (Personagem terrestre)

[← Índice da documentação (repositório da demo)](../../../docs/pt_BR/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · **Português (Brasil)** · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Esta é uma tradução do [original em inglês](README.md). Onde houver diferenças, a versão em inglês é a correta.

Um corpo de personagem 3D pronto (`GroundCharacter`) com gravidade, pulo independente da taxa de ticks (margem após
sair de uma borda (coyote time) e buffer de pulo), gravidade e velocidade terminal de queda personalizáveis, corrida
rápida (sprint) com fôlego, subida e descida de escadas e proteção opcional contra bordas. O movimento horizontal vem
de uma fonte de movimento `CharacterDrive` conectável (use `adapter_click_to_move_to_ground_character` para
`NavigationMover` ou escreva sua própria fonte de movimento). Expõe sinais e consultas para animações, VFX, áudio e
UI — incluindo consultas de superfície/normal/inclinação do chão, `CharacterSounds`, `CharacterMonitor`,
`HandSway`, `CharacterHover` e `CharacterAppearance`.

Parte do Iso & Orbit. Testado no Godot 4.7.2 e 4.8. Licença MIT (veja `LICENSE`).

## Conteúdo

| Arquivo | Classe | Responsabilidade |
|---|---|---|
| `ground_character.gd` | `GroundCharacter` (`CharacterBody3D`) | Gravidade, pulo, corrida rápida, escadas, `move_and_slide()`, giro visual, sinais e consultas de estado/animação (`get_ground_surface()`, `get_ground_normal()`, `get_ground_angle()`), `teleport()`, avanço externo (`simulation_mode`, `simulate()`), comandos, instantâneos e reprodução `REPLICA` (`show_state()`) |
| `ground_surface.gd` | `GroundSurface` (`RefCounted`) | Acerto de chão transitável (`position`, `height`, `normal`, `collider`, `get_slope_angle()`) |
| `character_drive.gd` | `CharacterDrive` (`Node`, abstrata) | Fornece velocidade horizontal por tick, orientação, velocidades de corrida e corrida rápida, comandos e estado de replay |
| `character_state.gd` | `CharacterState` (`RefCounted`) | Instantâneo completo de tick serializável em fatias `FULL`, `OWNER` e `VISIBLE` |
| `character_drive_state.gd` | `CharacterDriveState` (`RefCounted`, abstrata) | Classe base de estado específico da fonte de movimento |
| `character_tick_component.gd`, `character_component_state.gd` | `CharacterTickComponent`, `CharacterComponentState` (`RefCounted`, abstrata) | Estado de componente sincronizado por tick transportado em `CharacterState` (usado por `CharacterHover`) |
| `stamina_state.gd` | `StaminaState` (`RefCounted`) | Instantâneo serializável de `Stamina` |
| `fall_settings.gd` | `FallSettings` (`Resource`) | Escala de gravidade descendente, velocidade máxima de queda e tempo de frenagem |
| `ledge_guard.gd` | `LedgeGuard` (`Node`) | Para ou desliza o movimento horizontal em bordas de penhasco; expõe `constraining_changed`, `is_constraining()` e `reset()`. Após `GroundCharacter.restore_state()` nenhum sinal é emitido e `is_constraining()` fica `false` até a proteção rodar de novo; ticks reproduzidos informam apenas uma mudança em relação ao que os ouvintes ouviram por último (`notify_restored()`, `set_replaying()`, `notify_replayed()`, chamados por `GroundCharacter`) |
| `stamina.gd` | `Stamina` (`Node`) | Reserva de fôlego desacoplada para corrida rápida |
| `character_action_input.gd` | `CharacterActionInput` (`Node`) | Mapeia ações Shift e Space (Espaço) do **Input Map** (Mapa de Entrada) para `sprint_requested` e `jump()` |
| `character_sounds.gd` | `CharacterSounds` (`Node3D`) | Áudio 3D espacial dirigido por sinais do personagem |
| `hand_sway.gd` | `HandSway` (`Node`) | Balanço de passada e inércia de mola para itens segurados |
| `character_hover.gd` | `CharacterHover` (`Node3D`) | Flutuação visual acima do chão, deslizamento suave sobre escadas, oscilação, inclinação do modelo, supressão de passos e sobrescrita opcional de queda |
| `damped_spring.gd` | `DampedSpring` (`RefCounted`) | Mola amortecida escalar com subpassos |
| `character_monitor.gd` | `CharacterMonitor` (`Label`) | Painel de texto ao vivo para consultas de estado e histórico de eventos; com `character` não definido, observa seu personagem pai. `character` pode mudar durante o jogo, e réplicas de rede são suportadas |
| `character_appearance.gd` | `CharacterAppearance` (`Node`) | Trocador de modelos em tempo de execução |
| `stamina_bar.gd`, `stamina_bar.tscn` | `StaminaBar` (`ProgressBar`) | Barra de HUD dirigida por sinais de `Stamina` |

Independente — não requer nenhum outro addon: atribua a `GroundCharacter.drive` qualquer nó que implemente
`CharacterDrive`. Para navegação por clicar para mover, combine-o com `addons/iso_orbit/click_to_move/` e
`addons/iso_orbit/adapter_click_to_move_to_ground_character/` (`NavigationMoverDrive`); veja as
[instruções de clicar para mover](../../../docs/pt_BR/integration.md#clicar-para-mover-com-o-corpo-pronto).

## Configuração

1. Copie esta pasta para `res://addons/iso_orbit/ground_character/` (mais `click_to_move/` e
   `adapter_click_to_move_to_ground_character/` se usar movimento por navegação).
2. Monte a hierarquia do personagem:

   ```
   Player               CharacterBody3D com ground_character.gd
   ├── CollisionShape3D
   ├── Visual           Node3D contendo um modelo voltado para −Z
   ├── NavigationMover  de click_to_move
   ├── Drive            NavigationMoverDrive de adapter_click_to_move_to_ground_character
   ├── LedgeGuard       opcional
   └── Stamina          opcional
   ```

   No **Inspector** (Inspetor), atribua `Drive.mover` a `NavigationMover` e defina `drive`, `visual`, `ledge_guard` e
   `stamina` de `Player`. A demo ativa `floor_constant_speed` (o personagem mantém a velocidade em rampas) e coloca
   personagens na camada de física 2 colidindo com as camadas 1, 2 e 4 (o nível, outros personagens, paredes
   invisíveis). `get_ground_height()` e, com `floor_mask` no padrão `0`, `LedgeGuard` buscam com a máscara de colisão
   do corpo, então outros personagens contam como chão transitável; defina `LedgeGuard.floor_mask` como camadas 1 e 4
   para deixá-los de fora. A proteção nunca conta como chão uma superfície mais íngreme que o `floor_max_angle` do
   corpo. Alinhe **Agents → Max Climb** da `NavigationMesh` a `max_step_height` (0,3 m) e teste a rota gerada com o
   colisor real, mantenha `LedgeGuard.max_drop >= max_step_height` e mantenha `floor_snap_length < max_step_height` se
   quiser `stair_taken` ao descer degraus. O corpo pode estar girado no nível: o personagem gira apenas `Visual`, em
   relação ao corpo, começa voltado para o −Z do corpo, e `teleport(position, facing)` o gira depois.
3. Para corrida rápida e pulo pelo teclado, adicione um `Node` com `character_action_input.gd`, atribua `character` e
   adicione `sprint` (Shift) e `jump` (Space) em **Project → Project Settings → Input Map** (Projeto → Configurações do
   Projeto → Mapa de Entrada) (ações ausentes registram um erro na inicialização e ficam inativas).
4. Auxiliares opcionais: `CharacterSounds` com filhos `AudioStreamPlayer3D`, `HandSway` ligado a `character` e a um nó
   de mão, `CharacterAppearance` com `slot` e `models`, e `CharacterMonitor` dentro de uma `CanvasLayer`.
5. Para flutuação visual, insira um `Node3D` com `character_hover.gd` entre `Visual` e `Model` (`Visual/Hover/Model`) e
   aponte `CharacterAppearance.slot` para `Hover`. A flutuação move apenas o modelo visual, suprime passos por padrão e,
   opcionalmente, aplica um `FallSettings` mais lento.
6. Opcionalmente atribua um recurso `FallSettings` a `GroundCharacter.fall` para personalizar gravidade e velocidade de
   queda base.

Erros de configuração imprimem avisos na inicialização (e `drive` ausente mostra um aviso ao vivo no painel **Scene**
(Cena)). O `gdscript/player/player.tscn` da demo tem uma cápsula de 1,8 m, `floor_constant_speed` ativado, uma
proteção contra bordas, fôlego e uma flutuação que começa desativada com um `FallSettings` de flutuação mais lento; o
`settings_applier.gd` da demo aplica as configurações salvas sobre alguns desses valores na inicialização e a cada
mudança. Veja `docs/pt_BR/integration.md` para copiar o herói montado e `docs/pt_BR/systems/characters.md` para trocar
modelos.

A IA pode comandar o mesmo corpo diretamente via `NavigationMover.move_to()`, `GroundCharacter.jump()` e
`sprint_requested`.

Para replays ou rede, defina `simulation_mode = SimulationMode.MANUAL` e avance ticks com `simulate(delta)`; use
`create_state()`, `capture_state()`, `restore_state()`, `command_given` e `apply_command()` para rollbacks
determinísticos (incluindo estado de `LedgeGuard` seguro para replay). Um estado restaurado também traz de volta a
ordem relativa em que as sobrescritas de queda ativas (`set_fall_override()`) foram colocadas, então sobrescritas de
mesma prioridade mantêm sua ordem; essa ordem vai apenas nos bytes `FULL`, uma correção do dono mantém a ordem própria
do par que a recebe, e um instantâneo nem mantém viva uma origem nem traz de volta uma liberada ou removida. Defina
`simulation_mode = SimulationMode.REPLICA` e chame `show_state()` para réplicas de rede: elas informam passos, pulos e
aterrissagens como um personagem simulado, e componentes visuais e de áudio consultam `is_on_ground()`,
`get_ground_normal()` e `get_ground_angle()` para se comportarem igualmente em réplicas.

Um comando define o que o personagem pretende fazer (pular assim que puder, um destino, uma direção, uma orientação,
uma parada), então um comando dado duas vezes em um tick conduz o personagem como um dado uma vez. Um par de rede que
corrige o personagem do seu jogador depende disso: ele restaura um estado anterior, reproduz os ticks desde então e dá
de novo, por cima, os comandos do tick atual. Fontes de movimento personalizadas e implementações próprias de
`CharacterTickComponent` devem manter dois invariantes: todo campo alterado por tick pertence ao estado, e reaplicar o
mesmo comando dentro de um mesmo tick é idempotente.

No `GodotPhysics3D`, a gravidade de um corpo vale zero até seu primeiro passo de física depois de entrar em seu
espaço; o Jolt Physics a conhece de imediato. Um corpo avançado externamente antes desse passo, como o personagem de um
jogador que um par de rede começa a prever no quadro em que ele entra na árvore, usa até lá a gravidade do próprio
espaço, a mesma que o Jolt Physics lhe dá; gravidades de área passam a valer a partir do seu
primeiro passo. Isso contorna um comportamento do Godot 4.7.2 e é verificado de novo a cada atualização do motor.

## Exemplo e verificações

Com `Player`, `NavigationMover` e `NavigationMoverDrive` conectados:

```gdscript
mover.move_to(Vector3(0, 0, -8))
character.sprint_requested = true
character.jump()
```

No repositório da demo, execute `tests/run_checks.gd -- movement character_actions character_state replay drive`
(comando em `docs/pt_BR/testing.md`). Essas suítes verificam locomoção, pulo/fôlego, superfícies e normais do chão,
sinais de restrição e segurança de replay de `LedgeGuard`, troca de `CharacterMonitor` em tempo de execução, escadas,
teletransportes, `CharacterDrive`, replays determinísticos, comandos dados duas vezes e um corpo recém-chegado ao mundo
que executa seu primeiro tick imediatamente, tanto no Jolt Physics quanto no `GodotPhysics3D`.

`GroundCharacter` exige `up_direction = Vector3.UP` e uma `drive` atribuída antes da entrada na árvore. Navegação e
entrada são pacotes separados; sons e cenas de modelo pertencem ao jogo. Pares que trocam instantâneos
`CharacterState` devem registrar componentes de tick na mesma ordem.

## Documentação

No repositório da demo: `docs/pt_BR/integration.md`, `docs/pt_BR/systems/locomotion.md`, `docs/pt_BR/systems/input.md`
(`CharacterActionInput`), `docs/pt_BR/systems/audio.md`, `docs/pt_BR/systems/characters.md` e
`docs/pt_BR/systems/levels.md`.

---

*Esta página corresponde ao Iso & Orbit 2.0.0.*

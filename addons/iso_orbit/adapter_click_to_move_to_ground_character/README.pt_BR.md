<!-- translation of addons/iso_orbit/adapter_click_to_move_to_ground_character/README.md @ d4c0a9bf47f9 -->
# Clicar para mover → Personagem terrestre

[← Índice da documentação (repositório da demo)](../../../docs/pt_BR/index.md)

> Esta é uma tradução do [original em inglês](README.md). Onde houver diferenças, a versão em inglês é a correta.

Adaptador que conecta `NavigationMover` (`addons/iso_orbit/click_to_move/`) a `GroundCharacter`
(`addons/iso_orbit/ground_character/`). Nenhum dos addons depende do outro: `GroundCharacter` consulta sua fonte de
movimento `CharacterDrive` (`GroundCharacter.drive`) a cada tick de física, e `NavigationMoverDrive` implementa essa
interface usando um `NavigationMover`. Copie este adaptador quando personagens se moverem por clicar para mover, WASD
relativo à câmera ou IA baseada em navegação; omita-o se conduzir `GroundCharacter` com uma `CharacterDrive` própria.

Parte do Iso & Orbit. Testado no Godot 4.7.2 e 4.8. Licença MIT (veja `LICENSE`).

## Conteúdo

| Arquivo | Classe | Responsabilidade |
|---|---|---|
| `navigation_mover_drive.gd` | `NavigationMoverDrive` (`Node`) | Liga `NavigationMover` a `GroundCharacter`: calcula velocidade horizontal e orientação a cada tick de física, encaminha comandos ao personagem, aplica multiplicadores de corrida rápida (sprint), expõe velocidades de locomoção para misturas de animação e captura/restaura o estado da fonte de movimento para replays |
| `navigation_mover_drive_state.gd` | `NavigationMoverDriveState` (`RefCounted`) | Instantâneo tipado da fonte de movimento que encapsula `MoverState`; o estado completo inclui o caminho de navegação, o instantâneo de predição do cliente dono omite o caminho e réplicas de rede remotas não precisam de nada disso |

Requer `addons/iso_orbit/click_to_move/` e `addons/iso_orbit/ground_character/`.

## Configuração

1. Copie esta pasta ao lado de `click_to_move` e `ground_character` em `res://addons/iso_orbit/`.
2. No painel **Scene** (Cena), sob o corpo `GroundCharacter` (ao lado do seu `NavigationMover`), adicione um `Node` com
   `navigation_mover_drive.gd`. No **Inspector** (Inspetor), atribua a propriedade `mover` da fonte de movimento a
   `NavigationMover` e defina a propriedade `drive` do personagem como o nó da fonte de movimento:

   ```
   Player           CharacterBody3D com ground_character.gd; drive = Drive
   ├── NavigationMover
   └── Drive        navigation_mover_drive.gd; mover = NavigationMover
   ```

3. Envie comandos a `NavigationMover` normalmente: `PointClickMoveInput`, `PatrolController` ou IA própria chamam
   `move_to()`, `steer()` e `stop()`. `GroundCharacter` acompanha a velocidade do controlador de deslocamento, entra em
   corrida rápida quando `sprint_requested` é `true` e gira seu modelo na direção de orientação do controlador de
   deslocamento.

Se `mover` não estiver atribuído ou não compartilhar o mesmo pai `GroundCharacter`, `NavigationMoverDrive` exibe um
aviso de configuração no painel **Scene** (Cena). Cenas salvas antes do Iso & Orbit 2.0 que ainda referenciam a
propriedade removida `GroundCharacter.mover` registram uma mensagem única de migração ao carregar e mostram a mesma
dica como aviso de configuração.

## Verificações e escopo

No repositório da demo, execute `tests/run_checks.gd -- drive replay` usando o comando em `docs/pt_BR/testing.md`.
Essas suítes verificam encaminhamento de comandos, multiplicadores de velocidade e corrida rápida, captura e restauração
de estado tipado e replay determinístico com `GroundCharacter`.

Tanto `NavigationMover` quanto `NavigationMoverDrive` devem ser filhos diretos do mesmo `GroundCharacter`. O adaptador
fornece apenas velocidade horizontal e orientação; gravidade, pulo, escadas, proteção contra bordas e colisão do corpo
continuam sob responsabilidade de `GroundCharacter`. Mantenha suas configurações e referências de nós existentes de
`NavigationMover` ao migrar personagens anteriores à 2.0 — veja `docs/pt_BR/migration-2.0.md` para os passos completos
de migração de cenas e código.

## Documentação

No repositório da demo: `docs/pt_BR/systems/locomotion.md` e `docs/pt_BR/integration.md`.

---

*Esta página corresponde ao Iso & Orbit 2.0.1.*

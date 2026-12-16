<!-- translation of addons/iso_orbit/adapter_ground_character_to_network/README.md @ a88ccda240f6 -->
# Personagem terrestre → Rede

[← Índice da documentação (repositório da demo)](../../../docs/pt_BR/index.md)

> Esta é uma tradução do [original em inglês](README.md). Onde houver diferenças, a versão em inglês é a correta.

Adaptador que conecta `GroundCharacter` (`addons/iso_orbit/ground_character/`) a `network`
(`addons/iso_orbit/network/`). Nenhum dos addons depende do outro: `network` solicita ao `NetStateCodec` de cada
esquema o estado de replicação e ao seu `NetInputSource` a entrada do jogador, e este adaptador implementa ambos para
`GroundCharacter`. Copie-o para personagens em multijogador; omita-o em projetos para um jogador.

Parte do Iso & Orbit. Testado no Godot 4.7.2 e 4.8. Licença MIT (veja `LICENSE`).

## Conteúdo

| Arquivo | Classe | Responsabilidade |
|---|---|---|
| `ground_character_net_codec.gd` | `GroundCharacterNetCodec` (`NetStateCodec`) | Codifica o estado público do personagem para réplicas de rede e o estado completo de predição para o cliente dono; conduz réplicas remotas pelos próprios sinais de `GroundCharacter` para que animações, passos e efeitos funcionem como na simulação local; alterna o modo de simulação por par e prevê/reconcilia o personagem do jogador dono |
| `ground_character_net_input.gd` | `GroundCharacterNetInput` (`NetInputSource`) | Captura a entrada do jogador em um tick (pulo, destino, direção de condução e pedido de corrida rápida (sprint)), envia-a ao servidor para avanço autoritativo e a reproduz localmente após correções de predição |

Requer `addons/iso_orbit/ground_character/` e `addons/iso_orbit/network/`.

## Configuração

1. Copie esta pasta ao lado de `ground_character` e `network` em `res://addons/iso_orbit/`.
2. Atribua o codec ao `NetSchema` do personagem e adicione a fonte de entrada para personagens controlados por
   jogadores:

   ```gdscript
   var hero := NetSchema.new()
   hero.codec = GroundCharacterNetCodec.new()
   hero.input = GroundCharacterNetInput.new()
   session.kinds = NetKinds.new().add(&"hero", preload("res://characters/hero.tscn"), hero)
   ```

   Se o nó raiz em rede ficar acima de `GroundCharacter` (por exemplo, um nó ator envoltório), defina `character` tanto
   no codec quanto na fonte de entrada como o `NodePath` relativo até `GroundCharacter`. Liste controladores de NPC
   (como `PatrolController` ou IA própria) em `NetSchema.server_only` para que réplicas no cliente os removam antes de
   entrar na árvore.
3. No servidor, crie o herói do jogador para o seu compartimento e conceda controle:

   ```gdscript
   var node := session.world.spawn(&"hero", space, at, {}, slot.id)
   session.world.set_controlled(node)
   ```

4. No cliente, forneça entradas como no modo para um jogador: chame `GroundCharacter.jump()`, comandos da fonte de
   movimento (como `NavigationMover.move_to()`, `steer()`, `stop()` via `adapter_click_to_move_to_ground_character`) e
   defina `sprint_requested` em retornos de entrada ou em um `_physics_process()` com prioridade abaixo de `0`.
   `GroundCharacter.command_given` captura cada comando no quadro de entrada atual. Para manter o nó de herói já
   existente na cena (com câmera e UI já conectados), adote-o com `session.world.adopt(&"hero", $Hero)`.

### Modos de simulação por par

| Papel do personagem | `SimulationMode` | Conduzido por |
|---|---|---|
| NPC no servidor (não controlado) | `AUTOMATIC` | Sua própria fonte de movimento e controlador de IA |
| Personagem de jogador no servidor | `MANUAL` | Rede: aplica cada quadro de entrada do cliente e avança um tick via `simulate()` |
| Personagem do próprio cliente (`PREDICTED`) | `MANUAL` | Rede: aplica a entrada local imediatamente a cada tick e reconcilia com os estados do servidor |
| Réplica de rede no cliente (outros jogadores, NPCs, ou jogador local antes do primeiro estado, em um transportador ou com `predict` definido como `false`) | `REPLICA` | Estados do servidor interpolados e aplicados pelos próprios sinais de `GroundCharacter` |

Novas réplicas de rede são posicionadas antes de entrar na árvore de cena para nunca dispararem áreas de sobreposição na
origem do mundo. Se um cliente parar de enviar quadros de entrada, o servidor mantém o personagem parado até
`input_idle_time` (0,5 s) transcorrer, então para a fonte de movimento suavemente e limpa o pedido de corrida rápida.

### Predição e reconciliação

Quando `predict` é `true` (padrão), o cliente dono avança seu próprio personagem imediatamente — pulos e curvas
respondem no mesmo tick de física que no modo para um jogador. O cliente armazena o estado do personagem após cada
quadro de entrada e o compara quando o estado correspondente do servidor chega:

| Comparação com o estado do servidor | Resposta do cliente |
|---|---|
| Coincide, ou o erro de posição é menor que `correction_threshold` (0,01 m) | Nenhuma correção |
| O erro de posição excede o limite, ou velocidade, orientação, contato com o chão, estado ou comando da fonte de movimento diferem | Restaura o estado do servidor e reproduz imediatamente todos os quadros de entrada seguintes com sinais suprimidos; o modelo visual desliza 95 % do deslocamento visual em `correction_time` (0,15 s) |
| O servidor teletransportou o personagem ou o erro de posição excede `snap_distance` (3 m) | Encaixa imediatamente sem deslizar |

A reconciliação reproduz exatamente os quadros de entrada que o servidor processou (sinalizador de corrida rápida e
comandos por tick), seguidos pelo estado de corrida rápida mantido no momento pelo jogador e quaisquer comandos emitidos
desde o último quadro. Sons de passos, aterrissagens e pulos não são reemitidos durante o replay. Enquanto estiver em um
transportador (como um elevador em movimento), a predição pausa — o cliente renderiza o estado de passageiro do servidor
enquanto continua enviando entradas — e retoma a partir do estado do servidor assim que o personagem desce.

| Ajuste do codec | Padrão | Finalidade |
|---|---|---|
| `predict` | `true` | Avança localmente o personagem do jogador dono conforme a entrada. Quando `false`, o cliente exibe o personagem do servidor atrasado pelo tempo de ida e volta mais `interpolation_delay` e recebe apenas fôlego. Servidor e clientes devem usar o mesmo valor |
| `correction_threshold` | `0.01` m | Divergência máxima de posição permitida antes de disparar reconciliação |
| `correction_time` | `0.15` s | Duração para o modelo visual suavizar uma correção (`0` encaixa instantaneamente) |
| `snap_distance` | `3.0` m | Limite de erro de posição acima do qual uma correção encaixa imediatamente em vez de deslizar |

A predição depende de duas regras de determinismo que qualquer `CharacterDrive` ou componente de tick personalizado
também precisa cumprir (veja `addons/iso_orbit/ground_character/README.md`): todo valor mutável por tick deve estar no
instantâneo do personagem, e emitir o mesmo comando duas vezes em um tick deve produzir o mesmo resultado de emiti-lo
uma vez.

## Verificações e escopo

No repositório da demo, execute `tests/run_checks.gd -- net_character net_prediction net_choice` usando o comando em
`docs/pt_BR/testing.md`. Essas suítes executam servidor e cliente em mundos isolados e cobrem replicação de NPCs em
patrulha (incluindo intervalos de sondagem de 3 ticks), posicionamento de surgimento antes da entrada na árvore,
movimento e fôlego dirigidos por entrada, rejeição de quadros inválidos ou fora de época, clientes ociosos, janelas de
quadros e descarte por relógio adiantado, adoção/estacionamento do herói, reconciliação com latência e obstáculos
exclusivos do servidor tanto em rede loopback no mesmo processo (in-process loopback) quanto em ENet real, casos
extremos de replay (condução + pulo no mesmo tick, flutuação, quadros duplicados, pausas, quedas de conexão,
teletransportes silenciosos, giros perdidos, elevadores transportadores, transferência de posse) e opções escolhidas
pelo jogador durante a reconciliação. Todas as suítes passam nos dois motores de física e em todas as taxas de ticks
listadas em `docs/pt_BR/testing.md`.

Cada quadro de entrada carrega até 16 comandos de um único tick de física (os mais recentes são mantidos) com vetores em
espaço do mundo. Subestados da fonte de movimento e de componentes replicam apenas para o cliente dono para fins de
predição; réplicas de rede remotas de outros jogadores nunca os recebem.

## Documentação

No repositório da demo: `addons/iso_orbit/network/README.md` e `docs/pt_BR/systems/characters.md`.

---

*Esta página corresponde ao Iso & Orbit 2.0.1.*

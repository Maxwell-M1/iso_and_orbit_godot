<!-- translation of addons/iso_orbit/network/README.md @ 07c093217320 -->
# Jogo em rede

[← Índice da documentação (repositório da demo)](../../../docs/pt_BR/index.md)

> Esta é uma tradução do [original em inglês](README.md). Onde houver diferenças, a versão em inglês é a correta.

Multijogador com servidor autoritativo para Godot. O servidor aceita jogadores a qualquer momento; um jogador cuja
conexão cair tem um período de carência configurável (60 s por padrão) para retornar ao mesmo compartimento pela mesma
conexão ou por uma nova — mesmo após o encerramento inesperado do cliente — enquanto jogadores que saem ou expiram nunca
interrompem o restante da sessão.

O transporte funciona sobre ENet (UDP) ou sobre uma rede loopback no mesmo processo (in-process loopback) para testes
automatizados e para o cliente local do anfitrião. No servidor, `session.world` controla todos os objetos em rede
(tipos, espaços/níveis, posse e ciclos de vida). Cada cliente recebe réplicas de rede dos objetos visíveis, renderizadas
ligeiramente atrás do servidor para movimento suave mesmo com oscilação de pacotes, acompanha seu jogador entre níveis,
envia quadros de entrada por tick para objetos controlados e envia comandos confiáveis executados uma única vez cada no
servidor.

Parte do Iso & Orbit. Testado no Godot 4.7.2 e 4.8. Licença MIT (veja `LICENSE`).

## Conteúdo

| Arquivo | Classe | Responsabilidade |
|---|---|---|
| `session/net_session.gd` | `NetSession` (`Node`) | Extremidade da sessão: servidor (`start_server()`, `open()`, `stop()`) ou cliente (`start_client()`, `start_return()`, `leave()`); entrada, perda de conexão, reconexão, fases fixas por tick, propriedade de pausa (`request_pause()`), comandos (`register_command()`, `send_command()`) e validação de escolhas do jogador (`choice_rule`) |
| `session/player_slot.gd` | `PlayerSlot` (`RefCounted`) | Registro do jogador no servidor: ID do compartimento, nome único, sinalizador local, estado (`ACTIVE`, `LOST`, `LEFT`), motivo de saída e época |
| `session/net_session_settings.gd` | `NetSessionSettings` (`Resource`) | Limite de jogadores, tempos-limite de conexão e retorno, orçamentos, atraso de interpolação e ajustes da fila de entrada |
| `session/net_return_file.gd` | `NetReturnFile` (`RefCounted`) | Token de sessão persistido que permite recuperação após travamento voltando ao mesmo compartimento |
| `session/net_packets.gd`, `session/net_stream.gd` | `NetPackets`, `NetStream` (`RefCounted`) | Serialização de pacotes com verificação de limites, códigos de desconexão, números de sequência e confirmações |
| `session/net_clock.gd` | `NetClock` (`RefCounted`) | Estimativa de ida e volta, tick estimado do servidor e tick de exibição do cliente para interpolação de réplicas |
| `transport/net_transport.gd`, `transport/net_host.gd`, `transport/net_host_event.gd` | `NetTransport`, `NetHost`, `NetHostEvent` | Abstração de transporte: hosts, pares, pacotes não confiáveis de até 1200 bytes e desconexões codificadas |
| `transport/enet_transport.gd`, `transport/enet_host.gd` | `ENetTransport`, `ENetHost` | Transporte UDP baseado em `ENetConnection` do Godot, com compressão por codificador de intervalo (`compression`, ativada por padrão) e criptografia DTLS opcional (`tls_options`, `tls_hostname`) |
| `transport/loopback_network.gd`, `transport/loopback_transport.gd`, `transport/loopback_host.gd` | `LoopbackNetwork`, `LoopbackTransport`, `LoopbackHost` | Rede loopback determinística no mesmo processo com handshake estilo ENet, latência, oscilação, perda/duplicação de pacotes, rajadas de perda, quedas unidirecionais/bidirecionais e trocas de endereço reproduzíveis por semente |
| `world/net_world.gd` | `NetWorld` (`Node`) | Registro autoritativo de objetos (`session.world`): IDs, donos, espaços, épocas, solicitações adiadas no servidor (`spawn()`, `despawn()`, `set_owner_slot()`, `set_controlled()`, `set_carrier()`, `move_to_space()`, `add_space()`, `remove_space()`, `mark_teleported()`, `mark_dirty()`, `emit_event()`, `emit_space_event()`), sinais de ciclo de vida; réplicas no cliente, acompanhamento de nível (`describe_space()`, `release_space()`) e adoção de herói (`adopt()`, `release()`) |
| `world/net_space.gd` | `NetSpace` (`RefCounted`) | Nível registrado ou espaço global: IDs dos objetos do nível, hash da lista de objetos da cena e estado de ativação |
| `world/net_kinds.gd`, `world/net_kind.gd` | `NetKinds`, `NetKind` (`Resource`) | Catálogo de tipos de objetos criáveis em tempo de execução (cena mais `NetSchema`) |
| `world/net_schema_registry.gd` | `NetSchemaRegistry` (`Resource`) | Mapeia objetos pré-colocados no nível para entradas `NetSchema` por cena ou script |
| `world/net_operation.gd` | `NetOperation` (`RefCounted`) | Operação de servidor em vários ticks ligada a um jogador e objeto, cancelada automaticamente se qualquer um desaparecer ou mudar de época |
| `replication/net_schema.gd`, `replication/net_property.gd` | `NetSchema`, `NetProperty` (`Resource`) | Lista de propriedades replicadas, modos de interpolação, nós `server_only`, regras de visibilidade e nomes de retornos de ciclo de vida |
| `replication/net_state_codec.gd` | `NetStateCodec` (`Resource`) | Codec binário personalizado para objetos complexos (como personagens): leitura, codificação, decodificação, mistura, aplicação e controle de simulação por par |
| `prediction/net_input_source.gd` | `NetInputSource` (`Resource`) | Registra a entrada do jogador por tick no cliente e a fornece ao objeto autoritativo no servidor |
| `prediction/net_predictor.gd` | `NetPredictor` (`RefCounted`) | Motor de predição do lado do cliente gerenciado por `NetWorld`: guarda histórico de entrada/estado, compara com estados do servidor, reproduz em divergência e suaviza correções visuais |
| `replication/net_codec.gd`, `replication/net_layout.gd`, `replication/net_reader.gd` | `NetCodec`, `NetLayout`, `NetReader` (`RefCounted`) | Codificação de rede com verificação de limites, quantização de precisão, interpolação e layouts de objeto por público |
| `replication/net_server_stream.gd`, `replication/net_slot_view.gd` | `NetServerStream`, `NetSlotView` (`RefCounted`) | Fluxo de replicação do servidor: visibilidade por jogador, rastreamento de confirmações e retransmissão |
| `replication/net_client_stream.gd`, `replication/net_copy.gd` | `NetClientStream`, `NetCopy` (`RefCounted`) | Fluxo de replicação do cliente: buffers de estado de réplicas, eventos e interpolação no tick de exibição |
| `replication/net_entries.gd`, `replication/net_event.gd` | `NetEntries`, `NetEvent` (`RefCounted`) | Entradas de pacote de fluxo e eventos pontuais de objeto/espaço |
| `ui/net_connection_overlay.tscn`, `ui/net_connection_overlay.gd` | `NetConnectionOverlay` (`CanvasLayer`) | Sobreposição pronta de estado de conexão: aviso de conexão, contagem regressiva de conexão perdida com **Sair** e motivo de desconexão com **OK** |

Independente — não requer nenhum outro addon.

## Configuração

1. Copie esta pasta para `res://addons/iso_orbit/network/`.
2. No servidor (dedicado ou jogo anfitrião), adicione um nó `NetSession` à árvore de cena e inicie-o:

   ```gdscript
   var transports: Array[NetTransport] = [ENetTransport.new(7000)]
   session.start_server(transports)
   ```

   `NetSession` precisa estar na árvore de cena porque executa em ticks de física. Conecte `slot_joined`, `slot_lost`,
   `slot_returned` e `slot_left` para criar personagens dos jogadores, tratar desconexões e limpar jogadores que saem;
   `slots_changed` dispara após cada transição (e nos clientes sempre que a lista de jogadores muda). Chame
   `open(transport)` para adicionar outro transporte em tempo de execução (por exemplo, abrir uma sessão local para um
   jogador para clientes em LAN), e `stop()` para encerrar o servidor e notificar imediatamente todos os clientes
   conectados.
3. Em cada cliente, adicione um nó `NetSession` e conecte:

   ```gdscript
   session.start_client(ENetTransport.new(), "192.168.1.20", 7000, "Wanderer")
   ```

   Instancie `ui/net_connection_overlay.tscn`, atribua sua `session` e retorne ao menu quando a sessão terminar:

   ```gdscript
   overlay.session = session
   overlay.finished.connect(func(_reason: NetSession.CloseReason) -> void:
       get_tree().change_scene_to_file(MENU))
   ```

   Jogos que constroem UI própria de conexão conectam `state_changed` e `closed(reason)`: `CONNECTED` roda o jogo
   normalmente; `LOST` e `RECONNECTING` indicam queda de conexão com `get_return_time_left()` e um botão chamando
   `leave()`; `closed` encerra a sessão do cliente.
4. Para suportar recuperação após travamento, verifique um arquivo de retorno na inicialização:

   ```gdscript
   var file := NetReturnFile.read(settings.return_file)
   if file != null and file.can_return():
       session.start_return(ENetTransport.new(), file)
   ```

Servidor e clientes devem concordar na taxa de ticks de física, em `kinds`, `schemas` e `game_hash` (um valor numérico
que cobre qualquer outro dado que precise coincidir, como a versão do jogo); divergências são rejeitadas com `VERSION`.

No repositório da demo, `gdscript/network/` conecta toda a pilha: `demo_net_game.gd` configura ambos os papéis em um só
lugar, `net_server.tscn` roda um servidor, `net_client.tscn` roda um cliente com a sobreposição, indicadores de
jogadores desconectados e retorno após travamento, e `net_launcher.tscn` os inicia.

## Entrada, perda de conexão e reconexão

Um cliente ao conectar envia pacotes de saudação até o servidor responder. O servidor atribui um compartimento com um
nome de exibição único: duplicatas recebem o menor sufixo livre a partir de 2 (`"Wanderer 2"`), a comparação ignora
maiúsculas/minúsculas, caracteres de controle e marcas bidirecionais são removidos, e os nomes têm limite de 24
caracteres. Servidores cheios rejeitam novos jogadores com `FULL`, enquanto jogadores retornando recuperam seu
compartimento reservado.

Uma vez aceito, os dois lados trocam um pacote por tick de física. O jogador entra no jogo assim que cada lado recebe o
primeiro pacote de tick do outro: o servidor emite `slot_joined` no primeiro pacote do cliente, e o cliente entra em
`CONNECTED` no primeiro pacote do servidor (até lá o compartimento fica oculto na tabela de jogadores). Se uma tentativa
inicial não for aceita em 4 s, o cliente inicia uma nova tentativa até o limite de 10 s de `connect_timeout`; toda
tentativa da mesma execução compartilha o mesmo token aleatório de cliente para que o servidor reconheça reenvios e
mantenha o mesmo compartimento e nome. Se o cliente desistir (`CONNECT_FAILED`), o servidor descarta silenciosamente o
compartimento não confirmado 4 s após sua última saudação.

Com os ajustes padrão:

| Evento | Estado do cliente | Servidor e outros jogadores |
|---|---|---|
| Nenhum pacote do servidor nem nova confirmação por 2 s (detecta enlaces unidirecionais) | `LOST` (conexão exibida como caída) | — |
| Nenhum pacote do cliente por 3 s | — | Compartimento entra em `LOST` (`slot_lost`); os outros jogadores seguem sem interrupção |
| Os pacotes retornam na conexão original | `CONNECTED` | Compartimento volta a `ACTIVE` (`slot_returned`, época incrementa) |
| A conexão original segue muda por 3 s após a queda | `RECONNECTING`: tenta uma nova conexão por vez (4 s cada) usando o token do compartimento; mudanças de IP/porta do cliente são suportadas | Compartimento migra para a nova conexão (`slot_returned`); conexão antiga é encerrada |
| Passam-se 60 s sem troca de pacotes nos dois sentidos (no cliente: sem pacotes do servidor ou sem nova confirmação) | `CLOSED` (`TIMEOUT`) | Compartimento removido (`slot_left`, `TIMEOUT`) |
| Cliente encerra ao receber um pacote que não consegue ler | `CLOSED` (`PROTOCOL_ERROR`); o arquivo de retorno é removido | Compartimento removido imediatamente (`slot_left`, `PROTOCOL_ERROR`) |
| Jogador chama `leave()` | `CLOSED` (`LEFT`) imediatamente | Compartimento removido (`slot_left`, `LEFT`) ao desconectar; durante uma reconexão, a saudação da nova conexão identifica a instância que está saindo, então o compartimento é removido imediatamente, mesmo antes de o servidor responder |
| Servidor chama `stop()` | `CLOSED` (`SERVER_STOPPED`) ao desconectar | — |

Todos os prazos contam em ticks de física não pausados, portanto pausar uma sessão individual ou de anfitrião nunca
dispara tempos-limite. A única exceção é uma conexão desconhecida que nunca envia saudação, encerrada após
`attempt_timeout` mesmo pausada para que estranhos não ocupem o conjunto de pares. Uma saída normal remove o arquivo de
retorno; um travamento o mantém intacto para que reiniciar dentro de `return_window` reconecte ao mesmo compartimento e
nome via `start_return()` (reconstruindo do zero o estado de mundo do cliente). Uma segunda instância na mesma máquina
enxerga o arquivo de retorno ativo e entra como novo jogador; um retorno de outra instância (distinguida pelo seu token
de cliente aleatório) a um compartimento atualmente ativo é rejeitado com `SLOT_BUSY`. Depois que outra instância assume
o compartimento, a instância anterior também é rejeitada com `SLOT_BUSY` se reconectar com o mundo que mantinha (um jogo
que congelou e despertou depois que o jogador o reiniciou): o compartimento acompanha a instância mais recente. Um
retorno que nunca chega ao servidor (`CONNECT_FAILED`) mantém o arquivo de retorno, então o jogador pode tentar de novo
enquanto durar `return_window`.

`get_return_time_left()` desconta o último tempo de ida e volta medido: o servidor conta a partir do último pacote que
recebeu, o que o cliente não pode ver, então a contagem regressiva do cliente nunca superestima o período de carência
restante no servidor (chegando a `0` esse tanto antes de o servidor desistir). O cliente conta a partir do último
momento em que a conexão funcionou nos dois sentidos: pacotes do servidor que continuam chegando enquanto o servidor não
confirma nada novo do cliente (um enlace unidirecional) não dão mais tempo.

## Propriedade de pausa

Em multijogador, `NetSession` detém o controle da pausa da árvore de cena. Solicite pausas por meio de
`request_pause(source, on)` na sessão do servidor em vez de alterar `SceneTree.paused` diretamente, e desative a pausa
independente em outros addons (`LevelHost.pause_game = false` e `UiRoot.pause_game = false`).

O servidor pausa a árvore sempre que pelo menos uma fonte solicita pausa e nenhum jogador remoto (de outro processo)
está conectado, perdido ou entrando — como em uma sessão local individual ou um anfitrião sem outros jogadores. Assim
que qualquer jogador remoto estiver presente, pedidos de pausa ficam em fila e qualquer pausa externa é limpa com um
aviso para que um jogador nunca congele o servidor. Quando o último jogador remoto sai, os pedidos de pausa enfileirados
voltam a valer. Quando não há jogadores remotos presentes, pausas externas não criadas pela sessão permanecem intactas.

Fontes de pedido liberadas da memória são removidas automaticamente. A árvore pausa e retoma apenas entre ticks de
física (nunca no meio de um tick) e sempre despausa quando o servidor para. Chamar `request_pause()` em um cliente
remoto não faz nada (e registra aviso em builds de depuração). Enquanto pausadas, as sessões continuam bombeando e
respondendo tráfego de rede para manter as conexões vivas, mas ticks da sessão, amostragem de RTT e fases de
aplicação/exibição/entrada ficam suspensos.

## Sobreposição de conexão

`NetConnectionOverlay` é uma `CanvasLayer` na camada 30 com um painel superior. Com `session` atribuída, ela exibe:

| Estado da sessão | Exibição da sobreposição |
|---|---|
| `CONNECTING` | "Conectando ao servidor…" e **Sair** (aborta imediatamente); defina `show_while_connecting` como `false` se o jogo exibir sua própria tela de conexão |
| `CONNECTED` | Oculta |
| `LOST`, `RECONNECTING` | "Conexão perdida", segundos inteiros restantes (`get_return_time_left()`) e **Sair** (desconecta imediatamente) |
| Fechada com `LEFT` ou `STOPPED` do servidor | Oculta; emite `finished(reason)` imediatamente |
| Fechada por qualquer outro motivo | Mensagem do motivo (por exemplo, "Não foi possível voltar ao jogo" para `TIMEOUT`, "O servidor está cheio" para `FULL`) e **OK**, que emite `finished(reason)` |

Como o jogo continua durante `LOST`/`RECONNECTING`, a sobreposição não toma foco do teclado enquanto exibe **Sair** —
Space (Espaço) ou Enter pressionados durante o jogo nunca desconectam o jogador por acidente. O jogador precisa fazer
clique com BEM em **Sair** (ou mover o foco explicitamente para ele); o botão final **OK** toma foco imediatamente.
`finished` dispara uma vez por fechamento, salvo se o jogo reiniciar a sessão antes de **OK** ser pressionado, e
tratadores podem reiniciar a sessão diretamente a partir de `finished`.

Quando o código do jogo fecha uma sessão de cliente por motivo próprio, chame `set_close_message(text)` antes para que a
sobreposição exiba essa mensagem e aguarde **OK** independentemente do motivo de fechamento. Por exemplo, com
`adapter_levels_to_network`:

```gdscript
net_levels.following_failed.connect(func(_reason: StringName) -> void:
    overlay.set_close_message("The level could not be loaded"))
```

`NetConnectionOverlay` herda o tema do projeto (ou um tema próprio definido no seu painel). Todos os rótulos são
propriedades exportadas traduzidas pelo sistema de localização do Godot (os catálogos de tradução da demo os incluem). A
sobreposição continua funcionando enquanto a árvore está pausada. Para aceitar cliques enquanto uma tela de carregamento
estiver ativa, registre seu painel na tela de carregamento (por exemplo, `net_levels.register_overlay(overlay.panel)`).

Como os demais jogadores veem um jogador desconectado fica a cargo do código do jogo. No servidor, objetos controlados
recebem entrada neutra para que o personagem pare no lugar. No repositório da demo,
`gdscript/network/demo_lost_badges.gd` (`DemoLostBadges`) lê `session.get_slots()` para mostrar um indicador de estado
sobre os objetos de cada jogador desconectado (configurado pela cena exportada `badge`; deixe vazio para desativar).

## Objetos em rede no servidor

Um objeto em rede é um nó comum do Godot pareado a um `NetSchema` que define suas propriedades replicadas, nós filhos
exclusivos do servidor, escopo de visibilidade e retornos de ciclo de vida. Adereços como alavancas, portas ou baús não
exigem código repetitivo de rede. Objetos pré-colocados no nível casam com um esquema de `session.schemas` (por cena,
script ou script base); objetos criados em tempo de execução vêm de `session.kinds`:

```gdscript
var lever := NetSchema.of([^":on"])
lever.spawned_method = &"net_spawned"           # net_spawned(role): objeto entrou em jogo
lever.despawning_method = &"net_despawning"     # net_despawning(reason): retorno final antes de sair
session.schemas = NetSchemaRegistry.new().add_script(Lever, lever)
session.kinds = NetKinds.new().add(&"crate", preload("res://things/crate.tscn"), NetSchema.of([^":opened"]))
```

`NetSession` valida ambos os catálogos na inicialização: cenas ou esquemas ausentes, propriedades duplicadas ou caminhos
de propriedade inválidos abortam a inicialização com `ERR_INVALID_DATA` e relatam cada erro.

### Espaços

Cada nível é registrado como um `NetSpace` antes de entrar na árvore de cena:

```gdscript
var space := session.world.add_space(level)
add_child(level)
```

Objetos de nível recebem IDs determinísticos na ordem da árvore de cena, e o espaço calcula um hash de sua lista de
objetos que os clientes verificam contra sua própria cópia da cena do nível. Os objetos ficam ativos na primeira fase
de aplicação após o nível estar pronto na árvore (`space_activated`). Chamar `remove_space(space)` remove-os de jogo
(invocando o retorno de remoção de cada objeto com `SPACE_REMOVED` e então emitindo `space_removed`), deixando a
liberação dos nós para o dono do nível. Liberar um nível sem chamar `remove_space()` desmonta seu espaço com um único
aviso.

Como os clientes instanciam cada nível a partir de seu arquivo `.tscn`, `add_space()` instancia brevemente uma cópia
fora da árvore da cena para amostrar seu estado inicial e a libera imediatamente. Quaisquer edições no servidor
aplicadas antes ou depois de `add_space()` (como carregar estado salvo do mundo) replicam automaticamente, enquanto
objetos de nível inalterados consomem zero largura de banda. Níveis construídos por código sem arquivo de cena replicam
o estado completo de todos os objetos.

Objetos sem localização física em um nível (como itens de inventário ou estado de missões) vivem em
`world.global_space`, que persiste por toda a sessão e pausa junto com a árvore. Regras de visibilidade:

| `visibility` | Espaço permitido | Visível para |
|---|---|---|
| `SPACE` (padrão) | Espaço de nível | Jogadores que acompanham esse nível no momento (o nível onde um de seus objetos controlados surgiu ou se moveu por último) |
| `OWNER` | Espaço global | Apenas o jogador dono |
| `ALL` | Espaço global | Todos os jogadores |

`spawn()` e `move_to_space()` rejeitam combinações que violem essa tabela; objetos pré-colocados no nível devem usar
`SPACE`.

### Solicitações e notificações

O código de jogo no servidor envia solicitações a `NetWorld`, que as valida imediatamente e as executa durante a próxima
fase de aplicação. Cada tick de física executa duas fases de aplicação: logo após receber o tráfego de rede de entrada e
no fim do tick logo antes de enviar os pacotes de saída.

| Solicitação | Efeito imediato | Efeito na fase de aplicação |
|---|---|---|
| `spawn(kind, space, at, params, owner)` | Instancia o nó fora da árvore e atribui seu ID (`get_id()`, `find_pending()`) | Aplica `params` antes de `_ready()`, adiciona o nó na transformação `at`, então chama `spawned_method` e emite `object_spawned` (todos os nós de um lote entram na árvore antes de qualquer retorno disparar) |
| `despawn(node, reason)` | Remove o nó de `find()` imediatamente | Chama `despawning_method`, emite `object_despawning` e libera o nó (objetos em rede aninhados seguem em ordem). Objetos pendentes ainda não inseridos são liberados silenciosamente |
| `set_owner_slot(node, slot)` | — | Muda o dono, incrementa a época, limpa o controle, reenvia o estado adequado ao público e emite `owner_changed` |
| `set_controlled(node, on)` | — | Concede ou revoga o controle de entrada do jogador para o compartimento dono (um jogador pode controlar vários objetos; o compartimento do servidor `0` não controla nenhum) |
| `set_in_transit(node, on)` | — | Marca um objeto controlado em trânsito: aplica entrada neutra uma vez (`NetInputSource.neutral()`), avança sem entrada, descarta quadros do cliente e executa comandos imediatamente. O cliente para de gerar quadros e renderiza o estado do servidor até ser limpo, e então volta a prever (`is_in_transit()` em ambos os lados). Qualquer outro significado do sinalizador fica a cargo do jogo. Mudar de dono limpa o sinalizador |
| `move_to_space(node, space, at)` | — | Move o objeto usando o `placement` do espaço destino, incrementa a época, move objetos em rede aninhados junto e emite `space_changed`. Objetos pré-colocados no nível não podem mudar de espaço (`ERR_INVALID_PARAMETER`) |

Retornos e tratadores de sinais podem emitir novas solicitações, encerrar a sessão ou liberar nós livremente —
`NetWorld` nunca executa retornos no meio de uma mutação e processa solicitações subsequentes na rodada seguinte da
mesma fase de aplicação (até `MAX_ROUNDS = 16` rodadas por fase; rodadas excedentes são adiadas para a próxima fase com
um erro).

Mutações na árvore sem `despawn()` no servidor:

| Ação no servidor | Resultado |
|---|---|
| `queue_free()` | Tratado como `despawn()` com motivo `FREED` (os retornos disparam antes da exclusão) |
| `free()` | Descarta o registro imediatamente sem retornos e registra um aviso (liberar um nível inteiro registra um aviso) |
| Remover da árvore | O objeto continua registrado como desconectado (`is_detached()`) até ser readicionado ao seu espaço |
| Tornar filho fora de qualquer espaço | Tratado como desconectado, com um aviso |
| Trocar de pai manualmente para outro espaço | Objetos criados em tempo de execução migram com aviso e época incrementada; objetos pré-colocados no nível ficam desconectados com aviso até voltarem ao próprio nível |
| Trocar de pai sob outro nó dentro do mesmo espaço | Válido; clientes veem o objeto na sua transformação relativa à raiz do espaço |
| Encerrar a sessão | Chama `despawning_method` com `SESSION_ENDED` em cada objeto e libera objetos criados em tempo de execução deixando intactos os objetos pré-colocados no nível. Remover uma `NetSession` ativa da árvore encerra sem retornos; se ela for removida por um tratador de um de seus sinais no meio de um tick (uma troca de cena em `slot_left`), pula o restante desse tick, como após um `stop()` vindo de um sinal, e encerra quando a fase atual termina |

Quando um jogador sai, seus objetos continuam pertencendo ao seu compartimento até o seu tratador de `slot_left` decidir
o que fazer:

```gdscript
func _on_slot_left(slot: PlayerSlot) -> void:
	for node in session.world.get_owned(slot.id):   # inclui criações pendentes
		session.world.despawn(node, &"left")
```

### Operações longas

`start_operation(slot_id, node, timeout)` acompanha fluxos de trabalho do servidor que duram vários ticks, como carregar
um nível de destino antes de viajar. Ela resolve em uma fase de aplicação com exatamente um sinal — `finished` (após
`complete()` se todas as pré-condições ainda valerem) ou `cancelled(reason)`:

- `SLOT_LEFT`: o jogador saiu;
- `DESPAWNED`: o objeto saiu de jogo;
- `EPOCH_CHANGED`: o objeto mudou de dono ou espaço;
- `TIMEOUT`: o tempo-limite expirou;
- `cancel()` explícito; ou
- `SESSION_ENDED`: a sessão parou.

Fluxos longos nunca precisam verificar manualmente de novo se o jogador e o objeto ainda existem.

## Réplicas de rede nos clientes

Cada cliente mantém réplicas de rede de tudo o que seu jogador pode ver: objetos `ALL` e `OWNER` do próprio jogador no
espaço global, além dos objetos no nível que o jogador acompanha no momento (onde um de seus objetos controlados surgiu
ou se moveu por último; se o herói do jogador morrer, o cliente permanece nesse nível até o nível ser removido).
Réplicas de tipos criados em tempo de execução são instanciadas da cena do tipo com os nós `server_only` removidos;
réplicas de objetos pré-colocados no nível são os nós dentro da cópia local da cena daquele nível no cliente.

Toda réplica recebe seu estado inicial do servidor antes de `_ready()` rodar, de modo que nós `Area3D` nunca disparam
falsas sobreposições na origem do mundo. As réplicas renderizam `interpolation_delay` (0,1 s por padrão) atrás do tick
estimado do servidor (`session.get_display_tick()`). Sobre um transporte loopback em memória (o cliente local do
anfitrião), as réplicas atrasam apenas um tick porque pacotes nunca chegam atrasados e um atraso maior dessincronizaria
o contato com o herói do anfitrião.

No cliente, `NetWorld` rejeita solicitações mutáveis de servidor como erros, enquanto consultas de leitura funcionam de
forma idêntica nas réplicas: `find()`, `get_id()`, `get_owner_slot()`, `get_epoch()`, `get_space()`, `get_role()`,
`same_space()`, `get_spaces()` e `get_controlled()` (para o compartimento do jogador local). `session.get_slots()`
expõe a tabela de jogadores replicada junto com `slots_changed`.

### Acompanhando o nível do jogador

O código do jogo no cliente carrega as cenas de nível enquanto `NetWorld` determina qual espaço acompanhar e quando seu
estado inicial está completo:

```gdscript
var world := session.world
world.space_announced.connect(func(space: NetSpace) -> void:
	var level: Node = load(space.key).instantiate()   # space.key corresponde à chave passada a add_space()
	world.describe_space(space, level))               # mantenha fora da árvore de cena até sincronizar
world.space_synced.connect(func(space: NetSpace) -> void: levels.add_child(space.root))
world.space_removed.connect(func(space: NetSpace) -> void:
	if is_instance_valid(space.root) and not space.root.is_queued_for_deletion():
		space.root.queue_free())
```

| Evento | Comportamento do cliente |
|---|---|
| Objeto controlado surge ou move-se para um nível | Emite `space_announced(space)`; o jogo instancia a cena do nível e chama `describe_space()` |
| `describe_space(space, root)` | Valida o hash de objetos do nível contra o servidor (`ERR_INVALID_DATA` em divergência), remove nós `server_only` e sinaliza ao servidor para transmitir objetos de nível modificados, remoções e objetos criados em tempo de execução |
| Sincronização inicial concluída | Réplicas do nível antigo recebem `despawning_method` com `SPACE_LEFT` e saem; emite `space_synced(space)` para o jogo adicionar `space.root` à árvore, ativando seus objetos (`space_activated`). Objetos que se moveram diretamente do nível antigo para o novo transferem-se sem desaparecer |
| Nível mais recente anunciado no meio do carregamento | Descarta o espaço em carregamento (`space_removed`); o anúncio mais recente vence |
| O servidor remove o nível | Réplicas recebem `SPACE_REMOVED`, e então `space_removed` dispara |

Chame `release_space(space)` para abandonar um espaço antes de concluir a sincronização inicial.

No servidor, `slot_space_synced(slot, space)` dispara uma vez por `describe_space()` quando o cliente confirma o estado
inicial completo daquele espaço (`is_space_synced(slot_id, space)` consulta o mesmo estado). Para projetos que usam
`LevelSet` e `LevelHost`, `addons/iso_orbit/adapter_levels_to_network/` automatiza todo esse ciclo de vida incluindo
viagens.

### Como as réplicas exibem o estado

Cada `NetProperty` em um esquema escolhe como as réplicas interpolam entre dois instantâneos do servidor:

| `display` | Tipos suportados | Interpolação na réplica |
|---|---|---|
| `HOLD` (padrão) | Qualquer tipo suportado | Último valor no tick de exibição ou anterior (para mudanças raras) |
| `SNAP` | Qualquer tipo suportado | Último valor no tick de exibição ou anterior (para mudanças discretas frequentes) |
| `LINEAR` | `float`, vetores, `Color` | Interpolação linear; um `float` com `period` envolve pelo caminho mais curto (para progresso cíclico) |
| `ANGLE` | `float` (radianos) | Interpolação angular pelo menor arco |
| `BASIS` | `Basis`, `Quaternion` | Interpolação esférica/por arco de rotação |
| `TRANSFORM` | `Transform3D` | Rotação por arco com interpolação linear de posição e escala |

Tipos Variant suportados: `bool`, `int`, `float`, `String`, `StringName`, `Vector2`, `Vector2i`, `Vector3`,
`Vector3i`, `Vector4`, `Color`, `Quaternion`, `Basis`, `Transform3D` e `PackedByteArray` (inferidos a partir do valor da
propriedade no nó).

- `audience` controla os destinatários: `ALL`, `OWNER`, `OTHERS` (todos exceto o dono) ou `SPAWN` (enviado uma vez na
  aparição para propriedades visuais imutáveis). Trocar o dono reenvia a visão de cada jogador afetado.
- `precision` quantiza floats em passos fixos (por exemplo, `0.001` para milímetros; `0` envia floats completos de 32
  bits).
- `notify` invoca `NetSchema.changed_method` sempre que a propriedade muda no tick de exibição.
- O estado codificado por objeto e por jogador não pode exceder 1000 bytes (incluindo `params` na criação ou no registro
  de nível); crescimento posterior acima de 1000 bytes registra erro uma vez e pula esse objeto sem travar os demais.

```gdscript
var schema := NetSchema.of([^":position", ^":quaternion", ^":health"])
schema.properties[0].display = NetProperty.Display.LINEAR
schema.properties[0].precision = 0.001
schema.properties[1].display = NetProperty.Display.BASIS
schema.properties[2].notify = true             # chama net_changed(^":health") nas réplicas
schema.changed_method = &"net_changed"
```

Propriedades de posicionamento na raiz (`position`, `rotation`, `quaternion`, `basis`, `scale`, `transform`) replicam
em relação à raiz do espaço (que fica na origem em todos os pares), portanto trocar de pai dentro do espaço do servidor
mantém os clientes alinhados. `mark_teleported(node)` e `move_to_space()` encaixam réplicas imediatamente em vez de
interpolar pelo intervalo, e pausas nas atualizações nunca fazem réplicas derivarem no período ocioso.

Réplicas seguem uma regra de escritor único: se o código do cliente sobrescrever localmente uma propriedade `HOLD` ou
`SNAP`, o fluxo restaura o valor autoritativo em até 15 ticks e registra um aviso. Liberar manualmente uma réplica no
cliente registra um aviso e faz o servidor recriá-la enquanto continuar visível.

### Estado gerenciado por codec

Objetos complexos cujo estado não cabe em uma lista de propriedades planas (como personagens) atribuem um
`NetStateCodec` a `NetSchema.codec`. O codec lê o estado do objeto, codifica visões do dono e de não donos, decodifica
instantâneos, mistura estados, aplica-os às réplicas, posiciona novas réplicas antes da entrada na árvore e controla
como cada par simula o objeto. Quaisquer propriedades adicionais do esquema replicam junto com o estado do codec sob a
mesma versão, compartilhando `poll_ticks`, `mark_dirty()`, transportadores, orçamentos e reenvios. Um codec com predição
permite que o cliente dono avance seu objeto imediatamente (veja [Predição](#predição)).
`addons/iso_orbit/adapter_ground_character_to_network/` fornece o codec para `GroundCharacter`.

### Sobre outro objeto

```gdscript
world.set_carrier(crate, cart)    # caixote sobe no carrinho
world.set_carrier(crate, null)    # caixote desce
```

`set_carrier(node, carrier)` replica a transformação de `node` em relação a `carrier` para que passageiros (elevadores,
carrinhos em movimento) fiquem presos à réplica do transportador a cada quadro. O movimento físico real permanece no
código do jogo (troca de pai, física ou scripts). Ambos os nós devem ser instâncias `Node3D` em rede no mesmo espaço de
nível, e cadeias de transportadores não podem conter ciclos nem exceder `MAX_CARRIERS` (4 elos); chamadas inválidas são
rejeitadas imediatamente.

Subir e descer misturam-se em espaço do mundo sem saltos. Passageiros descem automaticamente se seu transportador
desaparecer ou sair da árvore, ou se qualquer um dos dois mudar de espaço, permanecendo em sua posição atual no mundo.
Nos clientes, um passageiro só entra em jogo depois que seu transportador existe; `get_carrier()` retorna o
transportador ativo no tick de exibição da réplica. Enquanto estiver sobre um transportador, a predição do lado do
cliente é suspensa (papel `CONTROLLED`) enquanto a entrada continua sendo transmitida, retomando a partir do estado do
servidor ao descer.

### Orçamentos e priorização

A cada tick, o servidor envia a cada cliente no máximo um pacote de 1200 bytes, limitado por `slot_budget` (64000 B/s
por jogador por padrão; `0` = ilimitado) e pelo opcional `server_budget` (envio total somando todos os jogadores,
distribuído em rodízio). Cabeçalhos de pacote, confirmações e atualizações da tabela de jogadores sempre vão primeiro.
Criações, remoções e eventos usam no máximo metade do orçamento restante enquanto houver atualizações de estado na fila;
o espaço restante vai para estados de objetos controlados pelo jogador, seguidos por outros objetos visíveis ordenados
pelo tempo de espera acumulado multiplicado por `NetSchema.priority` (evitando inanição).

Por padrão, o servidor amostra propriedades de objetos a cada tick. Definir `poll_ticks = N` espalha as leituras a cada
`N` ticks; definir `poll_ticks = 0` lê apenas quando o código do jogo chama `world.mark_dirty(node)`. Todas as
propriedades são sempre amostradas na criação, mudança de espaço, troca de dono ou troca de transportador. Cada estado
alterado é codificado no máximo uma vez por tick para o dono e uma vez para não donos, independentemente de quantos
espectadores haja.

Qualquer valor interpolado (`LINEAR`, `ANGLE`, `BASIS`, `TRANSFORM` ou estado de codec) amostrado a cada `N` ticks exige
um `interpolation_delay` maior que `N` ticks mais a latência de rede — caso contrário, réplicas engasgam aguardando a
próxima amostra. Clientes registram um aviso único por tipo ou objeto de nível cujo período de amostragem sozinho atinja
ou exceda `interpolation_delay`.

Objetos inalterados são reenviados oportunisticamente a cada 5–10 s quando há espaço livre no pacote. Se o estado
comparável de uma réplica divergir do servidor (excluindo propriedades somente `SPAWN` ou restritas por público), o
cliente corrige e registra um aviso de desvio (tratado como falha em testes).

### Papéis e notificações de réplicas

`get_role()` informa o papel atual de uma réplica: `CONTROLLED` (pertence ao jogador local e é controlada por ele,
exibindo o estado do servidor), `PREDICTED` (prevista localmente — veja [Predição](#predição)) ou `OBSERVER` (todas as
demais réplicas). Réplicas invocam os retornos de ciclo de vida do esquema mais três ganchos exclusivos do cliente:

| Retorno | Gatilho |
|---|---|
| `spawned_method(role)` | A réplica entra em jogo |
| `changed_method(path)` | Uma propriedade com `notify = true` muda no tick de exibição |
| `role_method(role)` | O jogador local ganhou/perdeu controle, ou a predição começou/parou |
| `event_method(name, args)` | Um evento de objeto chega no tick de exibição |
| `despawning_method(reason)` | A réplica sai: motivos do servidor (`DESPAWNED`, `FREED`, `SPACE_REMOVED`), `OUT_OF_VIEW` (o jogador não vê mais o objeto), `DETACHED` (retirado da árvore no servidor), `SPACE_LEFT` (o jogador foi para outro nível), `RELEASED` (a réplica devolveu um nó adotado) ou `SESSION_ENDED` |

`NetWorld` também emite seus sinais nos clientes, incluindo `object_event`, `space_event`, `space_announced` e
`space_synced`.

### Eventos

Eventos transportam efeitos pontuais transitórios (sons, clarões, falas). O servidor os emite e os clientes que os veem
os recebem no tick de exibição antes de qualquer remoção no mesmo tick:

```gdscript
world.emit_event(lever, &"creak")                                         # todos os espectadores da alavanca
world.emit_event(hero, &"hurt", [12], NetEvent.Audience.EXCEPT_OWNER)     # o dono já tocou localmente
world.emit_space_event(space, &"thunder", [], Vector3(10.0, 0.0, 4.0))    # todos no espaço na posição
```

Nomes de eventos têm limite de 32 bytes e argumentos de 256 bytes (usando tipos suportados de Variant). Cada evento é
entregue no máximo uma vez dentro do seu `lifetime` (1 s por padrão). Eventos de objetos que surgiram e desapareceram
entre pacotes degradam-se para eventos de espaço na posição do objeto. Eventos retransmitidos sob perda de pacotes podem
chegar fora da ordem de emissão — qualquer mudança persistente pertence ao estado replicado e não a eventos.

## Entrada do jogador e comandos

### Quadros de entrada

Objetos marcados como controlados (`set_controlled()`) com uma `NetInputSource` em `NetSchema.input` avançam no servidor
a partir de quadros de entrada por tick enviados pelo cliente. Clientes amostram a entrada em um quadro por tick durante
a fase de entrada na prioridade de física `0` — emita entradas em retornos de entrada ou em um `_physics_process()` com
prioridade abaixo de `0` para que caiam no tick atual. Cada pacote reenvia todos os quadros não confirmados até 600
bytes e 1 s de histórico (descartando os mais antigos primeiro; máximo de 512 bytes por quadro), tornando perdas
isoladas de pacotes transparentes.

O servidor aplica um quadro por tick em sequência enquanto o codec impede o objeto de avançar de forma autônoma:

| Condição | Comportamento do servidor |
|---|---|
| Nenhum quadro disponível neste tick | Mantém o objeto parado preservando o estado anterior de entrada e acumula o tick para compensação, preservando o passo 1:1 de ticks |
| Nenhum quadro por `input_idle_time` (0,5 s) | Chama `NetInputSource.neutral()` uma vez e avança o objeto sem entrada |
| A fila excede `input_queue_frames` (3) com ticks acumulados | Consome dois quadros por tick até gastar os ticks acumulados, alcançando após picos de latência sem descartar quadros |
| A fila excede `input_queue_frames` continuamente por 1 s | Detecta relógios adiantados no cliente, envio antecipado ou travadas do servidor; descarta um quadro excedente por tick (contado em `PlayerSlot.dropped_frames`) ao longo de ~2 s para que nenhum cliente ultrapasse o tempo do servidor, disparando reconciliação no cliente |
| A fila excede 1 s de quadros | Descarta os quadros mais antigos |
| Quadro de uma época anterior (dono ou espaço mudou) | Confirmado e ignorado |
| Quadro para objeto não controlado ou carga malformada | Descartado e contado em `PlayerSlot.dropped_frames`; enquanto chegam apenas quadros malformados, o objeto espera como se nenhum quadro tivesse chegado |

### Predição

Quando o esquema de um objeto controlado fornece tanto uma `NetInputSource` quanto um `NetStateCodec` com predição
(`predicts()` retorna `true`, como `GroundCharacterNetCodec` com `predict = true`), o cliente dono avança seu objeto
localmente na entrada — entregando pulos e giros com latência zero mantendo o servidor autoritativo (papel `PREDICTED`):

1. Antes de chegar o primeiro estado do servidor confirmando um quadro do jogador, o objeto renderiza como réplica do
   servidor (`CONTROLLED`). Ao receber esse estado, o cliente o restaura, reproduz os quadros locais seguintes e avança
   cada novo quadro localmente durante a fase de entrada.
2. O cliente guarda até 2 s de histórico (quadro, estado pós-tick). Cada pacote do servidor marca o último quadro
   aplicado e a versão de estado resultante; assim que esse estado chega, o codec o compara com o instantâneo salvo via
   `mismatch()`.
3. Em caso de divergência, o cliente chama `restore()` com o estado do servidor e reproduz imediatamente todos os
   quadros seguintes com suas escolhas registradas (`begin_replay()`, `end_replay()`), reaplicando depois entradas ao
   vivo emitidas desde o último quadro via `NetInputSource.give_again()`. A saída visual desliza 95 % do deslocamento
   visual em `correction_time` (0,15 s) via `shift_shown()`. Correções acima de `snap_distance` (3 m) ou marcadas como
   `PLACED` pelo codec encaixam imediatamente.
4. Estados de uma nova época reiniciam a predição a partir desse estado. Confirmar um quadro mais antigo que o buffer
   de histórico de 2 s dispara uma reconciliação completa.

Como o servidor executa quadros 1:1 com o cliente e aplica comandos e escolhas entre as mesmas fronteiras de quadros,
latência normal, oscilação e perda transitória de pacotes geram zero correções. Correções ocorrem apenas quando o estado
do servidor diverge (obstáculos ou impulsos exclusivos do servidor, teletransportes, quadros perdidos em
definitivo ou quadros descartados por relógio adiantado). Estar sobre um transportador suspende a predição (veja
[Sobre outro objeto](#sobre-outro-objeto)).

Codecs personalizados com predição implementam `predicts()`, `mismatch()`, `restore()`, `begin_replay()`,
`end_replay()`, `place_of()` e `shift_shown()`; fontes de entrada personalizadas implementam `hold_live()` e
`give_again()`. Objetos simulados devem reproduzir deterministicamente a partir de qualquer instantâneo restaurado, e
repetir um comando dentro do mesmo tick precisa ser idempotente porque entradas ao vivo são reaplicadas após o replay.

### Adotando o herói do jogador

Cenas de cliente frequentemente já montam o herói local com câmera, entrada e HUD conectados. Chamar `adopt(kind, node)`
vincula esse nó existente à réplica de `kind` pertencente ao jogador local em vez de criar uma duplicata:

```gdscript
session.world.adopt(&"hero", $Hero)    # apenas no cliente; o nó precisa estar na árvore de cena
```

Quando a primeira réplica de `kind` do jogador chega, ela assume o nó adotado no lugar e o teletransporta para a
transformação do servidor. O nó não pode conter caminhos `server_only` (o mundo recusa remover nós de uma cena gerida
pelo jogo) e `kind` precisa existir em `session.kinds`. Sempre que não houver réplica correspondente ativa (antes do
surgimento, após a remoção ou durante carregamento de nível), `NetWorld` estaciona o nó — ocultando-o, pausando seu
processamento e desativando colisões — e o reconecta automaticamente quando a próxima réplica chega. Modificar um nó
estacionado dispara um aviso e reverte a alteração. Chame `release(kind)` para desvincular o nó (a réplica ativa sai com
`RELEASED`, uma réplica padrão a substitui e o estado anterior ao estacionamento do nó é restaurado). Chamar `adopt()`
em um servidor, em um nó já em rede ou duas vezes para o mesmo tipo retorna erro.

### Comandos

Comandos são ações pontuais confiáveis solicitadas pelos clientes (puxar uma alavanca, confirmar um portal, enviar
chat). Servidor e clientes registram tabelas de comandos idênticas antes de iniciar; os tratadores executam somente no
servidor:

```gdscript
# Registre no servidor e nos clientes; tratadores no cliente nunca são chamados.
session.register_command(&"use", [TYPE_INT], _on_use, true)    # vinculado à época do objeto
session.register_command(&"say", [TYPE_STRING], _on_say)

func _on_use(slot: PlayerSlot, object: Node, lever_id: int) -> void:
	...

# Envie a partir de um cliente:
session.send_command(&"use", [lever_id], hero)    # direcionado ao herói controlado do jogador
session.send_command(&"say", ["Hello"])           # direcionado ao compartimento do jogador
```

`send_command()` retorna um ID de comando e retransmite de forma confiável (inclusive através de quedas temporárias) até
o servidor executá-lo exatamente uma vez ou emitir `command_refused`. Comandos de compartimento e comandos para objetos
sem entrada executam em ordem durante a primeira fase de aplicação; comandos para objetos dirigidos por entrada executam
entre o quadro de entrada registrado imediatamente antes de `send_command()` e o quadro seguinte para agirem sobre o
estado exato que o jogador viu (aguardando enquanto quadros de entrada aguardam, ou executando imediatamente se o objeto
estiver ocioso). Comandos vinculados à época são recusados se o objeto alvo tiver mudado de espaço ou dono nesse meio
tempo; comandos não vinculados à época ainda são executados.

| Código de recusa | Causa |
|---|---|
| `OTHER_EPOCH` | Comando vinculado à época chegou depois de o objeto mudar de espaço ou dono |
| `OBJECT_GONE` | O objeto alvo foi removido ou está saindo |
| `NOT_IN_PLAY` | O servidor removeu o objeto da árvore (também rejeita comandos aguardando quadros) |
| `NOT_CONTROLLED` | O jogador remetente não controla o objeto alvo |
| `TOO_MANY` | Excedeu `commands_per_second` (30) mais a tolerância de rajada equivalente |
| `INVALID` | Código de comando desconhecido ou incompatibilidade de tipo de argumento |
| `RESTARTED` | O cliente reconectou após travamento sem seu estado de mundo anterior (comandos de quadro enfileirados antes do travamento) |
| `SLOT_LEFT` | O jogador saiu da sessão |

Argumentos são limitados a 255 bytes. Cada pacote transporta até 16 comandos (400 bytes no total) e um cliente enfileira
até 256 comandos não confirmados. `send_command()` retorna `0` sem enviar se o objeto não for controlado ou se a fila
estiver cheia, e registra erro em chamadas inválidas (invocação no servidor, nome desconhecido, tipos de argumento
errados ou comando vinculado à época sem objeto alvo).

### Escolhas

Propriedades configuráveis pelo jogador em um objeto controlado (como altura do pulo) são marcadas com `choice = true`
em sua `NetProperty`:

```gdscript
var jump := NetProperty.of(^":jump_height")
jump.choice = true
schema.properties.append(jump)

# Gancho de validação no servidor (executa após checagens de faixa e finitude):
session.choice_rule = func(slot: PlayerSlot, node: Node, path: NodePath, value: Variant) -> bool:
	return path != ^":jump_height" or value <= 1.2
```

Clientes alteram propriedades de escolha diretamente como no modo para um jogador. Cada mudança é transmitida via
`NetSession.CHOICE_COMMAND` (sujeita a `commands_per_second`) e executa entre os mesmos quadros de entrada em ambos os
pares, mantendo predição e replay alinhados. O servidor aceita valores finitos dentro do `@export_range` da propriedade
que passem por `choice_rule`. Valores rejeitados, fora da faixa ou acima de 255 bytes são revertidos no cliente e emitem
`world.choice_refused(node, path, value)`. Enquanto controla o objeto, o cliente dono exibe os próprios valores de
escolha (e um herói adotado envia seus valores locais iniciais automaticamente); outros clientes — e o dono após perder
controle — exibem os valores do servidor. Propriedades de escolha exigem um esquema dirigido por entrada, não podem
mirar posicionamento de raiz e devem ter público `ALL` ou `OWNER`.

Qualquer `Resource` ao longo de um caminho de escolha (por exemplo,
`^"NavigationMover:settings:sprint_speed_multiplier"`) é duplicado automaticamente no objeto do servidor — e recursos ao
longo de todo caminho de propriedade de esquema são duplicados nas réplicas do cliente antes da entrada na árvore (ou em
`adopt()`) — para que editar uma instância nunca altere um recurso compartilhado da cena.

## Configurações

Os padrões em `NetSessionSettings` coincidem tanto no addon quanto na demo:

| Configuração | Padrão | Descrição |
|---|---|---|
| `max_players` | `8` | Máximo de jogadores simultâneos, incluindo o cliente local do anfitrião |
| `lost_after` | `3.0` s | Servidor: duração de silêncio antes de marcar um compartimento como `LOST` (mantenha maior que os piores travamentos do cliente, como carregamentos de nível) |
| `client_lost_after` | `2.0` s | Cliente: silêncio ou falta de confirmações antes de entrar em `LOST` |
| `reconnect_after` | `3.0` s | Cliente: espera na conexão original após `LOST` antes de iniciar novas tentativas de conexão |
| `return_window` | `60.0` s | Período de carência para recuperar um compartimento perdido (ambos os lados contam ticks locais para que um servidor pausado no depurador mantenha o compartimento por mais tempo do que o cliente espera) |
| `attempt_timeout` | `4.0` s | Cliente: duração de uma tentativa de entrada/reconexão (e espera pós-boas-vindas); servidor: tempo-limite para conexões mudas e compartimentos não confirmados |
| `connect_timeout` | `10.0` s | Cliente: tempo total disponível somando tentativas para uma conexão inicial |
| `hello_interval` | `0.25` s | Cliente: intervalo de reenvio de pacotes de saudação até obter resposta |
| `busy_slot_window` | `1.0` s | Servidor: janela de atividade recente usada para rejeitar instâncias duplicadas com `SLOT_BUSY` |
| `slot_budget` | `64000` B/s | Servidor: limite de banda de saída por jogador incluindo cabeçalhos (`0` = ilimitado; ignorado para o cliente local do anfitrião) |
| `server_budget` | `0` B/s | Servidor: limite agregado de envio para todos os jogadores (`0` = ilimitado) |
| `return_file` | `user://net_return.cfg` | Cliente: caminho do arquivo de token de recuperação após travamento (vazio desativa o retorno) |
| `peers_per_player` | `3` | Multiplicador do conjunto de pares ENet por vaga de `max_players` em hosts em escuta |
| `interpolation_delay` | `0.1` s | Cliente: atraso de renderização das réplicas atrás do tempo do servidor (maior absorve mais oscilação/perda; menor reduz latência; deve exceder `poll_ticks` + latência para propriedades misturadas; forçado a 1 tick em loopback em memória) |
| `input_queue_frames` | `3` | Servidor: profundidade alvo do buffer de oscilação por objeto controlado antes de acelerar (maior = mais suave sob oscilação; menor = menos latência) |
| `input_idle_time` | `0.5` s | Servidor: espera antes de aplicar entrada neutra quando param de chegar quadros (`0` = imediato) |
| `commands_per_second` | `30` | Servidor: limite de taxa de comandos por jogador com tolerância de rajada equivalente (excedente recusado com `TOO_MANY`) |

`NetSession` registra avisos na inicialização para ajustes contraditórios — como `return_window` menor que
`client_lost_after + reconnect_after`, ou orçamento abaixo de `8000` B/s (mal maior que cabeçalhos de pacotes) — e
clientes avisam uma vez por tipo ou objeto de nível cujo período de amostragem misturada excede `interpolation_delay`.

## Criptografia (DTLS)

Por padrão, o ENet envia pacotes UDP em texto simples. Em uma rede compartilhada (Wi-Fi público, LAN ou roteador não
confiável), qualquer pessoa escutando o tráfego pode ler pacotes ou capturar o token de compartimento de recuperação
após travamento de um jogador (`NetReturnFile`) e assumir sua vaga.

`ENetTransport` oferece suporte ao **DTLS** integrado do Godot (Datagram Transport Layer Security — o equivalente UDP
do HTTPS) por meio de duas propriedades opcionais:

- `tls_options: TLSOptions` — `null` por padrão (sem criptografia). Passe `TLSOptions.server(key, certificate)` em um
  transporte de servidor em escuta e `TLSOptions.client(trusted_chain)` (ou `TLSOptions.client_unsafe()` durante
  testes locais) em um transporte de cliente.
- `tls_hostname: String` — nome de host opcional do certificado verificado por um cliente com verificação. Quando vazio,
  o transporte usa o endereço do servidor passado para `start_client()` (ou salvo em `NetReturnFile`).

`ENetTransport.create_host()` valida o papel de `TLSOptions` (servidor vs. cliente) e verifica se o servidor possui
tanto uma chave privada quanto um certificado antes de ativar o DTLS, retornando `null` com uma mensagem clara em
`get_error()` em caso de configuração incorreta. Transportes criptografados acrescentam `(DTLS)` em `describe()`.
Ambos os lados devem coincidir: um cliente em texto simples não consegue entrar em um servidor DTLS (o handshake expira
com `CONNECT_FAILED`), e `LoopbackNetwork` permanece sem criptografia em memória.

### Contra o que o DTLS protege

Duas configurações diferentes de certificado oferecem dois níveis de proteção:

| Configuração | Protege contra interceptação e roubo de token | Protege contra falsificação ativa do servidor (MITM) | Uso típico |
|---|---|---|---|
| **Certificado autoassinado** (`TLSOptions.client_unsafe()`) | Sim — todos os pacotes UDP e tokens de compartimento trafegam criptografados na rede | Não — o cliente não verifica a identidade do servidor diante de uma autoridade confiável | Partidas locais, jogos em LAN e a demo sem nome de domínio |
| **Certificado verificado por CA** (`TLSOptions.client(ca_chain)`) | Sim — todos os pacotes UDP e tokens de compartimento trafegam criptografados na rede | Sim — o cliente verifica a cadeia de certificados e o nome de host do servidor | Servidores de produção com domínio e certificado confiável |

### Conectando o DTLS no seu jogo

```gdscript
# Servidor: carregue sua chave privada e a cadeia de certificados X.509.
var key := CryptoKey.new()
key.load("res://certs/server.key")
var cert := X509Certificate.new()
cert.load("res://certs/server.crt")

var server_transport := ENetTransport.new(7777)
server_transport.tls_options = TLSOptions.server(key, cert)
session.start_server([server_transport])

# Cliente: verifique o certificado do servidor contra sua cadeia de CA confiável (ou CAs do sistema se null).
var ca := X509Certificate.new()
ca.load("res://certs/ca.crt")

var client_transport := ENetTransport.new()
client_transport.tls_options = TLSOptions.client(ca)
client_transport.tls_hostname = "game.example.com"
session.start_client(client_transport, "game.example.com", 7777, "Wanderer")
```

### Como a demo configura a criptografia

No repositório da demo (`gdscript/network/demo_net_tls.gd`), a criptografia é opcional para que os jogadores nunca
sejam obrigados a passar por uma configuração manual de certificados:

- Na primeira abertura de `gdscript/network/net_launcher.tscn`, uma caixa de diálogo única pergunta se deseja configurar
  o DTLS agora. Escolher **Não** grava `network/dtls_prompted` em `user://settings.cfg` (preservado mesmo após
  **Redefinir tudo**) e nunca mais pergunta. O modo solo (`gdscript/boot.tscn`) roda em memória e nunca exibe o aviso.
- Escolher **Sim, configurar** gera uma chave RSA local de 2048 bits e um certificado autoassinado usando a classe
  integrada `Crypto` do Godot, salva-os em `user://net_dtls.key` e `user://net_dtls.crt` e ativa
  `network/dtls_enabled`.
- Se a criação ou o salvamento do certificado falhar (por exemplo, bloqueado por antivírus ou permissões de pasta), a
  demo nunca trava nem impede jogar: a criptografia permanece desligada, uma mensagem de erro orienta o jogador a abrir
  **Configurações (F10) → Rede** para tentar novamente depois e o inicializador prossegue normalmente.
- Quando `network/dtls_enabled` está ativada, os servidores nunca recuam silenciosamente para texto simples caso o
  arquivo de certificado esteja ausente ou ilegível; o inicializador avisa o jogador e oferece
  **Abrir configurações de rede** para recriar o certificado ou desativar a criptografia.
- Substituições por linha de comando para servidores dedicados e testes: `--dtls` / `--no-dtls`, `--cert <path>`,
  `--key <path>`, `--ca <path>` (alterna o cliente da demo para `TLSOptions.client()` verificado) e
  `--tls-hostname <name>`.

## Depuração

`NetSession.get_debug_facts()` retorna o que a rede da sessão está fazendo no momento como valores simples (números,
strings, e arrays e dicionários deles, com chaves string), prontos para `JSON.stringify()`. As perdas são contadas a
partir dos números de pacote do próprio fluxo, e os bytes correspondem aos pacotes do fluxo sem os cabeçalhos do
transporte, de modo que os dados são lidos da mesma forma sobre ENet e sobre loopback. Enquanto a sessão não estiver em
execução, apenas `state` e `close_reason` estarão presentes.

| Chave | Lado | Significado |
|---|---|---|
| `role`, `state`, `tick`, `tick_rate`, `paused` | ambos | `"server"` ou `"client"`, o estado da sessão, seu tick, ticks de física por segundo e se a árvore está pausada |
| `net_time_usec` | ambos | `mean`, `p99` e `max` em microssegundos do trabalho próprio da sessão por quadro de física nos últimos 5 s |
| `round_trip_ms` | ambos, por jogador no servidor | Tempo de ida e volta em milissegundos; −1 antes da primeira amostra |
| `loss_in_pct`, `loss_out_pct`, `late_in_pct` | ambos, por jogador no servidor | Parcela de pacotes perdidos entre os últimos 32: dos enviados pelo outro lado e dos enviados por este lado (pelas confirmações); −1 antes do primeiro pacote. O cliente usa apenas os pacotes mais recentes do servidor: um pacote que chega após outro mais novo não é perdido, mas atrasado (`late_in_pct`, 0 no servidor). O cliente não o confirma, então no servidor ele entra em `loss_out_pct` |
| `packets_out_s`, `bytes_out_s`, `packets_in_s`, `bytes_in_s` | ambos, por jogador no servidor | Pacotes e bytes do fluxo no último segundo completo |
| `packets_out`, `bytes_out`, `packets_in`, `bytes_in` | ambos, por jogador no servidor | Totais desde o início da conexão |
| `spaces` | ambos | `id`, `key`, `state` e número de `objects` ativos de cada espaço |
| `slots` | servidor | Uma entrada por jogador: `id`, `name`, `state`, `epoch`, `local`, `connected`, `dropped_frames`, `commands_run`, `commands_refused`, as chaves de fluxo acima e as chaves abaixo |
| `budget_use_pct` | servidor, por jogador | Parcela de `slot_budget` consumida pelos pacotes do jogador no último segundo; −1 sem orçamento ou para um jogador local |
| `seen`, `waiting`, `followed`, `frames_queued` | servidor, por jogador | Objetos no campo de visão do jogador, os que ainda têm algo a enviar, o nível acompanhado pelo jogador e os quadros de entrada em espera por número de objeto |
| `objects`, `digest` | servidor, por jogador | O que o jogo do jogador deve manter: o número de objetos e um resumo (digest) de suas identidades |
| `joining`, `unknown_connections`, `objects` | servidor | Jogadores em processo de entrada, conexões que ainda não se identificaram e todos os objetos em rede |
| `slot`, `name`, `attempt` | cliente | Vaga do jogador, nome e tentativa de conexão |
| `buffer_ticks`, `display_delay_ticks` | cliente | Quanto o estado mais recente do servidor está à frente do tick de exibição (abaixo de zero, as réplicas aguardam por ele) e o atraso alvo da exibição |
| `copies` | cliente | Réplicas por papel: `controlled`, `predicted` e `observer` |
| `objects`, `digest`, `followed` | cliente | Réplicas mantidas, o resumo de suas identidades e o nível mais recente anunciado |
| `corrections`, `last_correction_m`, `last_correction_reason` | cliente | Correções de predição, o tamanho da última em metros e o que divergiu |
| `set_back`, `resent_differ` | cliente | Réplicas alteradas fora da rede e recolocadas no estado anterior, e estados reenviados que diferiam da réplica |
| `commands_sent`, `commands_waiting`, `frames_waiting` | cliente | Comandos enviados, os ainda não confirmados e os quadros de entrada ainda não confirmados |

Um resumo (digest) são os 12 primeiros dígitos hexadecimais de um hash MD5 sobre o número, dono, espaço e época de cada
objeto, em ordem de número: quando o `digest` de um jogador no servidor é igual ao do cliente, ambos concordam sobre
quais objetos o jogador possui e a quem pertencem. Um objeto de nível que sai de jogo no servidor mantém sua última
identidade no nível do cliente, portanto, se seu dono ou época mudarem enquanto estiver fora de jogo, os dois resumos
divergirão até que ele retorne.

`NetSession.get_debug_log()` retorna os últimos 128 acontecimentos do protocolo da sessão, do mais antigo para o mais
recente, cada um após o tick da sessão em que ocorreu: estados de sessão e tentativas, recusas e desconexões, jogadores
entrando, perdendo conexão, retornando e saindo, comandos recusados, níveis anunciados, concluídos e removidos,
correções de predição e réplicas revertidas. O registro é mantido entre inicializações da sessão.

No repositório da demo, uma verificação que falha imprime os dados e o registro de cada sessão na árvore (veja
[Testes](../../../docs/pt_BR/testing.md)), e a demo exibe os dados em um painel de depuração: **F3**
(`toggle_net_debug`) ou `--net-debug` na linha de comando. O jogo de um jogador mostra sua conexão, réplicas, predições
e comandos; um servidor, e o jogo de um host, também listam os jogadores.

## Verificações

No repositório da demo, todas as suítes de rede são opcionais e executam automaticamente via `tests/run_checks.gd`
quando este addon está presente:

- `tests/net_transport_checks.gd`: falhas de loopback com semente, perda de pacotes de handshake e conexões não
  confirmadas, conjuntos de pares cheios, códigos de desconexão e reinicializações silenciosas.
- `tests/net_session_checks.gd`: entrada, deduplicação de nomes, recusas, saída, encerramento, quedas
  unidirecionais/bidirecionais, servidores com múltiplos transportes, corridas de tentativas de reconexão (20 sementes),
  expiração de tempo-limite, `SLOT_BUSY` (também para uma instância anterior que desperta depois que uma mais nova
  assumiu seu compartimento), recuperação após travamento via `NetReturnFile` (um retorno que falha mantém o arquivo),
  perda de pacotes na entrada inicial, recuperação de servidor cheio com pares semiabertos, a contagem regressiva sobre
  um enlace unidirecional, um erro de protocolo do cliente, uma saída no mesmo tick em que uma reconexão envia a
  saudação, uma sessão removida da árvore pelo próprio sinal, sincronização da tabela de jogadores e propriedade de
  pausa com e sem jogadores remotos.
- `tests/net_overlay_checks.gd`: estados da sobreposição, contagem regressiva descontando RTT, cliques em **Sair** em
  todos os estados (inclusive pausado) sem acionamento acidental de Space/Enter, motivos de fechamento, mensagens
  personalizadas de fechamento e reinício a partir de `finished`.
- `tests/net_enet_checks.gd`: transporte ENet real no mesmo processo cobrindo ciclo de vida de réplicas, dois jogadores
  em um nível, objetos em movimento, passageiros em transportadores, filtragem por público, quadros de entrada,
  comandos e criptografia DTLS (validação de papel, clientes verificados e autoassinados, pacotes completos de
  1200 bytes em `NetHost.MAX_PAYLOAD`, rejeição de incompatibilidade texto simples/DTLS e retorno após travamento
  sobre DTLS).
- `tests/net_world_checks.gd` e `tests/net_world_random_checks.gd`: validação de catálogos, hashing, hierarquias de
  criação/remoção, posse/controle, rodadas de aplicação, `free()`/`queue_free()`, encerramento no meio de retornos,
  espaços, movimentações, visibilidade, operações, além de 50 cenários fuzz com semente de 240 ticks verificando a
  consistência entre árvore e registro a cada tick, que cada objeto ouve seus retornos de surgimento e de remoção no
  máximo uma vez e nessa ordem, e zero nós órfãos.
- `tests/net_stream_checks.gd`, `tests/net_command_checks.gd` e `tests/net_stream_random_checks.gd`: quantização,
  relógio e atraso de 1 tick em loopback, objetos de vida curta, lápides, visões que esquecem objetos que já não
  existem, acompanhamento de nível e divergência de hash, transformações relativas ao espaço, retorno após travamento
  sem estado de mundo, eventos, orçamentos/prioridades, ressincronizações ociosas, transportadores, `poll_ticks` e
  `mark_dirty()`, estado de codec, ordenação/recusas de comandos, descarte de quadros por relógio adiantado, além de 50
  cenários fuzz com semente de 600 ticks e quatro clientes sob perda, reordenação e duplicação de pacotes, quedas,
  travamentos, relógios adiantados e orçamentos apertados. Após cada período calmo, as réplicas de cada cliente são
  exatamente os objetos que seu jogador vê, com dono, espaço, época, papel, transportador e valores do servidor; nenhum
  evento aparece duas vezes; e cada comando foi executado ou recusado exatamente uma vez.

## Limites

- O ENet comprime pacotes com seu codificador de intervalo por padrão (`ENetTransport.compression`), o que reduz em
  cerca de um terço os bytes na rede. Um servidor e seus jogadores precisam usar o mesmo modo: o ENet envia um pacote
  comprimido apenas quando isso o torna menor, portanto, com modos diferentes, um jogador pode entrar e depois perder a
  conexão.
- A criptografia é opcional (opt-in): quando `ENetTransport.tls_options` é `null`, o ENet envia pacotes e tokens de
  compartimento em texto simples. Com o DTLS ativado usando um certificado autoassinado (`TLSOptions.client_unsafe()`),
  o tráfego fica protegido contra interceptação em redes compartilhadas, enquanto impedir personificação ativa do
  servidor (MITM) exige um certificado confiável e `TLSOptions.client()`.
- Servidor e clientes devem rodar na mesma taxa de ticks de física porque prazos e sequências são contados em ticks.
- Pacotes que chegam junto com a desconexão de um par são descartados (como no ENet); transmita motivos de desconexão
  por `NetPackets.Code`.
- A predição aplica-se apenas quando o codec de um objeto controlado prevê (`NetStateCodec.predicts()`) e ele não está
  sobre um transportador; caso contrário, exibe o estado do servidor (`CONTROLLED`), atrasado pelo tempo de ida e volta
  mais `interpolation_delay`.
- O custo de CPU do fluxo cresce com as chamadas GDScript por objeto alterado no servidor e por réplica em movimento no
  cliente. Em um build release a 60 Hz em um laptop, 4 jogadores com 1000 objetos em rede (100 em movimento, amostrados
  a cada 2 ticks) levaram ~4 ms/tick no servidor e ~3,3 ms/tick por cliente. Contagens maiores se beneficiam de
  `poll_ticks` mais altos ou `priority` menor.
- Com o `slot_budget` padrão de 64000 B/s e 60 ticks/s, o fluxo de um cliente transporta cerca de 45 estados de objetos
  em movimento por tick (~22 bytes cada); contagens maiores dividem a banda por rodízio de prioridade.
- Cada cliente acompanha um espaço de nível por vez.
- `add_space()` instancia uma cópia temporária fora da árvore da cena do nível no servidor para capturar valores base
  (sem invocar `_ready()`).
- Nós em rede aninhados dentro de tipos criados em tempo de execução não são rastreados como objetos em rede separados;
  nós em rede aninhados dentro de objetos pré-colocados no nível são rastreados e se movem/saem com o pai.
- Enquanto a árvore está pausada, as fases de aplicação não executam: solicitações aguardam o primeiro tick não pausado,
  e prazos de operações (contados em ticks de sessão) pausam de acordo.

---

*Esta página corresponde ao Iso & Orbit 2.0.1.*

<!-- translation of addons/iso_orbit/adapter_levels_to_network/README.md @ 58e76b16fcfb -->
# Níveis → Rede

[← Índice da documentação (repositório da demo)](../../../docs/pt_BR/index.md)

> Esta é uma tradução do [original em inglês](README.md). Onde houver diferenças, a versão em inglês é a correta.

Adaptador que conecta `levels` (`addons/iso_orbit/levels/`) a `network` (`addons/iso_orbit/network/`). Nenhum dos addons
depende do outro: `network` gerencia espaços replicados e informa aos clientes qual espaço acompanhar, enquanto `levels`
carrega e troca cenas de níveis. Este adaptador os conecta: no servidor, cada nível em um `LevelSet` torna-se um
`NetSpace` carregado uma única vez para todos os sistemas solicitantes, com viagem entre níveis ciente dos pontos de
surgimento; em cada cliente, `LevelHost` acompanha automaticamente o nível ativo do jogador.

O adaptador fornece apenas mecanismos — a política do jogo (quem viaja, viagem em grupo vs. individual, escolha do ponto
de chegada e quando descarregar níveis vazios) fica no código do seu jogo. Copie-o para multijogador com vários níveis;
omita-o em projetos para um jogador.

Parte do Iso & Orbit. Testado no Godot 4.7.2 e 4.8. Licença MIT (veja `LICENSE`).

## Conteúdo

| Arquivo | Classe | Responsabilidade |
|---|---|---|
| `net_levels.gd` | `NetLevels` (`Node`) | Servidor: registra níveis de `LevelSet` como espaços de rede, deduplica carregamentos simultâneos de nível e executa viagens para pontos de surgimento. Cliente: conduz `LevelHost` para acompanhar o espaço atual do jogador |
| `net_level_load.gd` | `NetLevelLoad` (`RefCounted`) | Alça de carregamento do servidor retornada por `load_level()`: emite `ready(space)` ou `failed(error)` uma vez e mantém o nível carregado até `release()` ser chamado |

Requer `addons/iso_orbit/levels/` e `addons/iso_orbit/network/`. O **Inspector** (Inspetor) mostra um aviso
enquanto `session` não está atribuída. `level_set` e `level_host` são verificados apenas quando o nó entra na árvore,
então o código do jogo pode atribuí-los antes de adicionar o nó; sem nenhum dos dois atribuído, o adaptador registra um
aviso.

## Configuração

1. Copie esta pasta ao lado de `levels` e `network` em `res://addons/iso_orbit/`.
2. No servidor, coloque um nó `NetLevels` ao lado do seu `NetSession` e `LevelSet`:

   ```gdscript
   var net_levels := NetLevels.new()
   net_levels.session = session
   net_levels.level_set = $Levels      # um LevelSet
   add_child(net_levels)
   ```

   Níveis já presentes em `LevelSet` quando o servidor inicia (inclusive `initial_level`) são registrados como espaços
   automaticamente. Níveis adicionados depois tornam-se espaços em `LevelSet.level_made`, antes de entrarem em seu mundo
   isolado. Não chame `world.add_space()` manualmente para eles.
3. Em cada cliente, atribua `level_host` em vez de `level_set`:

   ```gdscript
   net_levels.session = session
   net_levels.level_host = $LevelHost
   ```

   Registre sua sobreposição de conexão em `NetLevels` para que cliques do mouse e foco de teclado passem através de
   `LoadingScreen` enquanto um nível carrega. Com `NetConnectionOverlay`, registre seu painel e defina uma mensagem de
   fechamento em `following_failed` (que encerra a sessão do cliente logo em seguida):

   ```gdscript
   net_levels.register_overlay(overlay.panel)
   net_levels.following_failed.connect(func(_reason: StringName) -> void:
       overlay.set_close_message("The level could not be loaded"))
   ```

### API do servidor

| Chamada | Comportamento |
|---|---|
| `load_level(path)` | Retorna um `NetLevelLoad`. Adiciona o nível a `LevelSet` se ainda não estiver carregado ou carregando; chamadores simultâneos compartilham o mesmo carregamento. Cada alça emite `ready(space)` assim que os objetos do nível estiverem ativos (inclusive se já estiver carregado) ou `failed(error)` uma vez, durante uma fase de aplicação do mundo. Retorna `null` com erro se a sessão não estiver servindo |
| `NetLevelLoad.release()` | Libera esta alça de carregamento. Quando todas as alças liberam um nível adicionado pelo adaptador antes de qualquer objeto se mover para ele, o adaptador descarrega o nível |
| `travel(node, path, spawn_name, timeout)` | Retorna uma `NetOperation` (veja [Operações longas](../network/README.pt_BR.md#operações-longas)) para um objeto criado em tempo de execução. Marca o objeto em trânsito (`NetWorld.set_in_transit()`) e carrega o nível de destino. Assim que ficar ativo, conclui em uma fase de aplicação e move o objeto para o ponto livre mais próximo em `spawn_name`, voltado na direção do marcador. O destino pode ser o nível atual do objeto |
| `remove_level(level)` | Remove primeiro o `NetSpace` do nível (os objetos recebem `SPACE_REMOVED` na próxima fase de aplicação) e depois remove o nível de `LevelSet`. Remover um nível diretamente de `LevelSet` descarta seu espaço imediatamente |
| `get_space(level)`, `get_level(space)` | Converte entre a raiz de um nível em `LevelSet` e seu `NetSpace` |

Objetos transferidos para um nível (via `travel()` ou `NetWorld.move_to_space()`) tornam-se filhos diretamente da raiz
do nível — combinando com as réplicas de rede no cliente — e nunca de `LevelSet.get_container()`, porque `NetWorld`
rastreia a pertinência ao espaço sob o nó raiz do espaço.

Um objeto controlado por jogador permanece em trânsito após a chegada até o seu cliente concluir a sincronização do
nível de destino (`NetWorld.slot_space_synced`), até o limite de `arrival_timeout`. Enquanto está em trânsito, o
servidor o avança sem entrada do jogador e o cliente renderiza o estado do servidor em vez de prever. Uma operação de
viagem é cancelada automaticamente se:

- o objeto mudar de dono ou espaço, for removido ou seu jogador dono sair;
- `timeout` expirar;
- o nível de destino falhar ao carregar;
- `cancel()` for chamado; ou
- uma nova `travel()` começar para o mesmo objeto.

No cancelamento, a alça de carregamento é liberada e o sinalizador de trânsito é limpo.

### Acompanhamento de nível no cliente

Consulte a etapa de transição atual do cliente via `get_following()`:

| Gatilho | Comportamento do cliente (estado de `get_following()`) |
|---|---|
| Um dos objetos controlados do jogador surge ou move-se para um nível | `LevelHost` inicia um carregamento retido atrás da tela de carregamento (`LOADING`) |
| A cena do novo nível é instanciada | Chama `NetWorld.describe_space()`, e o servidor começa a transmitir objetos (`WAIT_SYNC`) |
| A sincronização inicial do nível conclui | `LevelHost` libera a troca retida (`SWAPPING`) e finaliza (`NONE`) |
| Um nível mais recente é anunciado no meio da transição | Cancela a troca em andamento e começa a carregar o nível mais recente |
| O carregamento falha, os objetos do nível diferem dos do servidor ou a sincronização excede `sync_timeout` estando conectado | Emite `following_failed(reason)` (`load_failed`, `level_differs` ou `sync_timeout`) e sai da sessão |

Enquanto uma sessão está ativa, `NetLevels` define `LevelHost.pause_game` e `LevelHost.portals_change_level` como
`false`, restaurando seus valores anteriores quando a sessão encerra. Iniciar manualmente `LevelHost.change_level()`
durante uma sessão é cancelado com erro. Portais emitem `LevelHost.portal_travel_requested` para que o código do cliente
possa solicitar ao servidor (normalmente via um comando de rede).

Durante uma troca de nível, a réplica de rede do personagem do jogador sai do nível antigo e surge no novo. Se o seu
cliente mantiver um nó de herói persistente (com câmera e HUD anexados) via `NetWorld.adopt()`, o herói é estacionado
durante o carregamento e reconectado automaticamente no nível de destino.

| Ajuste | Padrão | Finalidade |
|---|---|---|
| `arrival_timeout` | `30.0` s | Servidor: tempo máximo em que um objeto controlado por jogador permanece em trânsito após chegar a um novo nível |
| `sync_timeout` | `15.0` s | Cliente: tempo máximo conectado aguardando um nível descrito concluir a sincronização inicial (quedas de conexão não consomem esse temporizador) |

## Política de viagem da demo

No repositório da demo, as regras de viagem ficam no código do jogo e não neste addon:
`gdscript/network/demo_travel_policy.gd` (`DemoTravelPolicy`), posicionado ao lado de `NetLevels` tanto no servidor
quanto nos clientes. Quando um jogador confirma um portal, o cliente envia um comando `travel` contendo o caminho do
portal. O servidor verifica se o portal pertence ao nível atual do personagem, permite esse viajante e está sobreposto
ao personagem no momento antes de iniciar `travel()`.

| Ajuste da política | Padrão | Comportamento |
|---|---|---|
| `travel_together` | `true` | Qualquer viagem por portal leva junto todos os jogadores daquele nível, e recém-chegados surgem no nível ativo do grupo. Quando `false`, jogadores viajam de forma independente e recém-chegados surgem em `LevelSet.initial_level` |
| `character_kind` | `&"hero"` | Tipo criado para cada recém-chegado em um local livre no ponto de surgimento `default` do nível de chegada; deixe vazio para criar personagens no seu próprio código |
| `newcomers_near_host` | `true` | Faz recém-chegados surgirem ao lado do personagem do anfitrião local no nível do anfitrião. Recua para o ponto de surgimento se não houver anfitrião ativo (servidor dedicado), se o anfitrião estiver em trânsito, se todos viajarem juntos ou se não houver espaço livre por perto |
| `empty_level_delay` | `5.0` s | Tempo de carência antes de descarregar um nível depois que todos os jogadores saem dele. O nível de chegada ativo e níveis visados por viagens em andamento nunca são descarregados |

Jogos com regras diferentes escrevem sua própria política sobre as mesmas chamadas de `NetLevels`.

## Verificações e escopo

No repositório da demo, execute `tests/run_checks.gd -- net_levels net_travel` usando o comando em
`docs/pt_BR/testing.md`:

- `net_levels_checks.gd`: níveis como espaços, carregamentos compartilhados, viagem para pontos de surgimento e
  cancelamento, acompanhamento do cliente em cada etapa, anúncios supervenientes, falhas, quedas de conexão, pausa em
  sessão local e clique em **Sair** no `NetConnectionOverlay` através de `LoadingScreen`.
- `net_travel_checks.gd`: política de viagem da demo (viagem individual e em grupo, recém-chegados entrando no meio do
  carregamento, trocas de destino no meio do carregamento, remoção de nível no meio do carregamento, jogadores saindo,
  NPCs entrando em portais, viagem ENet real em `127.0.0.1` e indicadores de conexão perdida).
- `net_travel_random_checks.gd`: 30 cenários aleatórios com semente de viagem sob perda de pacotes, latência e
  oscilação (jitter).

O servidor mantém uma cópia de cena de cada nível (`LevelSet` guarda uma instância por arquivo de cena). Cada cliente
instancia sua própria cópia local da cena a partir do mesmo arquivo, portanto servidor e clientes devem distribuir cenas
de nível idênticas. O carregamento em segundo plano segue os limites documentados em
`addons/iso_orbit/levels/README.md`.

## Documentação

No repositório da demo: `addons/iso_orbit/network/README.md`, `addons/iso_orbit/levels/README.md` e
`docs/pt_BR/systems/levels.md`.

---

*Esta página corresponde ao Iso & Orbit 2.0.0.*

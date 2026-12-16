<!-- translation of docs/en/systems/levels.md @ 5a756bc46d0e -->
# Níveis

[← Índice da documentação](../index.md)

> Esta é uma tradução do [original em inglês](../../en/systems/levels.md). Onde houver diferenças, a versão em inglês
> é a correta.

Como os níveis são gerenciados e trocados: `LevelHost` e `LoadingScreen`, `LevelPortal` e `SpawnPoint`, `LevelSet` para
servidores com vários níveis, `PlayableHero` e os três níveis da demo. O pacote reutilizável é
`addons/iso_orbit/levels/`; `PlayableHero`, `ActionPrompt` e a estrutura principal do jogo (`gdscript/main.tscn`) são
arquivos da demo montados a partir dos addons.

## A estrutura principal

`gdscript/main.tscn` é a cena persistente que permanece carregada entre trocas de nível. O nível ativo fica sob
`LevelHost`, enquanto o herói e a UI permanecem irmãos de `LevelHost` para que os níveis sejam trocados ao redor
deles.

| Nó | Classe | Responsabilidade |
|---|---|---|
| `Levels` | `LevelHost` | Mantém o nível ativo e executa transições (`initial_level` define o nível inicial) |
| `Levels/World` | — | Nível inicial (`shared/world/levels/world/world.tscn`), instanciado no editor |
| `Hero` | `PlayableHero` | Personagem do jogador com entrada, câmera, marcador de clique e prévia do caminho |
| `Hud/ActionPrompt` | `ActionPrompt` | Aviso de ação compartilhado para plataformas de teletransporte e objetos utilizáveis |
| `Hud/Subtitles` | `SubtitleDisplay` | Legendas cronometradas de fala de personagens |
| `LoadingScreen` | `LoadingScreen` | Sobreposição de transição em tela cheia exibida enquanto os níveis carregam |

`gdscript/main.gd` conecta todos eles:

| Sinal | Ação na estrutura principal |
|---|---|
| `LevelHost.portal_entered(portal)` | Exibe o aviso de ação para `portal` (salvo se `auto_travel` for `true`). Ao sobrepor várias ofertas, seleciona pela maior `priority` e depois pela menor distância horizontal |
| `LevelHost.portal_exited(portal)` | Oculta esse aviso; se o herói ainda estiver em outro portal ou `Interactable`, restaura seu aviso |
| `ActionPrompt.confirmed(source)` | Verifica se o herói ainda pode interagir com `source` e então chama `portal.travel()` ou ativa `Interactable` |
| `LevelHost.level_change_started` | Oculta o aviso de ação, legendas e HUD; desativa os controles do herói |
| `LevelHost.level_loaded(level, spawn)` | Restaura estados de `PointOfInterest` descobertos antes, conecta falas de personagens do nível a `SubtitleDisplay`, posiciona o herói em `spawn` com a câmera atrás dele e restaura a visibilidade do HUD atrás da tela de carregamento |
| `LevelHost.level_change_finished` | Reativa os controles do herói |
| `LevelHost.level_change_failed` | Restaura o HUD, reativa os controles do herói e restaura qualquer aviso de portal ativo no nível inalterado |

Na inicialização, a estrutura principal posiciona o herói no ponto de surgimento `default` do nível inicial preservando
o `OrbitCameraRig.start_yaw` inicial da câmera; chegar por um portal alinha a câmera atrás da orientação −Z do ponto de
surgimento. Lugares descobertos são rastreados por sessão pelo caminho do nível e do nó: recarregar um nível marca-os
via `PointOfInterest.mark_discovered()` para que não sejam anunciados duas vezes (um sistema de salvamento pode guardar
a mesma lista).

A instância `Hero` persiste entre trocas de nível, mantendo fôlego, aparência selecionada e estado de flutuação. O
teletransporte limpa movimentos ativos e redefine o rastreamento da câmera; preferências salvas permanecem no autoload
`Settings`.

Portais e nós `Interactable` com acompanhamento de proximidade (`addons/iso_orbit/interactables/`) compartilham um único
aviso ativo na estrutura principal. Quando várias ofertas se sobrepõem, a estrutura escolhe primeiro a maior `priority`
e depois a menor distância horizontal (com histerese e leve desempate pela direção do olhar), atualizando ao vivo
conforme o herói se move e destacando opcionalmente o objeto escolhido. Um único pressionamento de E ou clique com BEM
no aviso confirma apenas a oferta ativa. Uma troca de nível oculta o aviso, uma transição bem-sucedida limpa a lista e
uma transição falha restaura qualquer aviso válido no nível atual.

## Uma troca de nível

Quando o jogador fica sobre uma plataforma de teletransporte e pressiona E ou faz clique com BEM no aviso de ação:

1. `portal.travel()` solicita a transição. `LevelHost` valida o caminho da cena de destino, enfileira um carregamento em
   thread e retorna imediatamente. A transição começa de forma adiada (fora do retorno de física, onde nós não podem
   sair da árvore) emitindo `level_change_started`.
2. A menos que já esteja pausado ou `pause_game` seja `false`, o host pausa a árvore de cena (liberando a captura do
   cursor da câmera e restaurando qualquer cursor oculto).
3. `LoadingScreen` captura o próximo quadro renderizado (após o HUD ocultar-se), desfoca-o e escurece-o, surge em
   0,35 s, aplica um zoom suave de 6%, exibe o título do destino e uma dica de controle e começa a preencher a barra de
   progresso.
4. `ResourceLoader.load_threaded_request()` carrega o nível em segundo plano (progresso 0–85%), depois o instancia (90%)
   e emite `level_built(level)`. Uma transição retida (`held = true`) pausa aqui até `release_change()`.
5. `level_leaving(old_level)` dispara, o nível antigo desconecta seus portais e sai da árvore para ser liberado, o novo
   nível entra na árvore, seus portais se conectam e `level_loaded(new_level, spawn)` dispara para a estrutura principal
   posicionar o herói. Se algo despausou o jogo durante o carregamento, o host pausa novamente para a troca.
6. Ainda pausado, o host aguarda até `navigation_timeout` (tempo real) que todo `NavigationRegion3D` do novo nível se
   registre em `NavigationServer3D` (95%). Como o servidor de navegação sincroniza durante a pausa, os caminhos ficam
   prontos já no primeiro quadro ativo.
7. O host libera sua pausa e renderiza `warmup_frames` quadros atrás da tela de carregamento para que os shaders
   compilem e o herói se assente no chão.
8. Assim que `min_loading_time` tiver decorrido desde o início, a barra chega a 100%, a tela de carregamento esmaece e
   `level_change_finished(level)` dispara.

`LevelHost` avança essa máquina de estados em `SceneTree.process_frame` sem corrotinas, de modo que pausar a árvore
nunca trava os passos da própria transição.

Propriedades de `LevelHost`:

| Propriedade | Padrão | Significado |
|---|---|---|
| `initial_level` | — (`World` na demo) | Nível filho ativo na inicialização (primeiro filho `Node3D` se vazio; mostra aviso de configuração no painel **Scene** (Cena) se vazio com vários filhos 3D) |
| `loading_screen` | — (`LoadingScreen` na demo) | Sobreposição opcional `LoadingScreen`; se vazia, as trocas ocorrem de forma visível |
| `min_loading_time` | 0,6 s | Duração mínima em tempo real em que a tela de carregamento fica visível (evita piscadas bruscas em carregamentos rápidos) |
| `warmup_frames` | `3` | Quadros renderizados atrás da tela de carregamento após despausar para compilar shaders e assentar a física |
| `navigation_timeout` | 2 s | Espera máxima em tempo real para sincronização de todas as novas regiões de navegação (`0` pula a espera) |
| `pause_game` | `true` | Pausa a árvore durante transições; defina `false` para clientes multijogador que precisam continuar avançando ticks |
| `portals_change_level` | `true` | Chama `change_level()` automaticamente quando um portal emite `travel_requested`; defina `false` para tratar `portal_travel_requested` no código do jogo |

Sinais e métodos de `LevelHost`:

| Membro | Significado |
|---|---|
| `level_change_started(path)` | Transição iniciada; o nível anterior ainda está ativo |
| `level_built(level)` | Novo nível instanciado fora da árvore; transições retidas aguardam aqui até `release_change()` |
| `level_leaving(level)` | O nível anterior está saindo da árvore e será liberado no fim do quadro |
| `level_loaded(level, spawn)` | O novo nível está na árvore; mova o personagem para `spawn` enquanto a tela de carregamento ainda cobre a visão |
| `level_change_finished(level)` | Transição concluída e tela de carregamento esmaecida |
| `level_change_failed(path, error)` | A transição falhou (`ERR_CANT_OPEN` em erro de carga ou `ERR_INVALID_DATA` se a raiz não for `Node3D`); o nível atual continua ativo. Dispara em vez de `level_change_finished` |
| `level_change_cancelled(path)` | Transição cancelada via `cancel_change()`; o nível antigo permanece antes de `level_leaving`, o novo permanece depois. Dispara em vez de `level_change_finished` |
| `portal_entered(portal)`, `portal_exited(portal)` | Um viajante entrou ou saiu de um portal no nível ativo |
| `portal_travel_requested(portal)` | Um portal solicitou viagem (tratado automaticamente quando `portals_change_level` é `true`) |
| `change_level(path, spawn_name = &"default", title = "", held = false)` | Valida `path` e inicia uma transição (`held = true` pausa em `level_built` até `release_change()`) |
| `release_change()` | Retoma uma transição retida: a partir de `level_built` no quadro seguinte, ou sem parar ali se ainda não o alcançou (retorna `ERR_DOES_NOT_EXIST` se nenhuma estiver retida) |
| `cancel_change()` | Cancela uma transição ativa em qualquer etapa (retorna `ERR_DOES_NOT_EXIST` se nenhuma estiver em andamento) |
| `get_current_level()` | Nó do nível ativo, ou `null` antes da inicialização |
| `is_changing()` | `true` desde um `change_level()` aceito até concluir, falhar ou ser cancelado |
| `find_spawn_point(spawn_name = &"default", level = null)` | Localiza um ponto de surgimento nomeado (veja [Pontos de surgimento](#pontos-de-surgimento)) |

O nível inicial (`initial_level`) não emite `level_loaded`; inicialize-o em `_ready()` com `get_current_level()` e
`find_spawn_point()`, como faz `gdscript/main.gd`.

Solicitações feitas enquanto `is_changing()` é `true` retornam `ERR_BUSY`. `change_level()` valida caminhos
imediatamente, retornando `ERR_FILE_NOT_FOUND` para arquivos ausentes ou `ERR_INVALID_PARAMETER` para caminhos que não
sejam de cena. Cargas com falha registram um erro, liberam a pausa do host, esmaecem a tela imediatamente sem aguardar
`min_loading_time`, recolhem a entrada de carregamento falha para que novas tentativas carreguem do zero e emitem
`level_change_failed`.

Uma transição retida (`held = true`) pausa em `level_built` com o nível antigo ativo atrás da tela de carregamento até
`release_change()` ser chamado — recurso usado por um cliente de rede até o servidor ter enviado o nível.
Chamar `cancel_change()` aborta em qualquer etapa: antes de `level_leaving`, o nível construído é liberado e o antigo
permanece; após `level_leaving`, o novo nível permanece e as esperas restantes terminam imediatamente (o cancelamento
solicitado no meio da troca dispara logo após `level_loaded`). O host libera sua pausa, inicia o esmaecimento e emite
`level_change_cancelled` (um novo `change_level()` chamado dentro desse tratador traz a tela de volta a partir do seu
esmaecimento atual, mantendo sua imagem).

`LevelHost` só libera uma pausa que ele próprio criou. Evite abrir menus que assumam pausa (`UiRoot`) até
`level_change_finished` (na demo, `LoadingScreen` bloqueia F10 enquanto está ativa). Remover `LevelHost` da árvore no
meio de uma transição cancela a transição, desconecta qualquer espera de navegação pendente, libera sua pausa e fecha a
tela de carregamento que abriu (mesmo que a tela sobreviva como irmã, sem afetar um novo dono da tela). Uma tela
personalizada ainda recebe seu `close()` público enquanto seu `open()` sobrescrito está aguardando, e nunca duas vezes.
Readicionar um host retido permite novas solicitações, e solicitações enfileiradas antes da entrada na árvore iniciam ao
entrar (sair de novo as cancela). Uma carga em segundo plano cancelada continua pertencendo ao host até ser recolhida, e
solicitar o mesmo arquivo de novo a reutiliza. Liberar `LevelHost` (inclusive ao sair do jogo) aguarda o término de
qualquer carga em thread ativa para que o Godot nunca vaze recursos de carregamento pendentes ao encerrar.

Se uma `LoadingScreen` opcional sair da árvore ou for liberada no meio da transição, `LevelHost` continua e finaliza a
transição sem ela. Os tempos de `LoadingScreen` e `min_loading_time` correm em tempo real de relógio independentemente
de `Engine.time_scale`. Note que `warmup_frames` esconde o trabalho comum de shaders do primeiro quadro, não todas as
pausas de carregamento preguiçoso de recursos — meça as transições com o conteúdo real e o renderizador do seu nível.

## Portais

`LevelPortal` é uma `Area3D` (plataforma, porta ou borda de mapa). Dê a ela uma `CollisionShape3D` e uma
`collision_mask` que enxergue a camada do viajante (camada 2, `characters`); o portal não precisa de camada de colisão
própria. `LevelHost` rastreia todos os portais do nível ativo, inclusive portais adicionados dinamicamente em tempo de
execução. Mover um portal para outro nível transfere suas inscrições, e remover um portal ocupado emite `portal_exited`
para limpar qualquer aviso de ação ativo. Se um tratador de sinal mover o portal durante `travel_requested`, seu host
anterior ignora a troca automática de nível.

| Propriedade | Padrão | Significado |
|---|---|---|
| `target_level` | — | Caminho da cena (`res://` ou `uid://`) do nível de destino; guardado como caminho em vez de `PackedScene` para que níveis possam se ligar em ciclo |
| `target_spawn` | `default` | `SpawnPoint.spawn_name` de destino |
| `title` | — | Nome de exibição do destino mostrado no aviso de ação, na tela de carregamento e na placa opcional (traduzido onde exibido) |
| `title_label` | — | `Label3D` opcional acima do portal; preenchida automaticamente no jogo e pré-visualizada no editor sem alterar o texto salvo da cena |
| `traveller_group` | `player` | Grupo autorizado a usar este portal (verificado via `is_traveller(body)` localmente e em servidores de rede, então os personagens dos jogadores precisam pertencer a ele) |
| `auto_travel` | `false` | Dispara a viagem imediatamente ao entrar sem mostrar aviso de ação |

Configurações comuns:

- **Plataforma com confirmação (padrão da demo):** `auto_travel = false`. Emite `traveller_entered`/`traveller_exited`
  (encaminhados como `LevelHost.portal_entered`/`portal_exited`); a estrutura principal exibe "E Teletransporte:
  <lugar>" (funciona mesmo segurando Shift); ao confirmar, dissolve o herói (`DemoHeroDissolve`, cerca de um segundo,
  com os controles desligados) e depois chama `portal.travel()`. Uma viagem que não leva o herói a outro nível o
  traz de volta inteiro: o host recusa a troca ou, em rede, o servidor envia `DemoTravelPolicy.STAYS_ON_LEVEL` (a
  viagem é recusada ou cancelada, ou leva a um lugar no mesmo nível). Se nenhuma troca começar dentro de
  `travel_answer_wait` (20 s; a resposta do servidor pode se perder junto com a conexão), o herói volta sozinho; uma
  troca que falha ou é cancelada devolve a interface, os controles e o aviso de ação.
- **Passagem instantânea / borda de mapa:** `auto_travel = true`. Chama `travel()` imediatamente ao entrar, sem aviso de
  ação.
- **Sem tela de carregamento:** deixe `LevelHost.loading_screen` vazio para trocar níveis diretamente após o
  carregamento em segundo plano.
- **Transição por script:** chame `LevelHost.change_level(path, spawn_name, title)` diretamente em cenas de corte ou
  menus.

Tanto `travel()` quanto `auto_travel` emitem `travel_requested(portal)`. `has_traveller()` informa se há algum viajante
dentro do portal, e `has_body(body)` executa um teste imediato de sobreposição de forma contra a posição física atual de
`body` — evitando o atraso de um tick de `Area3D.get_overlapping_bodies()` para que servidores de rede possam validar
solicitações no tick de chegada (retorna `false` entre mundos 3D diferentes de `LevelSet`, máscaras de colisão
incompatíveis ou monitoramento desativado). `is_traveller(body)` verifica a participação em `traveller_group`. Todo
`LevelPortal` entra no grupo `level_portals`.

Posicione nós `SpawnPoint` de destino ao lado das plataformas, e não dentro das formas de gatilho de sua `Area3D`, para
que personagens recém-chegados não disparem imediatamente um aviso de retorno ou um laço de `auto_travel`.

## Pontos de surgimento

`SpawnPoint` é um `Marker3D` com um `spawn_name` (`default` por padrão). Personagens surgem em sua origem olhando ao
longo do eixo frontal −Z (oposto à seta azul +Z do gizmo 3D); `get_facing()` retorna esse vetor horizontal unitário.
Posicione cada `SpawnPoint` rente ao chão para que os pés pousem na superfície. Todo `SpawnPoint` entra no grupo
`spawn_points`.

`LevelHost.find_spawn_point(name, level)` retorna o `SpawnPoint` correspondente em `level` (ou no nível atual se
omitido), recuando para `default` ou `null` (durante uma troca de nível, um ponto ausente registra um aviso e recua para
a raiz). Todo nível deve definir um ponto de surgimento `default`; note que a busca compara `spawn_name`, e não o nome
do nó (na demo, `Start` e `Arrival` têm ambos `spawn_name = &"default"`). Se vários pontos compartilharem o mesmo
`spawn_name`, vence o primeiro na ordem da árvore de cena. `SpawnPoint.find(level, name)` faz a mesma busca sem um
`LevelHost`.

Quando vários personagens surgem em um mesmo marcador (como jogadores em multijogador),
`find_free_place(body, ignored = [])` retorna o ponto desobstruído mais próximo em uma grade espaçada em `spacing`
(1,5 m) — primeiro o centro do marcador, depois alternando direita/esquerda e em seguida fileiras atrás. Um ponto
candidato é válido quando as formas de colisão habilitadas de `body` não tocam geometria do mundo nem personagens em
colisão (excluindo `ignored`), há chão sólido não-personagem abaixo dele e — quando `keep_out_of_areas` é `true` —
nenhuma `Area3D` em monitoramento compatível com a camada do corpo o sobrepõe (evitando surgir dentro de portais, áreas
de proximidade ou áreas de descoberta). Os locais retornados ficam reservados até o próximo passo de física para que
simultâneos nunca se empilhem (as reservas valem por mundo 3D e respeitam as transformações completas das formas de
colisão de `body`). O corpo ainda não precisa estar na árvore. A busca usa a orientação do corpo no mundo (sua própria
base, se ele não estiver na árvore); se o posicionamento girar o corpo, chame
`find_free_place_with_basis(body, body_basis, ignored = [])` com sua base global pretendida. Se nenhum lugar estiver
livre, `find_free_place()` recua para a origem do marcador e registra um aviso.

Para buscar ao redor de uma transformação arbitrária (por exemplo, fazer um jogador que entra surgir ao lado do
anfitrião), chame `SpawnPoint.find_free_place_around(near, origin, body, body_basis)` (opcionais `ignored = []`,
`spacing = 1.5`, `keep_out_of_areas = true`). Ele busca no mundo de `near`, com fileiras ao longo do eixo x de `origin`
e atrás dele ao longo do seu eixo z, compartilha as mesmas reservas por mundo e retorna um vetor `NAN` se não houver
espaço livre.

## Vários níveis ao mesmo tempo

Um servidor multijogador que hospeda jogadores em níveis diferentes usa `LevelSet`
(`addons/iso_orbit/levels/level_set.gd`), colocando cada nível dentro de um `SubViewport` sem renderização com
`own_world_3d = true` para que física, mapas de navegação e iluminação fiquem isolados por nível.

| Membro | Significado |
|---|---|
| `initial_level` | Caminho de cena carregado imediatamente quando `LevelSet` entra na árvore (opcional) |
| `add_level(path)` | Carrega um nível de forma assíncrona (`OK`, `ERR_ALREADY_EXISTS`, `ERR_BUSY`, `ERR_FILE_NOT_FOUND`, `ERR_INVALID_PARAMETER`) |
| `level_made(level)` | Instanciado antes de entrar em seu mundo (incluindo `initial_level`); servidores de rede registram objetos de espaço aqui antes de `_ready()` |
| `level_added(level)`, `level_add_failed(path, error)` | Nível adicionado ao seu mundo, ou falha (`ERR_CANT_OPEN` / `ERR_INVALID_DATA`) |
| `remove_level(level)` | Descarrega um nível junto com seu mundo isolado |
| `level_leaving(level)` | Emitido logo antes de `remove_level()` remover os nós do nível da árvore |
| `get_level(path)`, `get_levels()`, `is_loading(path)` | Busca níveis carregados por caminho, lista todos os níveis carregados em ordem de inserção ou verifica cargas pendentes |
| `get_level_of(node)` | Retorna o nível dono do mundo de `node`, ou `null` |
| `get_container(level)`, `move_into(node, level, at)` | Retorna o contêiner irmão para entidades dinâmicas (como jogadores) naquele mundo e move `node` para lá na transformação global `at` antes da entrada na árvore, para que a física nunca veja a posição do mundo anterior |
| `find_spawn_point(level, name)` | Localiza um `SpawnPoint` nomeado em `level` |

Personagens movidos continuam funcionando em seu novo mundo porque `NavigationMover` e consultas físicas sempre leem o
`World3D` atual. Mova os jogadores para fora de um nível antes de chamar `remove_level()`. `LevelSet.file_of(path)`
canoniza caminhos `uid://` e relativos para o caminho da cena subjacente. Liberar `LevelSet` aguarda qualquer carga em
segundo plano ativa para evitar vazamento de carregadores ao encerrar.

Em multijogador, `adapter_levels_to_network` conecta `LevelSet` (servidor) e `LevelHost` (cliente) a `NetSession` (veja
o [README do adapter_levels_to_network](../../../addons/iso_orbit/adapter_levels_to_network/README.pt_BR.md)).

## A tela de carregamento

`LoadingScreen` é uma `CanvasLayer` na camada 20 (acima das janelas de `UiRoot`) que roda durante a pausa. Enquanto está
aberta, bloqueia entradas do jogo — inclusive cliques com BEM e F10 — exceto controles sobrepostos explicitamente
autorizados.

`open(title)` e `close()` iniciam de forma assíncrona e retornam imediatamente. Dois quadros após `open()` (assim que o
HUD se oculta), `LoadingScreen` captura a textura da viewport, surge com esmaecimento, define `is_covering()` como
`true` e emite `covered`. `close()` completa a barra, esmaece até sumir, define `is_open()` como `false` e emite `gone`.
A última chamada de `open()` ou `close()` decide para onde a tela vai, a partir de onde ela está: reabrir durante o
esmaecimento reutiliza a imagem capturada, e fechar antes da captura encerra imediatamente sem capturar um quadro. Sair
da árvore encerra a operação da tela.

| Propriedade | Padrão | Significado |
|---|---|---|
| `tips` | vazio (6 dicas em `gdscript/main.tscn`) | Strings traduzidas exibidas em ordem aleatória e formatadas por `tip_format` |
| `tip_format` | vazio (`InputNames.format` em `gdscript/main.gd`) | `Callable` opcional que substitui tokens de tecla `{action}` (veja [Nomes de teclas nos textos](ui.md#nomes-de-teclas-nos-textos)) |
| `tip_time` | 6 s | Tempo de exibição por dica (com esmaecimento de saída de 0,25 s e de entrada de 0,25 s entre dicas) |
| `fade_time` | 0,35 s | Duração do surgimento e do esmaecimento da tela |
| `zoom` | `0.06` | Fração sutil de zoom do fundo durante o carregamento |
| `zoom_time` | 12 s | Duração do zoom do fundo |

O quadro capturado é reduzido em 8× e sombreado por `loading_background.gdshader` (desfoque, escurecimento, vinheta); em
execuções headless ou minimizadas sem quadro, é exibido um fundo escuro sólido. A barra de progresso avança de forma
monotônica.

O estilo visual vem de `loading_screen_theme.tres` (variações `LoadingTitle`, `LoadingBar`, `LoadingTip`). Para
personalizar o layout, duplique `loading_screen.tscn` mantendo `Root` (`Control`) e os nós de nome único `%Background`
(`TextureRect`), `%Title` (`Label`), `%Tip` (`Label`) e `%Bar` (`ProgressBar`). Subclasses podem sobrescrever `open()`,
`set_progress()` e `close()` desde que respeitem `is_covering()` e `is_open()`. Consultas: `is_covering()` (a tela
cobre o jogo e não está fechando), `is_open()` (a tela está visível, surgindo ou sumindo), `get_shown_progress()`
(`0`–`1`), `get_tip()` e `refresh()` (retraduz e reformata a dica ativa sem zerar seu temporizador; a demo entra em
`ActionTexts.GROUP`).

Para manter sobreposições críticas interativas durante o carregamento (como um diálogo de desconexão), chame
`let_input_through(control)`: eventos do mouse sobre o controle, e outros eventos enquanto o foco está dentro dele,
chegam à UI; `stop_letting_through(control)` encerra isso. Esses eventos também chegam a `_input()` de nós anteriores na
árvore (a demo desativa os controles do herói durante uma troca de nível); o que a UI deixa sem tratar, a tela consome
em seus tratadores de atalhos e de entrada não tratada. Mantenha `LoadingScreen` após os nós de jogabilidade na árvore
de cena (como em `main.tscn`) para que essas entradas não passem para o nível. Um botão do mouse pressionado sobre o
controle recebe sua soltura mesmo fora dele, então o controle nunca fica preso como pressionado.

## O herói jogável

`gdscript/player/playable_hero.tscn` reúne o herói completo do jogador: `Character` (`player.tscn`, grupo `player`),
`PointClickMoveInput`, `CharacterActionInput`, `OrbitCameraRig` + `CameraArm` + `Camera3D`, `ClickMarker` e
`NavigationPathView`, já ligados por conexões de cena e script (`playable_hero.gd` também alinha `ClickMarker` à
inclinação do chão clicado via `GroundCharacter.get_ground_surface()` e `ClickMarker.show_at(point, normal)`). Como os
nós de entrada ficam aqui e não dentro de `player.tscn`, a IA pode comandar `player.tscn` diretamente.

`PlayableHero` (`playable_hero.gd`) expõe referências tipadas de nós (`character`, `mover`, `input`, `actions`,
`camera_rig`, `camera_arm`, `camera`, `click_marker`, `path_view`, além de `sounds`, `appearance`, `hover`,
`silhouette`) e três controles de alto nível:

| Membro | Efeito |
|---|---|
| `teleport(place, facing = Vector3.ZERO, turn_camera = true)` | Cancela entradas ativas do mouse (`PointClickMoveInput.cancel()`), teletransporta `character` imediatamente (`GroundCharacter.teleport()`), alinha a guinada da câmera a `facing` quando `turn_camera` é `true`, encaixa a câmera e zera o histórico de acompanhamento. Deixar `facing` em `Vector3.ZERO` preserva a orientação atual do personagem e da câmera |
| `place_at(marker, turn_camera = true)` | Chama `teleport()` para `marker.global_position` apontando ao longo do eixo −Z de `marker` |
| `controls_enabled` | Quando `false`: cancela entradas ativas do mouse, limpa o pedido de corrida rápida (sprint) e pausa os nós de entrada mantendo a órbita da câmera ativa (um caminho de clicar para mover em curso continua a menos que você também chame `mover.stop()` ou `teleport()`). Quando `true`: restaura o processamento de entrada |

Nunca mova o nó raiz `PlayableHero` em tempo de execução — `Character` move-se dentro dele e a câmera acompanha
`Character`. `PlayableHero` funciona sem `LevelHost`: chame `place_at()` sempre que o seu próprio carregador de níveis
concluir.

## Os níveis da demo

**Vale Verde** (`shared/world/levels/world/world.tscn`; veja [Mundo e navegação](world-and-navigation.md)) contém sob
`Travel`: `Start` (`spawn_name = &"default"`) na origem apontando para o norte, `IslandPad` e `YardPad` ao lado do
Círculo Antigo 12 m ao norte do ponto inicial, e `FromIsland` (`spawn_name = &"from_island"`) e `FromYard`
(`spawn_name = &"from_yard"`) ao lado dessas plataformas. Perto do início, `Things/Lever` alterna `Things/Brazier`
(clique com BEM de longe ou fique por perto e pressione E; ambos os prefabs ficam em
`shared/world/levels/world/brazier/`). Todos os três níveis reutilizam
`shared/world/props/teleport_pad/teleport_pad.tscn` com configurações de destino por instância.

**Ilha Solitária** (`shared/world/levels/island/island.tscn`) é uma ilha de 30 m de diâmetro construída com os adereços
e shaders compartilhados do Vale Verde, mais dois materiais locais da ilha:

- `island_ground.tres`: shader de grama do vale com `roads` desativado (já que as estradas de terra são definidas em
  coordenadas de mundo do Vale Verde);
- `lake_water.tres`: plano de horizonte de 600 m em azul mais claro com ondulações mais fortes;
- margem rochosa e nove pedregulhos de granito/quartzo;
- anel de limite invisível (`Edge`, 24 caixas a 14,5 m de raio) na camada de física 4 (`bounds`), bloqueando personagens
  enquanto deixa cliques com BEM e `CameraArm` passarem (incluído na geração de navegação da ilha nas camadas 1 e 4);
- Acampamento do Eremita ao norte (tenda, fogueira, barris e um `PointOfInterest` sob `Places`);
- `Arrival` (`spawn_name = &"default"`) ao sul apontando para o norte e `HomePad` voltando para o ponto de surgimento
  `from_island` do Vale Verde;
- sua própria `NavigationMesh` embutida (veja
  [Regenerando a malha de navegação](world-and-navigation.md#regenerando-a-malha-de-navegação)).

`Things/Boat` percorre `Routes/BoatRoute` (uma curva fechada fora do limite da ilha) a 2 m/s, calculando posição e
balanço apenas a partir da distância percorrida na rota em metros. O barco não tem colisão; desativar seu filho
`Sailing` permite que código externo (como um esquema de rede) conduza seu progresso diretamente.

**Interaction Yard** (`shared/world/levels/interact_yard/interact_yard.tscn`), acessível pelo `YardPad` do Vale Verde e
retornando por `HomePad` para `from_yard`, é um pátio de calibração com 8 estações demonstrando configurações de
`Interactable`: sobreposição com mesma prioridade, sobrescrita por prioridade, alcances aninhados, `approach_point`
personalizado para clique, oclusão por parede, estados desativado e inacessível, sobreposição tripla e `proximity_area`
unilateral.

Todos os três níveis compartilham `shared/world/lighting/world_environment_vibrant.tres`, com nós `Sun` por nível
vinculados via `WorldLighting` à aba **Configurações (F10) → Imagem** (veja
[Configurações: Imagem](../settings.md#imagem)). O
prefab da plataforma de teletransporte não tem colisão para que as malhas de navegação abaixo dele permaneçam contínuas.

## Adicionando um nível

1. Crie uma cena com raiz `Node3D` contendo iluminação, uma `NavigationRegion3D` com colisores de chão transitável e
   obstáculos na camada 1 e um `SpawnPoint` no chão com `spawn_name = &"default"`. Coloque eventuais muros perimetrais
   invisíveis na camada de física 4 (`bounds`).
2. Selecione `NavigationRegion3D` no painel **Scene** (Cena), atribua uma nova `NavigationMesh` única e configure-a
   conforme o projeto (**Geometry → Parsed Geometry Type** = `Static Colliders`, **Geometry → Collision Mask** = camada
   1 mais camada 4 se usar limites, **Cells → Cell Height** = `0.025 m`, **Cells → Cell Size** = `0.25 m`,
   **Agents → Radius** = `0.5 m`, **Agents → Height** = `1.8 m`, **Agents → Max Climb** = `0.3 m`,
   **Agents → Max Slope** = `40°`, **Filters → Walkable Low Height Spans** = **On**). Clique em
   **Bake NavigationMesh** (Gerar NavigationMesh) na **barra de ferramentas da viewport 3D** e salve (se copiar uma
   `NavigationMesh` da demo, clique em **Make Unique** (Tornar Único) primeiro e confira altura e filtros). Veja
   [Camadas de física e navegação](world-and-navigation.md#camadas-de-física-e-navegação).
3. Conecte o nível com `teleport_pad.tscn` (ou um `LevelPortal` próprio) definindo `target_level` e `target_spawn`, e
   posicione pontos de surgimento de retorno fora da área de gatilho de cada portal.
4. Adicione todo título de portal e `PointOfInterest` a `l10n/ui/*.po`: `tests/localization_checks.gd` percorre todos os
   níveis alcançáveis por portais a partir do nível inicial e aponta traduções ausentes (níveis alcançados apenas por
   `change_level()` chamado em código não são percorridos automaticamente).

---

*Esta página corresponde ao Iso & Orbit 2.0.1.*

<!-- translation of addons/iso_orbit/levels/README.md @ d415bdfa2e10 -->
# Levels (Níveis)

[← Índice da documentação (repositório da demo)](../../../docs/pt_BR/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · **Português (Brasil)** · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Esta é uma tradução do [original em inglês](README.md). Onde houver diferenças, a versão em inglês é a correta.

Transições persistentes de nível atrás de uma tela de carregamento enquanto o personagem do jogador, a câmera e a UI
permanecem ativos: um host de nível que carrega o próximo nível de forma assíncrona, troca cenas e informa cada fase por
sinais; portais com confirmação opcional; pontos de surgimento cientes de colisão; hospedagem de múltiplos níveis em
servidor com mundos isolados; e uma tela de carregamento com captura desfocada do último quadro, título do nível, barra
de progresso monotônica e dicas.

Parte do Iso & Orbit. Testado no Godot 4.7.2 e 4.8. Licença MIT (veja `LICENSE`).

## Conteúdo

| Arquivo | Classe | Responsabilidade |
|---|---|---|
| `level_host.gd` | `LevelHost` (`Node3D`) | Mantém o nível ativo; `change_level(path, spawn_name, title, held)` carrega de forma assíncrona, troca cenas e emite sinais de ciclo de vida; trocas retidas pausam em `level_built` até `release_change()`, e `cancel_change()` aborta em qualquer etapa; encaminha sobreposições de portais (inclusive adicionados dinamicamente) como `portal_entered` e `portal_exited` |
| `level_set.gd` | `LevelSet` (`Node`) | Hospeda vários níveis simultaneamente, cada um em um mundo de física e navegação isolado (`SubViewport`), para servidores cujos jogadores ocupam níveis diferentes: carregamento em segundo plano, remoção, sinais de ciclo de vida, transferências pré-posicionadas (`move_into()`) e busca de nível a partir de um nó |
| `level_portal.gd` | `LevelPortal` (`Area3D`) | Gatilho de saída de nível: detecta viajantes, viaja via `travel()` ou imediatamente quando `auto_travel` é `true`, exibe `title` em uma placa opcional e expõe `has_body()` e `is_traveller()` |
| `spawn_point.gd` | `SpawnPoint` (`Marker3D`) | Ponto de chegada nomeado orientado ao longo do eixo −Z do marcador; `find_free_place()` e `find_free_place_around()` posicionam vários personagens separados por `spacing` fora de corpos sobrepostos e áreas em monitoramento (`keep_out_of_areas`) |
| `loading_screen.gd`, `loading_screen.tscn`, `loading_background.gdshader`, `loading_screen_theme.tres` | `LoadingScreen` (`CanvasLayer`) | Sobreposição de transição: captura desfocada, escurecida e com leve zoom do último quadro, título do nível, barra de progresso não regressiva e dicas; bloqueia a entrada de jogo enquanto visível, exceto para controles registrados via `let_input_through()` |

Independente — não requer nenhum outro addon. `LevelHost` não depende de personagens, câmeras ou UI; sua cena principal
os conecta por meio dos seus sinais.

## Configuração

1. Copie esta pasta para `res://addons/iso_orbit/levels/`.
2. Na sua cena principal persistente, adicione um `Node3D` com `level_host.gd` e instancie o nível inicial como filho
   dele. O host usa `initial_level` se atribuído no **Inspector** (Inspetor), ou seu primeiro filho `Node3D` caso
   contrário. Se o host tiver outros filhos `Node3D` (como marcadores ou luzes), atribua `initial_level` explicitamente
   para evitar aviso. Coloque o personagem, a câmera e a UI ao lado de `LevelHost`, nunca dentro de uma cena de nível.
3. Instancie `loading_screen.tscn` na cena principal e atribua-a a `LevelHost.loading_screen` no **Inspector**
   (Inspetor) (ou deixe vazio para trocar níveis sem tela de carregamento).
4. Em cada cena de nível, adicione um `Marker3D` com `spawn_point.gd` no chão e defina `spawn_name` como `default`, além
   de pontos de surgimento nomeados adicionais para chegadas por portais.
5. Para cada portal, adicione uma `Area3D` com `level_portal.gd` e uma `CollisionShape3D`. Garanta que sua
   `collision_mask` inclua a camada de colisão do personagem e defina `target_level` (caminho do arquivo de cena),
   `target_spawn` e `title` no **Inspector** (Inspetor). Adicione o corpo do personagem ao grupo `player` (ou altere
   `traveller_group` para corresponder).
6. Conecte os sinais de `LevelHost` no script da sua cena principal:
   - `level_change_started`: oculte elementos que não devem aparecer na captura de carregamento (como avisos de ação ou
     marcadores de depuração) e desative a entrada de jogo;
   - `level_loaded(level, spawn)`: mova o personagem para `spawn` (use `GroundCharacter.teleport()` para evitar arrasto
     de interpolação) e oriente a câmera;
   - `level_change_finished`: restaure a entrada de jogo;
   - `level_change_failed(path, error)`: restaure a entrada de jogo e a UI oculta; o nível atual permanece ativo. Em
     caso de falha, apenas este sinal dispara — nunca `level_change_finished`;
   - `level_change_cancelled(path)` (se você chamar `cancel_change()`): trate como falha;
   - `portal_entered(portal)` e `portal_exited(portal)`: exiba e oculte seu aviso de ação de viagem, chamando
     `portal.travel()` na confirmação.

`LevelHost` não emite sinais para o nível inicial; inicialize-o no `_ready()` da cena principal usando
`get_current_level()` e `find_spawn_point()`.

### Transições, cancelamento e comportamento de pausa

Por padrão, portais aguardam confirmação: o jogo exibe um aviso de ação e chama `portal.travel()`. Quando `auto_travel`
é `true`, o portal dispara assim que um viajante válido entra (útil para passagens ou bordas de mapa). As transições
começam de forma adiada logo após a solicitação para que portais possam disparar com segurança em retornos de
sobreposição de física.

Durante uma transição padrão, `LevelHost` pausa a árvore de cena para carregamento e troca de cena, aguarda pausado até
o mapa de navegação incorporar o novo nível, despausa e renderiza alguns quadros atrás da tela de carregamento para os
shaders compilarem fora de vista antes de a tela esmaecer. Ajustes principais: `min_loading_time` (duração mínima de
0,6 s na tela), `warmup_frames` (3 quadros renderizados atrás da tela) e `navigation_timeout` (espera máxima de 2 s
para o mapa de navegação ficar pronto). Consulte transições ativas com `is_changing()`.

`change_level()` retorna `ERR_BUSY` se uma transição ou saída da árvore do host já estiver em andamento, ou
`ERR_FILE_NOT_FOUND` / `ERR_INVALID_PARAMETER` para um caminho de cena inválido. Falhas assíncronas mantêm o nível
atual, emitem `level_change_failed` e permitem que solicitações seguintes recarreguem a cena do zero. `LevelHost`
libera apenas a pausa que detém — abra qualquer janela modal que pause o jogo somente após `level_change_finished`.
Todas as animações e esperas da tela usam tempo real, independentemente de `Engine.time_scale`.

Uma solicitação aceita enquanto `LevelHost` está fora da árvore de cena aguarda até o host entrar (ou reentrar) na
árvore e inicia após a inicialização. Sair da árvore novamente cancela a retomada enfileirada, e liberar um host em
espera recolhe seu carregamento pendente. Depois que uma solicitação termina, um host retido fica pronto imediatamente
para a próxima transição.

`LevelHost` avança sua máquina de estados em `SceneTree.process_frame` sem corrotinas. Dois sinais adicionais cercam a
troca de cena: `level_built(level)` dispara assim que o novo nível é instanciado (antes de entrar na árvore) e
`level_leaving(level)` dispara logo antes de o nível antigo sair. Passar `held = true` para
`change_level(path, spawn_name, title, true)` pausa a transição em `level_built` até `release_change()` ser chamado
(usado em partidas em rede enquanto se aguarda o servidor terminar de sincronizar o nível). Chamar `cancel_change()`
aborta em qualquer etapa e emite `level_change_cancelled(path)`: antes de `level_leaving`, o nível antigo permanece e o
recém-construído é liberado; após `level_leaving`, o novo nível permanece e as esperas restantes terminam
imediatamente; cancelamento pedido no meio da troca dispara logo após `level_loaded`. Em todos os casos, a pausa do
host termina, a tela de carregamento fecha e uma nova transição pode começar diretamente no tratador do sinal. Quando
nenhuma transição (ou nenhuma transição retida) está ativa, `cancel_change()` e `release_change()` retornam
`ERR_DOES_NOT_EXIST`.

### Servidores com vários mundos, posicionamento de surgimento e casos extremos

Para jogos em rede, defina `pause_game` como `false` para que a jogabilidade continue atrás da tela de carregamento
para outros jogadores, e defina `portals_change_level` como `false` para que portais emitam
`portal_travel_requested(portal)` em vez de trocar localmente (permitindo ao cliente solicitar ao servidor).

No servidor, `LevelSet` hospeda cada nível em seu próprio mundo isolado: `initial_level` entra imediatamente,
`add_level(path)` carrega níveis adicionais de forma assíncrona (emitindo `level_made` antes de o nível entrar em seu
mundo para que o servidor possa registrá-lo e depois `level_added`), `remove_level()` remove um nível e seu conteúdo
após `level_leaving`, e `move_into(node, level, at)` transfere um corpo para outro nível na transformação `at` antes de
entrar no mundo alvo. Níveis são comparados pelo arquivo canônico de cena independentemente da sintaxe do caminho
(`LevelSet.file_of()` normaliza caminhos `uid://` e `..`).

`SpawnPoint.find_free_place(body)` encontra o ponto desobstruído mais próximo para um personagem que chega. Chegadas
pendentes reservam suas formas de colisão habilitadas até o próximo tick de física em todos os pontos de surgimento do
mesmo mundo, evitando que chegadas simultâneas se sobreponham a corpos maiores. Para um corpo que irá girar ao chegar,
`find_free_place_with_basis(body, body_basis, ignored = [])` testa e reserva sua futura base global (incluindo escala)
sem modificar o corpo; a consulta padrão usa sua base atual (orientação global anexada incluindo qualquer pai girado, ou
base local se ainda não estiver na árvore). Quando `keep_out_of_areas` é `true` (padrão), locais que sobrepõem áreas em
monitoramento cuja máscara combina com a camada do corpo — como portais, zonas de interação ou zonas de descoberta — são
rejeitados. `SpawnPoint.find_free_place_around(near, origin, body, body_basis)` executa a mesma busca ao redor de
qualquer transformação no mundo de `near` usando reservas compartilhadas, retornando `NAN` se não houver lugar livre
para que o chamador decida como lidar com aglomeração.

`LevelPortal.has_body(body)` verifica a sobreposição de forma ao vivo na transformação atual, funcionando até no mesmo
quadro em que um personagem se move e retornando `false` imediatamente assim que o corpo passa para outro nível. As
inscrições de portais acompanham o nível ativo: um portal trocado de pai reporta apenas ao novo host, e um portal
ocupado que sai do nível dispensa seu aviso de ação de viagem.

Liberar um `LevelHost` ou `LevelSet` enquanto uma carga em segundo plano está ativa (inclusive ao encerrar) aguarda o
término da carga para que threads em segundo plano não deixem erros na saída. Quando um host sai da árvore, ele cancela
a transição ativa, libera sua pausa, desconecta esperas de navegação inacabadas e libera sua tela de carregamento e
captura de entrada. O cancelamento atinge a instância de tela efetivamente aberta, preserva operações mais novas na
tela, chama o `close()` público de uma tela personalizada sem esperar um `open()` antigo e evita despachar fechamentos
duplicados. Se uma tela de carregamento opcional for liberada no meio da transição, o host sobrevivente conclui a
transição sem ela.

### Personalização da tela de carregamento

`LoadingScreen.open(title)` e `close()` iniciam de forma assíncrona e retornam imediatamente. `LevelHost` acompanha o
progresso via `is_covering()` (sinal `covered`) e `is_open()` (sinal `gone`); subclasses personalizadas que
sobrescrevam `open()` ou `close()` devem preservar esse contrato. A tela captura a viewport dois quadros após `open()`.
Abri-la novamente enquanto já visível ou esmaecendo mantém a captura existente e volta a aparecer suavemente a partir do
alfa atual.

Para sobreposições que precisam permanecer interativas durante o carregamento (como um painel de conexão perdida), chame
`let_input_through(control)` para que eventos de mouse sobre `control` e eventos que não sejam de mouse enquanto o foco
estiver em `control` cheguem à UI (note que esses eventos também passam por `_input()` nos nós anteriores na árvore;
tudo o que a UI não tratar é consumido pelos tratadores de atalho e entrada não tratada da tela). Chame
`stop_letting_through(control)` para encerrar o encaminhamento.

O estilo visual fica em `loading_screen_theme.tres` (variações de tipo de tema `LoadingTitle`, `LoadingBar` e
`LoadingTip`). Atribua outro tema à raiz da tela, ou copie `loading_screen.tscn` para montar seu próprio layout — o
script espera um nó `Root` e nós de nome único `Background`, `Title`, `Bar` e `Tip`. Adicione strings a `tips` para
exibir dicas de carregamento; cada dica é traduzida e opcionalmente passada por `tip_format` (por exemplo,
`InputNames.format` de `ui_screens` transforma `{sprint}` na tecla vinculada no momento).

## Exemplo, verificações e escopo

Com `LevelHost` conectado à sua cena principal, inicie uma transição local com:

```gdscript
var error := host.change_level("res://levels/island.tscn", &"dock", "Island")
if error != OK:
	print("Level change did not start: ", error_string(error))
```

Trate `level_change_failed` para erros que ocorrem de forma assíncrona depois que `change_level()` retorna `OK`.

No repositório da demo, execute `tests/run_checks.gd -- level_checks` usando o comando em `docs/pt_BR/testing.md`. Essa
suíte verifica caminhos de carga e falha, portais, posicionamento de surgimento, mundos isolados, cancelamento e
reentrada na árvore, propriedade da tela de carregamento e posicionamento na cena principal.

Toda raiz de nível deve ser um `Node3D`. `LevelHost` gerencia um nível ativo por vez; `LevelSet` fornece mundos
isolados, mas não replica objetos nem cria jogadores. `find_free_place()` percorre uma grade finita ao redor do
marcador e registra aviso se nenhum local couber, portanto deixe chão aberto suficiente ao redor dos pontos de
surgimento para o número esperado de jogadores. `LoadingScreen` captura a viewport em que vive — coloque-a na viewport
visível do jogador, nunca dentro de um mundo exclusivo do servidor.

> **Nota sobre o Godot 4.7:** carregar em segundo plano um nível que carregue uma inclusão de shader (ou outro recurso)
> pela primeira vez dentro da thread de carregamento vaza um objeto ao encerrar (`godotengine/godot#120661`).
> Pré-carregue inclusões de shader compartilhadas na inicialização em um autoload. A demo faz isso para suas inclusões
> de shader de mundo, e `tests/run_checks.gd -- level_load_leak` verifica cada nível em um processo dedicado quanto a
> vazamentos na saída.

## Documentação

No repositório da demo: `docs/pt_BR/systems/levels.md` e `docs/pt_BR/integration.md`.

---

*Esta página corresponde ao Iso & Orbit 2.0.0.*

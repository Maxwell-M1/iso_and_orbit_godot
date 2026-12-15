<!-- translation of addons/iso_orbit/debug_panels/README.md @ d726acc04c1d -->
# Painéis de depuração

[← Índice da documentação (repositório da demo)](../../../docs/pt_BR/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · **Português (Brasil)** · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Esta é uma tradução do [original em inglês](README.md). Onde houver diferenças, a versão em inglês é a correta.

Painéis sobre o jogo que mostram o que um nó, a engine ou o seu código informa, descritos em recursos: seções de
linhas, etiquetas coloridas, barras, gráficos, tabelas e as últimas linhas de um registro. Um layout é um arquivo
`.tres` editado no **Inspector** (Inspetor), com pré-visualização ao vivo; cada valor indica onde está nos dados, de
modo que o mesmo layout mostra qualquer origem com dados do mesmo formato. Os painéis mantêm o tamanho enquanto seus
valores mudam, não custam nada entre uma atualização e outra e mantêm o tamanho do texto na tela qualquer que seja a
escala da interface.

Parte do Iso & Orbit. Testado no Godot 4.7.2 e 4.8. Licença MIT (veja `LICENSE`).

## Conteúdo

| Arquivo | Classe | Responsabilidade |
|---|---|---|
| `debug_panel.gd` | `DebugPanel` (`Control`) | Lê seus dados a cada `refresh_seconds` de um nó (`source_node`, opcionalmente `source_method`), da engine ou de `set_data()` e desenha seu `layout` com seu `style`; `toggle_action`, `preview()`, `get_missing_paths()` |
| `debug_panel_layout.gd` | `DebugPanelLayout` (`Resource`) | Os widgets de um painel, de cima para baixo; qualquer número de painéis pode compartilhar o mesmo layout |
| `debug_panel_widget.gd` | `DebugPanelWidget` (`Resource`) | Base dos widgets; seu `path` indica a parte dos dados que pertence ao widget |
| `debug_panel_section.gd`, `debug_panel_row.gd` | `DebugPanelSection`, `DebugPanelRow` (`Resource`) | Linhas sob um título, cada uma com um rótulo e células, alinhadas em colunas |
| `debug_panel_cell.gd` | `DebugPanelCell` (`Resource`) | Base das células: o caminho `path` nos dados, a avaliação `judge` (`HIGH_IS_BAD`, `LOW_IS_BAD`) com os limiares `warn_at` e `bad_at`, `negative_unknown` |
| `debug_panel_value.gd` | `DebugPanelValue` (`Resource`) | Um valor como texto: `format`, `scale`, `unit`, um espaço de largura fixa (`sample`, `clip`) e cores `colors` para textos exatos |
| `debug_panel_bar.gd` | `DebugPanelBar` (`Resource`) | Um número como uma barra de comprimento fixo `length`, de `min_value` a `max_value` |
| `debug_panel_chips.gd` | `DebugPanelChips` (`Resource`) | Valores em etiquetas coloridas lado a lado, para estados e nomes |
| `debug_panel_graph.gd` | `DebugPanelGraph` (`Resource`) | Um número ao longo das suas últimas `samples` atualizações, com seus limites de avaliação traçados de lado a lado |
| `debug_panel_table.gd`, `debug_panel_column.gd` | `DebugPanelTable`, `DebugPanelColumn` (`Resource`) | Uma linha para cada elemento de um array, por exemplo uma por jogador, até `max_rows` |
| `debug_panel_log.gd` | `DebugPanelLog` (`Resource`) | As últimas `lines` linhas de uma lista de textos, a mais recente embaixo, cortadas na largura `length` |
| `debug_panel_style.gd`, `default_style.tres` | `DebugPanelStyle` (`Resource`) | Tamanho do texto (`size`: Tiny, Small, Medium, Large, em pixels da tela), fonte, tamanhos finos e sem fundo, cores; o estilo compartilhado de todos os painéis sem estilo próprio |
| `debug_panel_dock.gd` | `DebugPanelDock` (`Container`) | Posiciona seus painéis nos cantos que eles indicam (`DebugPanel.dock_corner`) sem que um cubra o outro |
| `layouts/frame_time.tres` | — | Um layout pronto: quadros por segundo e tempo de quadro, avaliados, para um painel cuja `source` é a engine |
| `editor/` | — | O plugin do editor: uma pré-visualização do layout no topo do seu **Inspector** (Inspetor), e as pré-visualizações dos painéis da cena editada, redesenhadas após cada edição, desfazer e refazer |

Independente — não requer nenhum outro addon. Um módulo expõe seu estado como dados (os pacotes do Iso & Orbit
oferecem `get_debug_facts()` e `get_debug_log()`), e um painel o lê por caminhos: nenhum módulo depende deste pacote.

## Configuração

1. Copie esta pasta para `res://addons/iso_orbit/debug_panels/`. Ative **Iso & Orbit – Debug panels** em
   **Project → Project Settings → Plugins** (Projeto → Configurações do Projeto → Plugins) para ter as
   pré-visualizações no editor; no jogo, os painéis funcionam sem ele.
2. Crie um recurso `DebugPanelLayout` e adicione widgets em `widgets`: uma `DebugPanelSection` com linhas de células
   `DebugPanelValue` e `DebugPanelBar`, `DebugPanelChips`, um `DebugPanelGraph`, uma `DebugPanelTable` com colunas ou
   um `DebugPanelLog`. Dê a cada célula o caminho `path` do seu valor e uma amostra `sample` tão larga quanto o seu
   valor mais largo. A pré-visualização no topo do **Inspector** (Inspetor) mostra o layout com essas amostras
   enquanto você o edita.
3. Adicione um `DebugPanel` sob um `CanvasLayer` e defina seu `layout` e de onde vêm seus dados:
   - `source` `NODE`: `source_node`, e `source_method` para chamar um método dele que retorne os dados (geralmente um
     dicionário); sem método, as células leem as propriedades do nó.
   - `source` `ENGINE`: `fps`, `frame_ms`, `frame_ms_max`, `process_ms`, `physics_ms`, `draw_calls`, `primitives`,
     `objects_drawn`, `objects`, `nodes`, `orphan_nodes`, `memory_mib` e `video_mib` (`layouts/frame_time.tres` lê os
     dois primeiros).
   - `source` `CODE`: chame `set_data()` com qualquer valor que os caminhos leiam.
4. Coloque os painéis de um jogo em um `DebugPanelDock` esticado sobre a tela inteira (a predefinição de âncoras
   **Full Rect** (Preencher Retângulo)) em um `CanvasLayer` acima do jogo e escolha o `dock_corner` de cada painel. Um
   painel avulso pode, em vez disso, ser ancorado a um canto, com a direção de crescimento para longe dele.
5. Opcionalmente, dê aos painéis uma `toggle_action` do **Input Map** (Mapa de Entrada); vários painéis podem
   compartilhar a mesma.

## Caminhos nos dados

Um caminho une com `/` chaves de dicionários, índices de arrays e propriedades de objetos, por exemplo
`slots/0/round_trip_ms`; um índice negativo conta a partir do fim, e uma parte que termina em `()` chama esse método
sem argumentos. O `path` de um widget é onde começa a sua própria parte dos dados, então um painel que mostra um nó
pode dar a uma seção `get_debug_facts()` e a um registro `get_debug_log()`: cada método é chamado uma vez por
atualização, não importa quantos widgets o citem. Um valor que não está nos dados aparece como `?`
(`DebugPanelCell.UNKNOWN_TEXT`), assim como um número negativo em uma célula com `negative_unknown`, como em dados que
dão -1 para "ainda não medido". `get_missing_paths()` lista os caminhos que no momento não encontram nada nos dados,
para conferir um layout com a sua origem.

## Tamanhos, cores e o dock

- Os tamanhos de texto são pixels da tela: nem a escala da interface nem o tamanho da janela os alteram. O estilo
  compartilhado (`default_style.tres`) tem um único `size` para todos os painéis sem estilo próprio, de modo que uma
  janela de configurações redimensiona todos de uma vez: Tiny 14 px, Small 15 px, Medium 19 px (legível em um vídeo
  gravado), Large 24 px (`tiny_px` e os demais). Cada tamanho mostra texto normal sobre o fundo do painel;
  `thin_sizes` e `bare_sizes` deixam um tamanho fino, ou sem fundo, com uma sombra sob o texto no lugar do fundo.
- Sem `font`, o estilo usa a primeira fonte monoespaçada encontrada no computador (`SYSTEM_FONTS`), para que os
  dígitos não mudem de lugar. Um valor avaliado recebe `good_color`, `warn_color` ou `bad_color`; um texto exato
  listado nas `colors` do valor tem prioridade.
- `DebugPanelDock` posiciona os painéis de um canto em colunas a partir dele, para baixo a partir de um canto superior
  e para cima a partir de um inferior; os dois cantos de um lado compartilham suas colunas, e um painel vai para a
  primeira coluna com espaço para ele. Painéis ocultos não ocupam espaço. Quando o espaço acaba, nenhum painel sai do
  dock: uma coluna que cruzaria a borda oposta fica nessa borda, por cima das colunas anteriores. `margin` e `gap`
  definem os espaçamentos. O dock deixa o mouse passar.

## Desempenho e comportamento

- Um painel lê seus dados a cada `refresh_seconds` (0,25 s por padrão, em tempo real, também com o jogo pausado) e só
  se redesenha quando um texto ou uma cor muda. Um painel oculto não lê nada.
- Cada valor tem um espaço de largura fixa, então o painel mantém o tamanho enquanto seus valores mudam; um valor mais
  largo que seu espaço alarga o painel até que ele seja ocultado. Uma tabela mantém a altura do maior número de linhas
  que já mostrou, e um registro tem sempre `lines` linhas de altura.
- Rótulos, títulos e valores são mostrados como recebidos: o painel não traduz nada. Uma origem que mostra texto
  traduzido o traduz por conta própria.
- Um painel deixa o mouse passar, então nunca rouba um clique do jogo.

## Verificações e escopo

No repositório da demo, execute `tests/run_checks.gd -- debug_panels` (comando em `docs/pt_BR/testing.md`). É assim
que a demo mostra a taxa de quadros, o estado do personagem, os objetos interativos, a dica de controles e, em um jogo
em rede, os painéis do jogador e do servidor (`gdscript/demo/*_layout.tres`, `gdscript/network/net_*_layout.tres`).

---

*Esta página corresponde ao Iso & Orbit 2.0.0.*

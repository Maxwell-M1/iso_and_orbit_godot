<!-- translation of docs/en/systems/ui.md @ 080f061aae8d -->
# Interface (UI)

[← Índice da documentação](../index.md)

> Esta é uma tradução do [original em inglês](../../en/systems/ui.md). Onde houver diferenças, a versão em inglês é a
> correta.

Pilha de janelas com suporte a pausa (`UiRoot` / `UiScreen`), sistema e janela de configurações da demo, widgets do HUD,
variações de tema e localização dinâmica com substituição ao vivo de nomes de teclas.

## Janelas: UiRoot e UiScreen

`UiRoot` (`CanvasLayer`, `addons/iso_orbit/ui_screens/ui_root.gd`; instanciado na demo como `gdscript/ui/ui_root.tscn`)
gerencia janelas sobrepostas como uma pilha:

- `open(scene)` empilha uma janela, `close_top()` fecha a janela do topo e `toggle(scene)` fecha essa janela (e qualquer
  outra acima dela) se estiver aberta, ou a abre caso contrário. Esc (`ui_cancel`) fecha a janela do topo; F10
  (`toggle_settings`) alterna `settings_screen`.
- Enquanto alguma janela estiver aberta e `pause_game` for `true`, `UiRoot` pausa a árvore de cena e mostra o cursor do
  mouse. Ele só pausa um jogo em execução e só libera uma pausa que ele próprio iniciou: se algo mais já pausou o jogo
  quando uma janela abriu, esse dono mantém o controle da pausa (veja
  [Uma troca de nível](levels.md#uma-troca-de-nível)). `UiRoot` executa em `PROCESS_MODE_ALWAYS` e suas janelas herdam
  esse modo. Quando `pause_game` é `false` (por exemplo, em multijogador), o jogo continua rodando atrás das janelas
  abertas enquanto a estrutura principal desativa os controles do personagem em `screen_opened` / `screen_closed`.
  Nesses mesmos sinais, o jogo do anfitrião e o jogo para um jogador pedem uma pausa à sessão de servidor do próprio
  processo (`NetSession.request_pause()`); ela só vale enquanto nenhum jogador de outro computador estiver no jogo.
- O foco do teclado passa para o `initial_focus` da janela no quadro seguinte à abertura (após o layout finalizar, para
  que um `ScrollContainer` role com precisão). Um tratador de `screen_opened` pode mover o foco para outro ponto dentro
  da janela. Fechar a janela restaura o foco ao `Control` focado anteriormente se ele continuar válido e visível; um
  controle liberado não impede o fechamento da janela nem a retomada do jogo.
- Remover `UiRoot` da árvore libera a pausa que ele detém e cancela tarefas de foco pendentes; reentrar com janelas
  abertas readquire a pausa e reagenda o foco (mesmo dentro do mesmo quadro). Uma pausa iniciada em outro lugar fica com
  seu dono, e fechar uma janela libera a pausa própria da raiz mesmo que `pause_game` tenha mudado nesse meio tempo.
- Sinais: `screen_opened(screen)`, `screen_closed(screen)`. Consultas: `has_open_screens()`, `get_top_screen()`.

Cada cena de janela usa uma raiz que estende `UiScreen` (`Control` em tela cheia). As janelas nunca se liberam
diretamente — elas chamam `request_close()`, emitindo `close_requested` para que `UiRoot` as feche, mantenha a pilha
consistente e restaure o foco e o estado de pausa. Sobrescreva `_screen_opened()` e `_screen_closed()` para reagir às
transições do ciclo de vida. Se `_screen_opened()` chamar `request_close()`, `open()` retorna `null` sem emitir um
`screen_opened` obsoleto.

**Adicionando uma janela:** crie uma cena com raiz `UiScreen` organizada com contêineres e estilizada pelo tema, e
abra-a via `UiRoot.open(scene)`.

## Configurações

### GameSettings

O autoload `Settings` (`gdscript/settings/game_settings.gd`, `class_name GameSettings`) armazena e aplica configurações:

- As chaves são constantes `StringName` (como `GameSettings.LEDGE_GUARD = &"gameplay/ledge_guard"`) para funcionarem em
  blocos `match`. O prefixo antes de `/` é o nome da seção do `ConfigFile`.
- `DEFAULTS` mapeia cada chave ao seu valor padrão e tipo esperado; valores editados manualmente com tipo incompatível
  em `user://settings.cfg` recuam para o padrão.
- API pública: `get_value(key)`, `set_value(key, value)`, `reset_to_defaults()`, `set_scene_defaults(values)` e o sinal
  `changed(key, value)`. `set_scene_defaults()` permite que valores definidos na cena atuem como padrão sempre que não
  houver sobrescrita salva, e **Redefinir tudo** retorna a eles.
- Os valores carregam sob demanda no primeiro acesso (e no máximo em `Settings._ready()`, antes dos nós da cena) a
  partir de `path` (`user://settings.cfg`) e são salvos ao fechar a janela de configurações e ao encerrar o aplicativo.
  Definir `persistent = false` desativa gravações em disco (usado em testes automatizados para nunca alterar
  preferências do jogador).
- Chaves listadas em `_OBSOLETE_KEYS` são removidas automaticamente ao carregar.
- Configurações de motor e renderização são aplicadas diretamente em `_apply_to_engine()` (tela cheia, limite de FPS,
  V-Sync, interpolação de física, escala da interface, idioma, volume principal e as configurações `graphics/*` da
  viewport raiz e do servidor de renderização, cujos padrões são os valores com que o projeto e a viewport começam).
  Propriedades em nível de cena são aplicadas por `gdscript/demo/settings_applier.gd` (herói/câmera/HUD) e
  `gdscript/demo/image_settings_applier.gd` (`DemoImageSettings`: as configurações `image/*` e a parte do nível nas
  configurações gráficas, como sombras do sol e efeitos de ambiente, aplicadas ao nível atual).
- Valores numéricos carregados ou editados na UI são limitados a `GRAPHICS_RANGES` / `IMAGE_RANGES`, e opções de enum
  inválidas recuam para os padrões por meio de `GRAPHICS_CHOICES`.

**Adicionando uma configuração:**

1. Adicione uma constante de chave e uma entrada padrão em `DEFAULTS` em `gdscript/settings/game_settings.gd`.
2. Adicione um controle vinculado em `gdscript/ui/settings/settings_screen.tscn` (o script da janela em si não precisa
   de edições).
3. Aplique a chave em `gdscript/demo/settings_applier.gd` (e registre seu valor inicial de cena em
   `_capture_scene_defaults()`), ou trate-a em `GameSettings._apply_to_engine()` para preferências em nível de motor.
4. Adicione suas strings de UI a `l10n/ui/*.po` (veja [Traduções](#traduções)).

### A janela de configurações

As primeiras abas de `gdscript/ui/settings/settings_screen.tscn` são **Controles**, **Câmera**, **Personagem** e
**Interface**. Em seguida vêm **Exibição**, **Gráficos**, **Imagem** e **Som**. A aba **Rede** só aparece quando o
módulo de rede está presente. **Atualizações** fica sempre na extremidade direita. Veja a lista completa de opções
em [Configurações](../settings.md).

`SettingGroup` agrupa os controles relacionados em uma moldura e usa a primeira linha como título. A moldura
aproveita as margens da página e o espaço entre as linhas.

- Scripts de controle com vínculo automático sincronizam nos dois sentidos com `GameSettings`:
  - `SettingCheckButton`: alternância booleana.
  - `SettingOptionButton`: enum inteiro mapeado pelo ID de item no **Inspector** (Inspetor) de cada opção (permitindo
    reordenar itens).
  - `SettingSlider`: intervalo numérico com `value_label` formatado (`value_format`), `zero_text` opcional (como
    "imediato") e `apply_on_release` para controles deslizantes que redimensionam o layout. Seus limites e passo são
    suas propriedades de `Range`.
  - `SettingLanguageButton`: seletor de idioma da interface preenchido pelas traduções carregadas.
  - `SettingFramingButton`: seletor do perfil da câmera preenchido pelos recursos `OrbitCameraFraming` em
    `GameSettings.CAMERA_FRAMING_FOLDER` (`gdscript/player/framing/`).
- Controles dependentes escurecem e ficam desabilitados automaticamente quando o recurso pai está desligado
  (`_update_dependent_rows()`, `_update_render_controls()` e `GameSettings.supports_render_setting()`): redução no recuo
  sem **Lateral**, altura do pulo sem pulo, subopções de corrida rápida (sprint) sem corrida rápida, duração do fôlego
  sem cansaço, tempos de acompanhamento e alvos de pitch/altura da câmera sem suas chaves, passos enquanto flutua,
  subopções de Brilho/névoa/sombras/SSAO/névoa volumétrica quando desativadas, TAA sob FSR 2.2, nitidez do FSR sob
  Bilinear e efeitos não suportados pelo renderizador.
- `DemoUiRoot` preserva a aba ativa e o deslocamento de rolagem de cada aba entre aberturas (`get_view_state()` /
  `restore_view_state()`), focando a primeira linha visível sem saltar a posição de rolagem. **Gráficos** e **Imagem**
  ocultam o fundo escuro para que mudanças visuais ao vivo fiquem nítidas.
- Cada página fica dentro de um `ScrollContainer` (`TabContainer` `custom_minimum_size.y = 440`) para que abas longas
  (**Câmera**, **Personagem**) rolem dentro da tela em escala 100%.
- **Redefinir tudo** chama `reset_to_defaults()`. Fechar a janela grava `user://settings.cfg`.
- A dica de V-Sync insere dinamicamente a taxa de atualização do monitor.

### Escala da interface

**Configurações (F10) → Interface → Escala da interface** define o `content_scale_factor` da janela raiz. Combinado com
`display/window/stretch/mode = "canvas_items"`, isso escala toda a UI 2D sem alterar a renderização 3D
(`100%` é o tamanho original, `50%` é metade). Arrastar o controle deslizante com o mouse aplica ao soltar
(`apply_on_release`) para que o controle nunca deslize sob o ponteiro; alterações pelo teclado e pela roda do mouse
aplicam-se imediatamente.

## HUD

| Nó em `gdscript/main.tscn` | Script | O que mostra |
|---|---|---|
| `Hud` | — (`CanvasLayer`) | A interface sobre o jogo, em fileiras fixas na parte inferior: de baixo para cima, a barra de fôlego, o aviso de ação e as legendas. Cada fileira mantém seu lugar, estejam as outras visíveis ou não, então nada se move quando o aviso de ação aparece ou some |
| `DebugPanels/Dock` | `DebugPanelDock` (`Container`) | Os painéis de depuração da demo, separados nos cantos da tela: `Controls` (a dica de controles, no canto superior esquerdo), `FpsCounter` (quadros por segundo e tempo de quadro, no canto superior direito, atualiza mesmo pausado), `CharacterState` (`GroundCharacter.get_debug_facts()` e `get_debug_log()`) e `InteractablesState` abaixo dele, ambos ocultos por padrão; um jogo em rede adiciona seus painéis no canto inferior direito. Fica em uma camada própria abaixo de `Hud` (`layer = 0`), para que os painéis permaneçam na tela enquanto `Hud` se oculta durante uma troca de nível. A área dos painéis termina acima da fileira das legendas, e uma legenda com mais de uma linha é desenhada sobre os painéis |
| `Hud/DiscoveryToast` | `DiscoveryToast` (`Label`) | Exibe "Descoberto: …" por `show_time` (3,5 s) ao entrar pela primeira vez em um `PointOfInterest`. Descobre lugares pelo grupo `points_of_interest` (incluindo níveis carregados dinamicamente quando `watch_added_places` é `true`), limitado ao próprio mundo 3D (`own_world_only = true` mantém silenciosos níveis co-hospedados no servidor); chame `show_discovery(title)` manualmente se necessário |
| `Hud/StaminaBar` | `StaminaBar` (`ProgressBar`) | Aparece quando o fôlego cai abaixo do máximo, alterna para a variação de tema `StaminaBarExhausted` enquanto exausto e esmaece em 0,6 s após encher novamente |
| `Hud/Subtitles` | `SubtitleDisplay` (`PanelContainer`, `gdscript/ui/subtitle_display.gd`) | Linha de fala cronometrada na parte inferior central (`display_time = 5 s`) com nome traduzido de quem fala (`%s: %s`), em uma fileira fixa acima do aviso de ação; uma linha mais longa cresce para cima a partir da mesma borda inferior. `main.gd` conecta sinais `speech_requested` dos personagens do nível a `show_line()` e limpa nas trocas de nível |
| `Hud/ActionPrompt` | `ActionPrompt` (`Control`, `gdscript/ui/action_prompt.gd`) | Aviso de ação único ativo acima da barra de fôlego exibindo o emblema da tecla `interact` e o texto traduzido (como "Teletransporte: <lugar>" ou "Puxar a alavanca"). Pressionar E (mesmo com modificadores segurados) ou fazer clique com BEM confirma apenas essa fonte (`confirmed(source)`). Nunca toma foco do teclado para que Space (Espaço) continue pulando |

`LoadingScreen` (`gdscript/main.tscn`, de `addons/iso_orbit/levels/`) é separada de `Hud` e cobre toda a viewport
durante transições de nível (veja [A tela de carregamento](levels.md#a-tela-de-carregamento)). `Hud` oculta-se
brevemente enquanto `LoadingScreen` captura o quadro de fundo e retorna atrás dela.

`Controls` exibe os dados de `ControlsHint` (`DemoControlsHint`, `gdscript/demo/controls_hint.gd`): uma linha traduzida
para cada controle em suas `lines` (recursos `DemoHintLine`), com as teclas vinculadas no momento (veja
[Nomes de teclas nos textos](#nomes-de-teclas-nos-textos)), e abaixo delas a velocidade real
(`GroundCharacter.get_move_speed()`), com a distância restante do caminho via `NavigationMover.get_distance_left()` em
corridas de clicar para mover. `settings_applier.gd` desliga as linhas de recursos desativados (`set_line_shown()`); uma
linha desligada deixa um espaço vazio, de modo que o painel mantém seu tamanho.

Alterne a dica de controles, o contador de FPS, a linha do caminho e o monitor de estado do personagem em
**Configurações (F10) → Interface**.

## Tema

`shared/ui/ui_theme.tres` (`gui/theme/custom`) estiliza todas as janelas e elementos do HUD da demo via
`theme_type_variation`: `WindowPanel`, `WindowLayout`, `TabPage`, `SettingsList`, `HintLabel`, `FpsCounter`,
`DiscoveryToast`, `StaminaBar`, `StaminaBarExhausted`, `KeyBadge`, `TravelButton`, `SubtitlePanel` e `SubtitleText`.
`LoadingScreen` inclui seu próprio `loading_screen_theme.tres` autocontido em `addons/iso_orbit/levels/` para
renderizar de forma consistente em qualquer projeto.

## Traduções

Cenas e scripts são escritos em inglês. As traduções são arquivos gettext `.po` em `l10n/ui/<locale>.po`, registrados em
**Project → Project Settings → Localization → Translations** (Projeto → Configurações do Projeto → Localização →
Traduções) (`internationalization/locale/translations`). Alternar **Configurações (F10) → Interface → Idioma**
(`interface/language`, inglês por padrão) chama `TranslationServer.set_locale()` e atualiza a UI imediatamente sem
reiniciar.

Como as strings são traduzidas:

- **Textos definidos na cena:** traduzidos automaticamente pelo Godot (`Label`, `Button`, `CheckButton`, itens de
  `OptionButton`, dicas de ferramenta, títulos de abas, placas `Label3D` de NPCs/portais e títulos de `LoadingScreen`
  via `auto_translate_mode`).
- **Textos montados por script:** usam `tr()` (avisos de descoberta, avisos de ação como `"Teleport to %s"`, unidades
  formatadas de controles deslizantes, dicas de V-Sync e as linhas da dica de controles) e reconstroem em
  `NOTIFICATION_TRANSLATION_CHANGED` com `auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED` para que o Godot não
  traduza duas vezes strings compostas.
- **Nomes de idiomas:** mantidos em sua escrita nativa (`"English"`, `"Русский"` etc.) via `GameSettings.LOCALE_NAMES`
  (com alias `SettingLanguageButton.NATIVE_NAMES`).

`LanguagePrompt` (`CanvasLayer`, `gdscript/ui/language_prompt.tscn`, `gdscript/ui/language_prompt.gd`) é um seletor
reutilizável de idioma de primeira execução que pode ser instanciado em qualquer cena. Com `enabled` e `auto_show`
ativados (padrão, como em `gdscript/main.tscn`), ele abre em `_ready()` quando `interface/language_chosen` é `false`,
pré-foca a localidade do sistema operacional via `LanguagePrompt.detect_system_locale()`, pausa a árvore enquanto
`pause_tree` for `true` e salva a escolha quando `remember_choice` for `true`. Cenas que controlam sua própria
inicialização (`gdscript/boot.tscn`, `gdscript/network/net_launcher.tscn`) desativam `auto_show` e `pause_tree`,
chamam `prompt_if_needed()` e aguardam `completed(locale)` antes de prosseguir (assim o inicializador abre seu diálogo
inicial de DTLS já traduzido).

**Adicionando um novo idioma:**

1. Copie `l10n/ui/ru.po` para `l10n/ui/<locale>.po`, atualize os cabeçalhos `Language` e `Plural-Forms` e traduza cada
   `msgstr` (por exemplo, no Poedit).
2. Registre o arquivo `.po` em **Project → Project Settings → Localization → Translations** (Projeto → Configurações do
   Projeto → Localização → Traduções).
3. Adicione o nome nativo de exibição a `LOCALE_NAMES` em `gdscript/settings/game_settings.gd`.
4. Execute `tests/localization_checks.gd` para detectar strings ausentes, entradas obsoletas ou tokens `{action}`
   quebrados.

**Adicionando uma nova string de UI:** escreva-a em inglês (usando tokens `{action}` para nomes de entrada), adicione
entradas `msgid` / `msgstr` correspondentes em todos os `l10n/ui/*.po` e — se a string existir apenas dentro de uma
chamada `tr()` no código — registre-a em `SCRIPT_STRINGS` em `tests/localization_checks.gd`.

### Nomes de teclas nos textos

Os modelos nunca fixam teclas físicas no texto; eles incorporam nomes de ações de **Input Map** (Mapa de Entrada) entre
chaves para que os rótulos permaneçam corretos após remapeamento. Por exemplo, `{sprint} — run faster` exibe "Shift —
correr mais rápido", ou "Ctrl — correr mais rápido" se `sprint` estiver vinculado a Ctrl. `InputNames`
(`addons/iso_orbit/ui_screens/`) formata três formas de token:

- `{action}`: primeira tecla ou botão do mouse vinculado a `action`, exibido usando o layout de teclado ativo do jogador
  (W em QWERTY/russo, Z em AZERTY) com modificadores (`Ctrl+S`), ou nomes curtos de mouse ("BEM", "BDM", "BMM",
  "Roda para cima"). Vínculos físicos restritos a um modificador esquerdo/direito incluem o lado (Ctrl+Right Shift);
  vínculos lógicos não. Uma tecla que digita um sinal exibe o sinal ("[", ";"), e uma tecla do teclado numérico exibe
  "Num" com seu sinal ou nome ("Num +", "Num Enter"). Uma ação vinculada apenas a um gamepad nomeia o comando pela sua
  posição ("Bottom action", "Left stick up").
- `{a/b}`: une várias ações com `/` (`{move_left/move_right}` → `"A/D"`). Ações pareadas de roda para cima e roda para
  baixo sem modificadores se condensam em "Roda".
- `{a+b+c+d}`: concatena nomes de uma letra (`{move_forward+move_left+move_back+move_right}` → `"WASD"`); caso
  contrário, une com `/`.
- Uma ação sem eventos é exibida como "Não atribuído". Uma ação desconhecida permanece como o `{token}` bruto para que
  erros de digitação fiquem visíveis, e o mesmo vale para um token que mistura `/` e `+`.

Nomes de mouse (`InputNames.get_mouse_names()`), nomes de gamepad (`InputNames.get_gamepad_names()`), nomes de teclas do
motor como `"Space"`, `"Unbound"`, `"Left %s"`, `"Right %s"` e `"Num %s"` são localizados via `l10n/ui/*.po` no contexto
de mensagens `input` (`InputNames.CONTEXT`, uma linha `msgctxt "input"` antes do `msgid`), de modo que uma tecla com o
mesmo nome de um texto da interface (Home, Back) nunca é traduzida como esse texto. A demo traduz os nomes que exibe
(por exemplo `"ЛКМ"`, `"Пробел"`, `"Правый Shift"` em russo); rótulos padrão de teclas permanecem consistentes entre
idiomas. Toda tradução deve preservar todos os tokens `{action}` intactos (`tests/localization_checks.gd` impõe essa
regra).

Onde os tokens são resolvidos:

- **Nó `ActionTexts`:** percorre descendentes de seu pai (ou `root`), armazena modelos em cache nos controles cujo
  texto, dica de ferramenta ou itens de opção contêm tokens (no texto de origem ou em sua tradução) e define esses
  textos traduzidos do jeito que o próprio controle os traduz (`atr()`), com os nomes das teclas preenchidos. Ele os
  reformata na inicialização, nas mudanças de idioma e quando o jogador troca o layout do teclado (usado em
  `settings_screen.tscn`). O controle mantém a própria tradução, então `tr()` em seu script continua funcionando; se um
  texto pronto coincidir por acaso com outra mensagem da tradução, um aviso nomeia o controle. Controles sem tokens
  permanecem intocados; conteúdos editáveis de `LineEdit` e `TextEdit` continuam sob controle do usuário enquanto suas
  dicas de ferramenta e textos de espaço reservado atualizam. Coloque os controles cujo texto é escrito por um script no
  grupo `ActionTexts.IGNORE_GROUP` (`action_texts_ignore`, incluindo descendentes) e formate-os nesse script. Após
  editar `InputMap` em tempo de execução, chame `get_tree().call_group(ActionTexts.GROUP, &"refresh")` (funciona também
  pausado).
- **Código direto:** chame `InputNames.format(tr(text))` para strings completas ou `InputNames.of_action(&"interact")`
  para um emblema único (`ActionPrompt` entra em `ActionTexts.GROUP` para que atualizações renovem seu emblema).
  `DemoControlsHint` formata suas linhas dessa forma toda vez que seu painel as lê, então uma nova vinculação aparece na
  próxima leitura.
- **Dicas de `LoadingScreen`:** `gdscript/main.gd` define `LoadingScreen.tip_format = InputNames.format` e registra
  `LoadingScreen` em `ActionTexts.GROUP` (`LoadingScreen.refresh()` atualiza a dica ativa sem zerar seu temporizador).
  Como `levels` não depende de `ui_screens`, um `tip_format` vazio exibe as dicas traduzidas literalmente.

Alterações feitas em **Project → Project Settings → Input Map** (Projeto → Configurações do Projeto → Mapa de Entrada)
antes de executar valem automaticamente; alterações feitas via `InputMap` em tempo de execução atualizam imediatamente
após chamar a atualização do grupo `ActionTexts.GROUP`.

---

*Esta página corresponde ao Iso & Orbit 2.0.0.*

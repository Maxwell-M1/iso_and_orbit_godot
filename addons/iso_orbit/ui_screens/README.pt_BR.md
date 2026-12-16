<!-- translation of addons/iso_orbit/ui_screens/README.md @ 540495774f3c -->
# UI Screens (Janelas de interface)

[← Índice da documentação (repositório da demo)](../../../docs/pt_BR/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · **Português (Brasil)** · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Esta é uma tradução do [original em inglês](README.md). Onde houver diferenças, a versão em inglês é a correta.

Janelas modais em pilha sobre o jogo: abra janelas umas sobre as outras, feche a janela do topo com Esc, pause o jogo e
mostre o cursor do mouse automaticamente enquanto alguma janela estiver aberta, leve o foco do teclado para a janela
ativa e restaure o foco ao fechar. Inclui um contador de FPS seguro para pausa e formatação localizada de nomes de
teclas e botões do mouse para textos na tela.

Parte do Iso & Orbit. Testado no Godot 4.7.2 e 4.8. Licença MIT (veja `LICENSE`).

## Conteúdo

| Arquivo | Classe | Responsabilidade |
|---|---|---|
| `ui_root.gd` | `UiRoot` (`CanvasLayer`) | Pilha de janelas (`open()`, `close_top()`, `toggle()`), controle de pausa, visibilidade do cursor e roteamento de foco |
| `ui_screen.gd` | `UiScreen` (`Control`) | Classe base para telas modais: `initial_focus` e o sinal `close_requested` |
| `fps_counter.gd`, `fps_counter.tscn` | `FpsCounter` (`Label`) | Leitura de quadros por segundo segura para pausa |
| `input_names.gd` | `InputNames` (`RefCounted`, estática) | Resolve a tecla ou botão do mouse vinculado a uma ação (`of_action()`, `of_event()`) conforme o layout de teclado ativo e o idioma; `format()` substitui tokens de ação como `{sprint}` em textos |
| `action_texts.gd` | `ActionTexts` (`Node`) | Expande tokens `{action}` nos controles sob seu pai, atualizando automaticamente em mudanças de idioma e em `refresh()` |

Independente — não requer nenhum outro addon.

## Configuração

1. Copie esta pasta para `res://addons/iso_orbit/ui_screens/`.
2. Adicione uma `CanvasLayer` com `ui_root.gd` à sua cena principal. Ela continua sendo processada enquanto a árvore de
   cena está pausada.
3. Monte cada janela modal como uma cena cuja raiz estende `UiScreen`. Uma tela nunca se libera diretamente — chame
   `request_close()` e deixe `UiRoot` fechá-la.
4. Abra telas via `UiRoot.open(scene)`. Para vincular uma tecla de alternância (como F10), atribua `settings_screen` no
   **Inspector** (Inspetor) e defina a ação `toggle_settings` em **Project → Project Settings → Input Map** (Projeto →
   Configurações do Projeto → Mapa de Entrada) (ou aponte `settings_action` para uma ação existente). Se a ação
   faltar, `UiRoot` registra um aviso uma vez na inicialização e o atalho não faz nada. Fechar a janela do topo usa a
   ação embutida `ui_cancel` do Godot (Esc).
5. Opcional: instancie `fps_counter.tscn` no seu HUD.
6. Opcional: escreva dicas de entrada em rótulos e dicas de ferramenta de UI usando tokens `{action}` (por exemplo,
   `{jump} — jump`) e adicione um nó `ActionTexts` sob o contêiner que guarda esses controles. Após o jogador remapear
   controles, chame `get_tree().call_group(ActionTexts.GROUP, &"refresh")`. Controles personalizados que montam suas
   próprias strings formatadas podem implementar `refresh()` e entrar em `ActionTexts.GROUP`; controles cujo texto é
   escrito por um script vão para `ActionTexts.IGNORE_GROUP`. Para localizar nomes de teclas, forneça entradas de
   tradução no contexto de mensagens `InputNames.CONTEXT` (`msgctxt "input"`) para `InputNames.get_mouse_names()`,
   `InputNames.get_gamepad_names()`, nomes de teclas do motor como `"Space"`, `InputNames.UNBOUND`,
   `InputNames.LEFT_KEY`, `InputNames.RIGHT_KEY` e `InputNames.KEYPAD_KEY` (os três últimos mantêm `%s` para o nome
   da tecla).

### Propriedade de pausa e ciclo de vida

`UiRoot` só pausa um jogo não pausado e só libera a pausa que criou. Se o jogo já estiver pausado quando uma janela
abrir (por exemplo, durante uma transição de nível), o dono original da pausa permanece no comando; se esse dono
despausar, a jogabilidade volta a rodar atrás da janela.

Quando `UiRoot` sai da árvore de cena, ele libera a pausa que detém e cancela tarefas de foco pendentes; reentrar na
árvore restaura ambos para quaisquer janelas abertas retidas. Pausas de terceiros são preservadas, e uma reentrada no
mesmo quadro substitui com segurança a restauração de foco enfileirada.

Em jogos em rede, defina `pause_game` como `false` para que o mundo continue rodando atrás das janelas abertas, e
desative os controles locais de jogabilidade em resposta a `screen_opened` e `screen_closed`.

O estilo visual vem do tema do projeto; `FpsCounter` usa a variação de tipo de tema `FpsCounter`.

## Exemplo, verificações e escopo

Para qualquer `PackedScene` cuja raiz estende `UiScreen`, chame `ui_root.open(menu_scene)` para empilhá-la e
`ui_root.close_top()` para fechá-la. Ligue o botão de fechar da tela a `request_close()` e atribua `initial_focus` no
**Inspector** (Inspetor) ao controle que deve receber o foco primeiro. O foco automático roda no quadro seguinte após o
layout; se um tratador de `screen_opened` já focou um controle dentro da tela, `UiRoot` mantém esse foco.

Um gancho de `screen_opened` ou `_ready()` pode chamar `request_close()` imediatamente: o `open()` cancelado retorna
`null` sem emitir um sinal `screen_opened` obsoleto. Ao atualizar ou mudar de idioma, `ActionTexts` atualiza dicas de
ferramenta com ações em controles editáveis sem sobrescrever o texto digitado pelo usuário, preservando traduções em
legendas estáticas e textos de espaço reservado.

No repositório da demo, execute `tests/run_checks.gd -- settings_window localization input` usando o comando em
`docs/pt_BR/testing.md`. Essas suítes verificam empilhamento de janelas, propriedade de pausa, foco de teclado, nomes
localizados de ações e consumo de entrada na UI.

Este addon gerencia apenas o ciclo de vida das janelas e a formatação de nomes de entrada. Ele não persiste
configurações nem as vincula a sistemas do jogo. Quando `pause_game` é `false`, cabe ao jogo restringir a entrada de
jogabilidade enquanto janelas modais estão abertas.

## Documentação

No repositório da demo: `docs/pt_BR/systems/ui.md`, e `docs/pt_BR/systems/levels.md` para coordenar janelas com
transições de nível.

---

*Esta página corresponde ao Iso & Orbit 2.0.1.*

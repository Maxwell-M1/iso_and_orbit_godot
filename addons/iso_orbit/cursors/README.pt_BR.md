<!-- translation of addons/iso_orbit/cursors/README.md @ e48178ae07dc -->
# Cursores

[← Índice da documentação (repositório da demo)](../../../docs/pt_BR/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · **Português (Brasil)** · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Esta é uma tradução do [original em inglês](README.md). Onde houver diferenças, a versão em inglês é a correta.

Cursores de mouse por hardware personalizados, estáticos e animados, sensíveis a DPI e vinculados aos espaços nativos
`Input.CursorShape` da Godot: crie recursos `CursorStyle` reutilizáveis no **Inspector** (Inspetor), mapeie formas em
um `CursorController` e deixe qualquer nó de jogo ou interface trocar o cursor pelos métodos padrão
`Input.set_default_cursor_shape()` ou `Control.mouse_default_cursor_shape`.

Parte do Iso & Orbit para Godot 4.7. Licença MIT (veja `LICENSE`).

## Conteúdo

| Arquivo | Classe | Responsabilidade |
|---|---|---|
| `cursor_style.gd` | `CursorStyle` (`Resource`) | Definição de cursor estático (1 quadro) ou animado (vários quadros) com `frames`, `fps`, `hotspot`, `base_size`, `loop`, recorte de regiões `AtlasTexture`, decodificação WebP sem perdas e preparação limitada entre 16 e 256 px |
| `cursor_binding.gd` | `CursorBinding` (`Resource`) | Entrada tipada ligando `Input.CursorShape` a `CursorStyle` para edição no **Inspector** (Inspetor) |
| `cursor_controller.gd` | `CursorController` (`Node`) | Registra cursores preparados nos espaços `Input.CursorShape`, ajusta para o DPI da tela (escala física em Windows/Linux, pontos lógicos no macOS), reage a `cursor_scale` e `NOTIFICATION_WM_DPI_CHANGE`, e atualiza formas animadas somente enquanto ativas |

Independente — não requer nenhum outro addon. Desacoplado de `addons/iso_orbit/interactables/` e de todos os controles
de interface pelos espaços padrão `Input.CursorShape` (sem precisar de adaptador).

## Configuração

1. Copie esta pasta para `res://addons/iso_orbit/cursors/`.
2. Crie um ou mais recursos `CursorStyle` (`.tres`):
   - Adicione uma `Texture2D` em `frames` para um cursor estático, ou vários quadros (ou recortes de `AtlasTexture`)
     para um cursor animado.
   - Defina `hotspot` em pixels do primeiro quadro de origem, `base_size` (padrão 48 px em escala 100% e DPI 1,0) e
     `fps` / `loop` para animações.
3. Adicione um nó `CursorController` à sua cena principal, adicione entradas `CursorBinding` em `bindings` e emparelhe
   cada espaço `Input.CursorShape` com seu `CursorStyle`.
4. Opcionalmente, conecte um controle deslizante de escala do usuário a `CursorController.cursor_scale` (0,5–2,5).
   Qualquer alteração reconstrói imediatamente o cache de quadros preparados.

## Desempenho e notas de plataforma

- Os quadros são pré-escalados uma única vez em instâncias de `ImageTexture` na inicialização de `CursorController` ou
  quando `cursor_scale`, o DPI ou um `CursorStyle` vinculado muda — não há nenhuma alocação por quadro em `_process`.
- Quando todos os estilos vinculados têm um único quadro, `_process` é desativado automaticamente.
- Estilos animados avançam somente enquanto seu `Input.CursorShape` vinculado está ativo
  (`Input.get_current_cursor_shape()`) e chamam `Input.set_custom_mouse_cursor()` apenas quando o índice do quadro muda;
  trocar de forma reinicia o temporizador da animação.
- No Windows e no Linux, as imagens de cursor por hardware usam pixels físicos, então `CursorController` multiplica por
  `DisplayServer.screen_get_scale()`. No macOS, os cursores por hardware são dimensionados em pontos lógicos e
  escalados pelo sistema operacional em telas Retina, sem aplicar multiplicador extra de DPI. Os lados finais do cursor
  são sempre limitados a 16–256 px.

## Verificações e escopo

No repositório da demo, execute `tests/run_checks.gd -- cursors` (comando em `docs/pt_BR/testing.md`).

Para testes headless em que `DisplayServer.cursor_get_shape()` sempre retorna `CURSOR_ARROW`, passe a forma ativa para
`CursorController.step_animation(delta, shape)` ou defina `CursorController.active_shape_override`.

---

*Esta página corresponde ao Iso & Orbit 2.0.0.*

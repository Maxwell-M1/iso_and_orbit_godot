<!-- translation of addons/iso_orbit/interactables/README.md @ 55f4da49ac6f -->
# Interagíveis

[← Índice da documentação (repositório da demo)](../../../docs/pt_BR/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · **Português (Brasil)** · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Esta é uma tradução do [original em inglês](README.md). Onde houver diferenças, a versão em inglês é a correta.

Objetos 3D do mundo com resposta ao passar o cursor, destaque visual não destrutivo e validação unificada de alcance:
adicione um `Interactable` sob qualquer objeto, portal ou personagem, aponte um `InteractablePointer` para a câmera e
deixe seu jogo ou servidor de rede decidir como cada interação é executada.

Parte do Iso & Orbit para Godot 4.7. Licença MIT (veja `LICENSE`).

## Conteúdo

| Arquivo | Classe | Responsabilidade |
|---|---|---|
| `interactable.gd` | `Interactable` (`Area3D`) | Volume de clique e foco em sua própria camada de física, `can_interact()` e `get_refusal_reason()` unificados, seletor por prioridade e distância `pick_nearby()`, `approach_point` / fallback para o ponto navegável mais próximo, sinais opcionais `track_proximity` (`actor_entered_range`, `actor_exited_range`) e destaques não destrutivos via `material_overlay` |
| `interactable_pointer.gd` | `InteractablePointer` (`Node`) | Raycasts da câmera limitados por quadro ao mover mouse, câmera ou alvos, desempate por `priority`, oclusão opcional por paredes sólidas (`occluder_mask`), supressão sobre interface e modos de cursor, e restauração automática da forma do cursor |
| `interactable_debug_view.gd` | `InteractableDebugView` (`Node3D`) | Sobreposição 3D opcional de aramado e ponto de aproximação com leitura de estado quando `visible` é `true` |

Independente — não requer nenhum outro addon. Para fazer um `NavigationMover` caminhar automaticamente até um
`Interactable` clicado de longe, adicione `addons/iso_orbit/click_to_move/` e
`addons/iso_orbit/adapter_click_to_move_to_interactables/` (`ClickToInteract`).

## Configuração

1. Copie esta pasta para `res://addons/iso_orbit/interactables/`.
2. Reserve uma camada de física para objetos clicáveis em **Project → Project Settings → Layer Names → 3D Physics**
   (Projeto → Configurações do Projeto → Nomes das Camadas → Física 3D; camada 5 por padrão, bit de máscara `16`).
3. Adicione um nó `Interactable` como filho de qualquer objeto 3D interativo e adicione um ou mais filhos
   `CollisionShape3D` ajustando o volume clicável em torno do objeto:

   ```
   Lever              StaticBody3D
   ├── Mechanism      Node3D (malhas visuais)
   ├── SolidCollision CollisionShape3D (camada 1)
   └── Interactable   Area3D (interactable.gd, camada 5, máscara 0)
       └── ClickShape CollisionShape3D
   ```

   Configure `prompt_text`, `cursor_shape`, `priority`, `user_group`, `interaction_range` (sempre medido a partir do
   próprio objeto) ou `proximity_area` (um gatilho `Area3D` personalizado, como uma base de portal ou área de um único
   lado), `approach_point` opcional (`Marker3D` dentro do alcance para onde os cliques do mouse levam o personagem) e
   `highlight_target` / `highlight_material` no **Inspector** (Inspetor). Ative `track_proximity` quando personagens
   próximos também precisarem de um aviso de ação por teclado (`actor_entered_range` / `actor_exited_range`).
4. Adicione um nó `InteractablePointer` à cena de jogo (por exemplo, sob a raiz do jogador), atribua `camera` e
   `default_highlight_material` no **Inspector** (Inspetor) e defina `suppress_check` se o jogo precisar pausar o foco
   ao girar a câmera, manter um movimento contínuo ou trocar de nível.
5. Conecte `Interactable.interacted(actor)` ao comportamento do objeto. Em multijogador autoritativo, não chame
   `interact()` localmente em réplicas de rede: envie ao servidor o caminho relativo ao nível e deixe o servidor chamar
   `interactable.interact(server_character)` com a mesma verificação `can_interact()`.

## Destaques e cursores personalizados

- Os destaques atribuem um `Material` a `GeometryInstance3D.material_overlay` nos nós `MeshInstance3D` sob
  `highlight_target` (ou o `Node3D` pai) enquanto ativos, ignorando `Label3D`, `Sprite3D` e partículas. As malhas são
  coletadas a cada ativação para que modelos instanciados ou trocados dinamicamente funcionem sem ligações extras.
  Fontes de destaque nomeadas (`set_hovered()` e `set_highlight_source()`) permanecem independentes, evitando que o foco
  do ponteiro e o aviso de tecla próximo se cancelem; a sobreposição anterior de cada malha só é restaurada quando todas
  as fontes a liberam e ela ainda contém o material aplicado por `Interactable`.
- `InteractablePointer` altera o cursor via `Input.set_default_cursor_shape()` e nunca toca em `Input.mouse_mode`. Jogos
  com texturas próprias podem registrar texturas escaladas por DPI nos espaços `Input.CursorShape` na inicialização com
  `Input.set_custom_mouse_cursor()`.

## Verificações e escopo

No repositório da demo, execute `tests/run_checks.gd -- interactables` (comando em `docs/pt_BR/testing.md`).

`Interactable` nunca lê entrada nem altera o estado do jogo por conta própria. Destaques são apenas retorno visual local
e não são replicados em rede.

---

*Esta página corresponde ao Iso & Orbit 2.0.0.*

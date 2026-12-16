<!-- translation of addons/iso_orbit/adapter_click_to_move_to_interactables/README.md @ 051ebc49bb76 -->
# Click to Move → Interagíveis

[← Índice da documentação (repositório da demo)](../../../docs/pt_BR/index.md)

> Esta é uma tradução do [original em inglês](README.md). Onde houver diferenças, a versão em inglês é a correta.

Adaptador que conecta `PointClickMoveInput` e `NavigationMover` (`addons/iso_orbit/click_to_move/`) a
`InteractablePointer` e `Interactable` (`addons/iso_orbit/interactables/`). Nenhum dos dois addons independentes
depende do outro: `ClickToInteract` instala um filtro leve `PointClickMoveInput.click_filter`, leva o personagem até a
posição de aproximação do `Interactable` clicado, redefine o destino para objetos em movimento e delega a ativação na
chegada.

Parte do Iso & Orbit. Testado no Godot 4.7.2 e 4.8. Licença MIT (veja `LICENSE`).

## Conteúdo

| Arquivo | Classe | Responsabilidade |
|---|---|---|
| `click_to_interact.gd` | `ClickToInteract` (`Node`) | Intercepta cliques de BEM sobre interagíveis sem colocar marcador no chão nem iniciar direção contínua; ativa imediatamente se já estiver no alcance (ou já em um `approach_point` definido), verifica a acessibilidade por navegação antes de se mover, acompanha alvos em movimento, cancela diante de movimento concorrente ou perda do alvo e chama `interact_action` ou `Interactable.interact()` ao chegar |

Requer `addons/iso_orbit/click_to_move/` e `addons/iso_orbit/interactables/`.

## Configuração

1. Copie esta pasta junto com `click_to_move` e `interactables` para `res://addons/iso_orbit/`.
2. Na cena do jogador, adicione `InteractablePointer` e `ClickToInteract`, e atribua `pointer`, `move_input` e `mover`
   no **Inspector** (Inspetor):

   ```
   Hero
   ├── Character            (contém NavigationMover)
   ├── PlayerInput          PointClickMoveInput
   ├── InteractablePointer  InteractablePointer (camera = Camera3D)
   └── ClickToInteract      ClickToInteract (pointer, move_input, mover)
   ```

3. Opcionalmente, conecte `approach_started` a `OrbitCameraRig.end_follow_wait()` e `ClickMarker.fade_out()`.
4. Em jogos para um jogador, deixe `interact_action` vazio para chamar `Interactable.interact(actor)` diretamente ao
   chegar. Em jogos em rede, atribua `interact_action` para encaminhar as ativações à política de comandos do servidor
   em vez de alterar réplicas de rede localmente.
5. Se `move_input` já tiver um `click_filter` próprio do jogo, `ClickToInteract` o mantém e emite um aviso: então os
   cliques em interagíveis apenas levam o personagem até eles, como os cliques no chão.

O adaptador se conecta aos seus nós sempre que entra na árvore e os solta quando sai dela, de modo que um jogo pode
movê-lo para outro pai. `get_debug_facts()` informa até qual objeto o personagem está andando, para um painel de
depuração.

## Verificações e escopo

No repositório da demo, execute `tests/run_checks.gd -- interactables` e `tests/run_checks.gd -- net_demo_objects`
(comando em `docs/pt_BR/testing.md`).

`ClickToInteract` nunca executa ações específicas do jogo por conta própria e envia comandos comuns
`NavigationMover.move_to()` / `stop()` / `face()`, de modo que a previsão no cliente e a replicação no servidor
continuam funcionando sem código extra de movimento em rede.

---

*Esta página corresponde ao Iso & Orbit 2.0.1.*

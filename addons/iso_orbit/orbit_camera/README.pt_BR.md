<!-- translation of addons/iso_orbit/orbit_camera/README.md @ 127769ba8326 -->
# Orbit Camera (Câmera orbital)

[← Índice da documentação (repositório da demo)](../../../docs/pt_BR/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · **Português (Brasil)** · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Esta é uma tradução do [original em inglês](README.md). Onde houver diferenças, a versão em inglês é a correta.

Uma câmera orbital para jogos isométricos e de visão de cima. Acompanha qualquer alvo `Node3D`, orbita com BDM + mouse
e aproxima/afasta com a roda do mouse ao longo de uma curva acoplada de distância e inclinação vertical da câmera
(pitch), ou ao longo das curvas de um perfil de enquadramento moldado no **Inspector** (Inspetor). Suporta
acompanhamento automático independente de guinada (yaw), alinhamento de pitch e alinhamento de zoom durante a corrida,
além de colisão com obstáculos, aproximação opcional por oclusão e esmaecimento do alvo de perto.

Parte do Iso & Orbit. Testado no Godot 4.7.2 e 4.8. Licença MIT (veja `LICENSE`).
Independente — não requer nenhum outro addon.

| Script | Classe | Responsabilidade |
|---|---|---|
| `orbit_camera_rig.gd` | `OrbitCameraRig` (`Node3D`) | Rastreamento de alvo, órbita com BDM (`rotating_changed`), zoom pela roda do mouse e acompanhamento automático opcional |
| `camera_arm.gd` | `CameraArm` (`Node3D`) | Posicionamento da câmera, desvio de geometria, aproximação opcional por oclusão e esmaecimento de perto (`get_fade()`) |
| `orbit_camera_framing.gd` | `OrbitCameraFraming` (`Resource`) | Perfil de enquadramento: curvas de pitch e distância ao longo do zoom para `OrbitCameraRig.framing` |
| `editor/`, `plugin.cfg` | — | Plugin de editor **Iso & Orbit – Camera** (Iso & Orbit – Câmera): o editor de enquadramento no **Inspector** (Inspetor) do rig |

## Configuração

1. Copie esta pasta para `res://addons/iso_orbit/orbit_camera/`.
2. Abra **Project → Project Settings → Input Map** (Projeto → Configurações do Projeto → Mapa de Entrada) e adicione
   `camera_rotate` (BDM), `camera_zoom_in` (roda do mouse para cima) e `camera_zoom_out` (roda do mouse para baixo). Os
   nomes das ações são propriedades exportadas; ações ausentes registram um erro na inicialização e ficam inativas.
3. Adicione a subárvore da câmera ao lado do alvo em movimento (não como filha dele), atribua `CameraRig.target` no
   **Inspector** (Inspetor) e mantenha o rig, o braço, a câmera e seus ancestrais com **Transform → Scale** em
   `(1, 1, 1)`:

   ```text
   Scene
   ├── Character (alvo em movimento)
   └── CameraRig (Node3D + orbit_camera_rig.gd; target = ../Character)
       └── CameraArm (Node3D + camera_arm.gd)
           └── Camera3D (Current = On)
   ```

   O rig e o braço detectam automaticamente seus primeiros filhos diretos `CameraArm` e `Camera3D` (ou atribua
   `arm`/`camera` explicitamente). Deixe a transformação local de `Camera3D` na identidade porque `CameraArm` a controla
   em tempo de execução; no editor o rig exibe uma prévia do enquadramento inicial (`start_zoom`, `start_yaw`) sem
   gravar transformações de prévia na cena salva. Ative **Inspector** (Inspetor) → **Camera3D → Current** (o
   enquadramento da demo usa 45° de FOV e plano distante de 300 m).
4. Coloque a geometria sólida do mundo na camada de física 1 (`CameraArm.collision_mask` usa camadas 1 e 3 por padrão,
   `0b101`, onde a camada 3 guarda bloqueadores exclusivos da câmera, como telhados). Mantenha personagens fora dessa
   máscara, ou adicione `camera_ignore` a corpos ou raízes de adereços que devam ser ignorados. Opcionalmente atribua
   `CameraArm.fade_target` para esmaecer a raiz de um modelo de perto (reatribuir `fade_target` em tempo de execução
   limpa automaticamente a transparência no alvo anterior; `get_fade()` retorna o valor atual de esmaecimento mesmo sem
   `fade_target`).
5. Se `target` se mover em ticks de física, abra
   **Project → Project Settings → General → Physics → Common → Physics Interpolation** (Projeto → Configurações do
   Projeto → Geral → Física → Comum → Interpolação de Física) (ative **Advanced Settings** (Configurações Avançadas) no
   canto superior direito primeiro) e ligue a opção. O rig lê `target.get_global_transform_interpolated()` em
   `_process()` e desativa sua própria interpolação de física (herdada pelo braço e pela câmera).
6. Opcionalmente, ative **Iso & Orbit – Camera** em **Project → Project Settings → Plugins** (Projeto → Configurações
   do Projeto → Plugins) para obter o editor de enquadramento acima de **Framing** no **Inspector** (Inspetor) do rig.
   Atribua ali um novo `OrbitCameraFraming` e remodele suas curvas de pitch e distância enquanto um controle deslizante
   move a câmera do editor ao longo do seu trajeto. Os perfis funcionam no jogo sem o plugin. Para ver a própria visão,
   ative **Cinematic Preview** (Visualização Cinemática) no menu **Perspective** (Perspectiva) da viewport 3D e ajuste
   o perfil em uma cena em que o alvo esteja em um nível real: clique com BDM na instância que contém o rig no painel
   **Scene** (Cena), escolha **Editable Children** (Filhos Editáveis) e selecione o rig dela (desative a opção de novo
   antes de salvar). O repositório da demo tem um cenário de enquadramento com objetos de tamanho conhecido de 3 m a
   100 m à frente (veja [Câmera](../../../docs/pt_BR/systems/camera.md#o-editor-de-enquadramento)).

Os padrões do script configuram órbita manual (todas as três chaves de acompanhamento desligadas). Para os parâmetros
ajustados de acompanhamento do herói da demo, defina `follow_time = 1.1 s`, `follow_pitch_angle = −22°`,
`follow_pitch_time = 1.1 s`, `follow_zoom_level = 0.55`, `follow_zoom_time = 1.5 s`, `follow_wait_after_rotate = true`
e `height_follow_time = 0.15 s`, e então ative `follow_movement`, `follow_pitch` e/ou `follow_zoom` conforme desejado.
Ângulos aparecem em graus no **Inspector** (Inspetor) e usam radianos (`deg_to_rad()`) em GDScript.

Com `follow_wait_after_rotate = true`, o acompanhamento automático pausa após uma órbita manual com BDM até o alvo
desacelerar ou `end_follow_wait()` informar um novo comando de movimento (`playable_hero.tscn` conecta
`PointClickMoveInput.run_requested` a `end_follow_wait()`; não conecte `hold_pending_changed` a `set_follow_paused()`).
Mantenha `sharp_turn_speed` na metade da velocidade de giro do personagem ou menos (360°/s para os 720°/s da demo).
`get_turn_speed_warning(target_turn_speed)` verifica isso em relação à velocidade de giro do alvo em radianos por
segundo: retorna um texto de aviso, ou uma string vazia quando as configurações estão corretas.

Pausar encerra qualquer órbita ativa com BDM e libera o cursor; janelas sobrepostas abertas sobre um jogo não pausado
(como multijogador) chamam `end_rotation()`. Escute `rotating_changed(rotating)` para reagir quando a órbita pelo mouse
começa ou termina. Você pode omitir `CameraArm` e colocar `Camera3D` diretamente sob `OrbitCameraRig` se não precisar
de desvio de obstáculos nem esmaecimento.

O deslocamento vem desativado por padrão. Ative `pan_enabled` e atribua BMM a `camera_pan`, a tecla física C a
`camera_pan_modifier` e BEM a `camera_pan_drag`. Por padrão, mantenha C e BEM pressionados juntos. Desative
`pan_require_button` para usar apenas C, como na demonstração. BMM funciona nos dois modos. Se um menu mantiver o jogo
em andamento, ative `pan_input_paused` até fechá-lo. Um controle da interface com foco no teclado tem prioridade sobre
a tecla modificadora.

Com `pan_speed` em 100%, mover o mouse 100 pixels desloca o foco em 2,5 m na mesma direção em qualquer nível de zoom
ou inclinação. Ative `pan_inverted` para inverter a direção. A roda do mouse continua controlando o zoom durante o
arraste.

Durante o deslocamento, a câmera captura o mouse e lê o movimento relativo. Ao receber `pan_gesture_changed`,
verifique `is_panning()` e use `get_pan_anchor()` para fixar o ponteiro nas coordenadas da área de visualização.
`pan_changed` também informa mudanças em `can_recenter()`.

Com `CameraArm`, o foco acompanha o terreno de acordo com `height_follow_time`. O método `get_surface_height(at)`
retorna a altura da superfície mais alta que bloqueia o braço no intervalo de 100 m acima e abaixo do ponto. A
consulta usa `collision_mask` e `ignored_groups`. Se não houver interseção, o método retorna `NAN` e a câmera mantém
a última altura. Com uma `Camera3D` como filha direta, o foco permanece na altura do alvo.

O nó da câmera define `CameraArm.target_offset` como o vetor da origem do braço até o ponto de acompanhamento nos
eixos globais. A transparência do personagem depende da distância até esse ponto. Sem deslocamento, a distância
equivale ao comprimento do braço. Durante o deslocamento, `pull_in_on_occlusion` mantém o foco visível mesmo que um
obstáculo esconda o personagem.

## Verificações e escopo

No repositório da demo, execute `tests/run_checks.gd -- camera_checks camera_arm editor_authoring` (comando em
`docs/pt_BR/testing.md`), cobrindo órbita, `rotating_changed`, acompanhamento, zoom, perfis de enquadramento, colisão,
aproximação por oclusão, `get_fade()`, limpeza de `fade_target` em tempo de execução, ordem de entrada, prévias não
destrutivas no editor e o editor de enquadramento.

`OrbitCameraRig` requer um alvo `Node3D` e ancestrais sem escala; `CameraArm` consulta colisores físicos (malhas
visuais sem formas de colisão não o bloqueiam).

Para a curva completa de zoom, perfis de enquadramento, propriedades e detalhes de oclusão, veja
[Câmera](../../../docs/pt_BR/systems/camera.md); para transferir o herói, veja
[Integração](../../../docs/pt_BR/integration.md#transferindo-o-herói-da-demo-para-o-seu-projeto) e
[Configuração do projeto](../../../docs/pt_BR/project-setup.md).

---

*Esta página corresponde ao Iso & Orbit 2.0.0.*

<!-- translation of docs/en/settings.md @ 7a802a99561d -->
# Configurações

> Esta é uma tradução do [original em inglês](../en/settings.md).
> Onde houver diferenças, a versão em inglês é a correta.

[← Índice da documentação](index.md)

Pressione F10 para abrir **Configurações** (pausa jogos solo e hosts vazios); pressione Esc ou F10 para fechar. As
mudanças aplicam-se imediatamente (exceto arrastar **Escala da interface** com o mouse, que aplica ao soltar) e são
salvas em `user://settings.cfg` ao fechar e ao sair. Clique em **Redefinir tudo** para restaurar os padrões. Na mesma
sessão, a janela reabre na última aba ativa e restaura a rolagem de cada página.

Os valores padrão são definidos em `DEFAULTS` dentro de `gdscript/settings/game_settings.gd`, e
`gdscript/demo/settings_applier.gd` mapeia chaves de jogabilidade para propriedades dos nós da demo (os padrões dos
scripts em componentes independentes podem diferir, conforme indicado abaixo). Os valores definidos na cena servem como
padrão sempre que não houver substituição salva e ao clicar em **Redefinir tudo**. Defina
`SettingsApplier.use_saved_settings` como `false` para preservar intocadas as propriedades configuradas no herói na cena
enquanto os ajustes de engine e renderização continuam valendo; a iluminação dos níveis usa a flag separada
`DemoImageSettings.use_saved_settings`. Veja [UI: Configurações](systems/ui.md#configurações) para detalhes de
implementação.

Para um herói independente sem o menu da demo, use [Configurações do herói](configurations.md) para editar propriedades
diretamente no **Inspector** (Inspetor). Os rótulos abaixo mostram os atalhos padrão; o menu em execução substitui em
tempo real pelas teclas atuais do **Input Map** (Mapa de Entrada).

## Controles

| Configuração | Chave | Padrão | Aplicado a |
|---|---|---|---|
| **BEM segurado**: Direto ao cursor / Ao ponto por um caminho | `gameplay/hold_mode` | Direto ao cursor | `PointClickMoveInput.hold_mode` |
| **BDM + WASD**: Desligado / Lateral / Virar | `gameplay/camera_keys_mode` | Virar | `PointClickMoveInput.keys_with_camera` (padrão do script: `SIDESTEP`); Desligado também oculta sua linha na dica de controles |
| **BEM + BDM + A/D**: Desligado / Lateral / Diagonal | `gameplay/camera_steer_keys_mode` | Diagonal | `PointClickMoveInput.keys_with_camera_steer` (padrão do script: `SIDESTEP`); Desligado também oculta sua linha na dica de controles |
| **Recuo (S) mais lento em** 0…80% (somente Lateral) | `gameplay/backward_slowdown` | 30% | `LocomotionSettings.backward_speed_multiplier = 1 − value / 100` |
| **Ocultar o cursor ao correr segurando o BEM** | `gameplay/hide_cursor_on_hold` | Ligado | `PointClickMoveInput.hide_cursor_while_held` |
| **BDM durante a corrida com BEM só gira a câmera** | `gameplay/look_around` | Ligado | `PointClickMoveInput.look_around_while_held`; Desligado também oculta sua linha na dica de controles |
| **Interação**: Mouse e tecla / Somente mouse / Somente tecla | `gameplay/interaction_mode` | Mouse e tecla | `InteractablePointer.enabled`, `ClickToInteract.enabled` e `ActionPrompt.enabled` |
| **Destacar objeto próximo para E** | `gameplay/highlight_nearby` | Ligado | `Main.set_highlight_nearby()` (bloqueado quando **Interação** está em **Somente mouse**) |

## Câmera

| Configuração | Chave | Padrão | Aplicado a |
|---|---|---|---|
| **Perfil da câmera**: Padrão / Mais perto do herói / Visão distante / Inclinação suave | `camera/framing` | Padrão | `OrbitCameraRig.framing`: o perfil de `gdscript/player/framing/` (Padrão o limpa, deixando as configurações próprias de pitch e distância do rig) |
| **Deslocamento da câmera** | `camera/pan` | Ligado | `OrbitCameraRig.pan_enabled` |
| **Voltar ao herói** (Quando o herói se mover / Ao soltar) | `camera/pan_return` | Quando o herói se mover | `OrbitCameraRig.pan_return` |
| **Velocidade de deslocamento da câmera** (10–300%) | `camera/pan_speed` | 100% | `OrbitCameraRig.pan_speed` |
| **Inverter o deslocamento da câmera** | `camera/pan_inverted` | Desligado | `OrbitCameraRig.pan_inverted` |
| **Manter BEM pressionado** | `camera/pan_require_button` | Desligado | `OrbitCameraRig.pan_require_button` |
| **BDM inclina a câmera na vertical** | `camera/mouse_pitch` | Desligado | `OrbitCameraRig.mouse_pitch` |
| **Virar a câmera para seguir a corrida** | `camera/follow` | Desligado | `OrbitCameraRig.follow_movement` |
| **Virar em** 0…10 s ("imediato" em 0) | `camera/follow_time` | 1,1 s | `OrbitCameraRig.follow_time` (padrão do script: 1,5 s) |
| **Exceto ao correr em direção à câmera** | `camera/follow_except_toward` | Ligado | `OrbitCameraRig.follow_toward_camera_angle` (Desligado define `0`, liberando acompanhamento horizontal em corridas na direção da câmera) |
| **Ângulo** 5…60° | `camera/follow_except_toward_angle` | 30° | `OrbitCameraRig.follow_toward_camera_angle = value` enquanto a exceção está ligada |
| **Alinhar a inclinação da câmera na corrida** | `camera/align_pitch` | Desligado | `OrbitCameraRig.follow_pitch` (inclinação vertical da câmera (pitch)) |
| **Inclinação para baixo** 8…80° | `camera/align_pitch_angle` | 22° | `OrbitCameraRig.follow_pitch_angle = -deg_to_rad(value)` (padrão do script: −40°) |
| **Alinhar a inclinação em** 0…10 s ("imediato" em 0) | `camera/align_pitch_time` | 1,1 s | `OrbitCameraRig.follow_pitch_time` (padrão do script: 1,5 s) |
| **Alinhar a altura da câmera na corrida** | `camera/align_height` | Desligado | `OrbitCameraRig.follow_zoom` |
| **Altura** 0…100% | `camera/align_height_level` | 55% | `OrbitCameraRig.follow_zoom_level = value / 100` (0% mais perto/mais baixo, 100% mais longe/mais alto) |
| **Alinhar a altura em** 0…10 s ("imediato" em 0) | `camera/align_height_time` | 1,5 s | `OrbitCameraRig.follow_zoom_time` |
| **O cursor mantém a mira enquanto a câmera gira** | `camera/keep_aim` | Ligado | `PointClickMoveInput.keep_aim_on_camera_turn` |
| **A câmera para em obstáculos atrás dela** | `camera/keep_out_of_geometry` | Ligado | `CameraArm.keep_out_of_geometry` |
| **Aproximar se o personagem for encoberto** | `camera/pull_in_on_occlusion` | Desligado | `CameraArm.pull_in_on_occlusion` |

Ao desativar **Deslocamento da câmera**, a câmera volta imediatamente ao herói. Os outros ajustes de deslocamento
ficam salvos e voltam a ficar disponíveis quando você reativa a opção. Consulte [Deslocar a
câmera](systems/camera.md#deslocar-a-câmera).

**Perfil da câmera** lista cada [perfil de enquadramento](systems/camera.md#perfis-de-enquadramento) em
`gdscript/player/framing/` pelo nome do recurso (ou pelo nome do arquivo, se não houver um), de modo que um arquivo
`.tres` adicionado ali aparece na lista. A configuração guarda o nome do arquivo; um perfil salvo que deixou de existir
volta ao valor padrão. O valor padrão é a opção Padrão, ou o perfil daquela pasta atribuído a `CameraRig.framing` na
cena do herói.

## Personagem

| Configuração | Chave | Padrão | Aplicado a |
|---|---|---|---|
| **Aparência do herói**: 1–10 | `character/look` | 8 · Necromante | `CharacterAppearance.set_look()` |
| **Flutuar acima do chão** | `character/hover` | Desligado | `CharacterHover.enabled` em `Hero/Character/Visual/Hover` (padrão do script: `true`; desativado em `player.tscn`); flutuar suprime passos e aplica `player_floating_fall.tres` |
| **Não cair de bordas** | `gameplay/ledge_guard` | Ligado | `LedgeGuard.enabled` |
| **Pulo (Space)** (Espaço) | `character/jump` | Ligado | `GroundCharacter.can_jump`; Desligado também oculta sua linha na dica de controles |
| **Altura do pulo** 0,5…1,5 m | `character/jump_height` | 1,0 m | `GroundCharacter.jump_height` |
| **Corrida rápida (Shift)** (sprint) | `character/sprint` | Ligado | `GroundCharacter.can_sprint`; Desligado também oculta sua linha na dica de controles |
| **Shift**: Segurar / Apertar: liga, de novo: desliga | `character/sprint_mode` | Segurar | `CharacterActionInput.sprint_mode` |
| **Bônus de velocidade** +10…+100% | `character/sprint_bonus` | +50% | `LocomotionSettings.sprint_speed_multiplier = 1 + value / 100` |
| **Cansaço na corrida rápida** | `character/fatigue` | Ligado | `GroundCharacter.sprint_tires` |
| **Fôlego dura** 3…10 s | `character/sprint_duration` | 5,0 s | `GroundCharacter.sprint_duration` |

Observe que **Não cair de bordas** grava sua preferência em `gameplay/ledge_guard`, embora a chave de alternância fique
na aba **Personagem**.

## Interface

| Configuração | Chave | Padrão | Aplicado a |
|---|---|---|---|
| **Idioma** (traduções de interface instaladas) | `interface/language` | Inglês | `TranslationServer.set_locale()` |
| **Escala da interface** 50…100% | `interface/ui_scale` | 75% | `content_scale_factor` da janela raiz |
| **Escala do cursor** 50…200% | `interface/cursor_scale` | 100% | `CursorController.cursor_scale = value / 100` (100% usa o `CursorStyle.base_size` de cada estilo, 48 px por padrão) |
| **Contador de FPS** | `interface/fps_counter` | Ligado | Visibilidade de `DebugPanels/Dock/FpsCounter` |
| **Dica de controles e velocidade** | `interface/help` | Ligado | Visibilidade de `DebugPanels/Dock/Controls` (um `DebugPanel` com `DemoControlsHint.get_hint()`) |
| **Linha do caminho do personagem** | `interface/path_line` | Desligado | Visibilidade de `Hero/PathView` |
| **Estado do personagem e eventos** | `interface/character_state` | Desligado | Visibilidade de `DebugPanels/Dock/CharacterState` (um `DebugPanel` com `GroundCharacter.get_debug_facts()` e `get_debug_log()`) |
| **Objetos: áreas de clique e alcance** | `interface/interactables_debug` | Desligado | Visibilidade de `DebugPanels/Dock/InteractablesState` (um `DebugPanel` com `InteractablePointer.get_debug_facts()` e `ClickToInteract.get_debug_facts()`) e do `InteractableDebugView` do herói |
| **Tamanho dos painéis de depuração**: Minúsculo / Pequeno / Normal / Grande | `interface/debug_panel_size` | Normal | `DebugPanelStyle.size` do `default_style.tres` compartilhado: todos os painéis de depuração da demo (14, 15, 19 ou 24 px da tela) |

**Escala da interface** redimensiona todos os elementos 2D do HUD, avisos, tela de carregamento e janelas sem tocar na
viewport 3D (100% é o tamanho original); os painéis de depuração mantêm o próprio tamanho (**Tamanho dos painéis de
depuração**). Arrastar o controle deslizante aplica ao soltar o mouse para não deslocar o controle sob o cursor;
ajustes por teclado e roda do mouse aplicam-se imediatamente.

Uma segunda flag salva, `interface/language_chosen`, registra se um idioma da interface já foi escolhido na primeira
execução (ou alterado manualmente em **Interface → Idioma**). **Redefinir tudo** redefine `interface/language` para
inglês preservando `interface/language_chosen`, para que o seletor inicial de idioma não reapareça.

## Exibição

| Configuração | Chave | Padrão | Aplicado a |
|---|---|---|---|
| **Tela cheia** | `display/fullscreen` | Desligado | `DisplayServer.window_set_mode()` |
| **Limite de FPS**: 24, 30, 60, 120, 240, Sem limite | `display/max_fps` | Sem limite | `Engine.max_fps` |
| **Sincronização vertical (V-Sync)** | `display/vsync` | Desligado | `DisplayServer.window_set_vsync_mode()` |
| **Interpolação de física (personagem e câmera)** | `display/physics_interpolation` | Ligado | `SceneTree.physics_interpolation` |
| **Contorno da silhueta atrás de obstáculos** | `display/silhouette_outline` | Ligado | `OccludedSilhouette.outline_enabled` |

**Tela cheia** fica desabilitada quando o jogo roda integrado na aba **Game** (Jogo) do editor ou em sua janela
flutuante (**Make Game Workspace Floating on Next Play** / Abrir Aba de Jogo em uma Nova Janela na Próxima Execução),
pois o editor controla essa janela. Para testar tela cheia a partir do editor, desative **Embed Game on Next Play**
(Integrar Jogo na Próxima Execução) no menu de opções da aba **Game** (Jogo) para abrir o jogo em uma janela separada.

Quando o V-Sync está ativado, qualquer limite de FPS igual ou superior à taxa de atualização do monitor é ignorado para
evitar que o limitador da engine concorra com o V-Sync e derrube quadros abaixo da taxa do monitor.

Com a interpolação de física desativada, o personagem e a câmera avançam em degraus visíveis a 60 Hz
(`get_global_transform_interpolated()` devolve a posição do último tick). Em monitores acima de 60 Hz, isso parece
entrecortado e gera oscilação visível nas curvas porque a câmera atualiza a cada quadro enquanto o corpo avança apenas a
cada tick de física.

## Gráficos

Os padrões coincidem com as configurações iniciais de renderização do projeto. As mudanças são aplicadas em tempo real
enquanto o jogo permanece pausado atrás da janela transparente.

| Configuração | Chave | Padrão | Aplicado a |
|---|---|---|---|
| **Suavização da geometria (MSAA)**: Desligado, 2×, 4×, 8× | `graphics/msaa` | 4× | `Viewport.msaa_3d` raiz |
| **Suavização em espaço de tela**: Desligado, FXAA, SMAA | `graphics/screen_aa` | Desligado | `Viewport.screen_space_aa` raiz |
| **Suavização temporal (TAA)** | `graphics/taa` | Desligado | `Viewport.use_taa` raiz (bloqueado com FSR 2.2) |
| **Escala de renderização 3D** 50…200% | `graphics/render_scale` | 100% | `Viewport.scaling_3d_scale = value / 100` raiz |
| **Escalonamento de resolução**: Bilinear, FSR 1.0, FSR 2.2 | `graphics/upscaler` | Bilinear | `Viewport.scaling_3d_mode` raiz |
| **Nitidez do FSR** 0…100% | `graphics/sharpness` | 90% | `Viewport.fsr_sharpness = 2 − value / 50` raiz (bloqueado com Bilinear) |
| **Limiar LOD das malhas** 0…8 px ("Detalhamento máximo" em 0) | `graphics/mesh_lod` | 1 px | `Viewport.mesh_lod_threshold` raiz |
| **Ativar sombras do sol** | `graphics/shadows` | Ligado | `DirectionalLight3D.shadow_enabled` do sol do nível |
| **Resolução do mapa de sombras**: 512…8192 | `graphics/shadow_size` | 4096 | `RenderingServer.directional_shadow_atlas_set_size()` |
| **Filtragem de sombras**: Duras…Ultra | `graphics/shadow_filter` | Ultra | `RenderingServer.directional_soft_shadow_filter_set_quality()` |
| **Distância das sombras** 10…150 m | `graphics/shadow_distance` | 70 m | `DirectionalLight3D.directional_shadow_max_distance` do sol do nível |
| **Mesclar cascatas de sombras** | `graphics/shadow_blend_splits` | Desligado | `DirectionalLight3D.directional_shadow_blend_splits` do sol do nível |
| **Início do esmaecimento das sombras** 0…100% | `graphics/shadow_fade_start` | 80% | `DirectionalLight3D.directional_shadow_fade_start = value / 100` do sol do nível |
| **Qualidade do SSAO**: Muito baixa…Ultra | `graphics/ssao_quality` | Média | `RenderingServer.environment_set_ssao_quality()` |
| **Intensidade do SSAO** 0…4 | `graphics/ssao_intensity` | 2,00 | `Environment.ssao_intensity` do nível |
| **Reflexos em espaço de tela (SSR)** | `graphics/ssr` | Desligado | `Environment.ssr_enabled` do nível |
| **Iluminação indireta em espaço de tela (SSIL)** | `graphics/ssil` | Desligado | `Environment.ssil_enabled` do nível |
| **Reduzir faixas em gradientes** | `graphics/debanding` | Desligado | `Viewport.use_debanding` raiz |
| **Ativar névoa volumétrica** | `graphics/volumetric_fog` | Desligado | `Environment.volumetric_fog_enabled` do nível |
| **Densidade da névoa volumétrica** 0…0,2 | `graphics/volumetric_fog_density` | 0,050 | `Environment.volumetric_fog_density` do nível |

Como o FSR 2.2 inclui suavização temporal, **TAA** fica bloqueado enquanto FSR 2.2 está selecionado e restaura seu
estado anterior ao trocar de volta. Escalas de renderização acima de 100% usam superamostragem Bilinear (aumentar a
escala acima de 100% muda FSR para Bilinear, e selecionar FSR limita a escala a 100%); **Nitidez do FSR** só destrava
sob FSR. Os controles de sombra ficam bloqueados com as sombras do sol desligadas, qualidade e intensidade do SSAO
bloqueiam quando **Oclusão de ambiente (SSAO)** está desligado em **Imagem**, e a densidade da névoa volumétrica
bloqueia quando a névoa volumétrica está desligada. Efeitos sem suporte no renderizador ativo (Mobile ou Compatibility)
ficam bloqueados com uma nota explicativa, preservando os valores salvos para o Forward+.

**Distância das sombras** também desloca os limites entre cascatas; **Mesclar cascatas de sombras** suaviza as emendas
com custo extra de GPU e um pouco menos de detalhe nas sombras. **Início do esmaecimento das sombras** controla o
desaparecimento perto da distância máxima (80% esmaece ao longo dos últimos 20% do alcance, valores menores alongam o
esmaecimento e 100% corta de forma seca). Ambos acompanham o sol do nível ativo nas transições, mantêm as escolhas
salvas ao viajar e voltam aos valores configurados do nível ao redefinir.

## Imagem

**Predefinição de iluminação** alterna entre **Clássico (1.3.0)** e **Atual** (padrão, usando a iluminação configurada
da 2.0.0). **Clássico (1.3.0)** restaura o céu, a luz ambiente, a névoa e o mapeamento de tons da 1.3.0 com brilho do
sol em 1,1. Mudar de predefinição restaura os ajustes de imagem dela; modificações manuais feitas depois persistem entre
reinícios e trocas de nível independentemente das opções em **Gráficos**.

A raiz `WorldLighting` de cada nível (`shared/world/lighting/world_lighting.gd`) identifica seu `WorldEnvironment` e
`Sun`. `DemoImageSettings` (`gdscript/demo/image_settings_applier.gd`) clona uma cópia privada do ambiente (incluindo
céu e correção de cor) antes de aplicar preferências do usuário, preservando intactas as predefinições `.tres`
compartilhadas. Defina `DemoImageSettings.use_saved_settings = false` para manter a iluminação configurada na cena.

| Configuração | Chave | Padrão (ambos os níveis da demo) | Aplicado a |
|---|---|---|---|
| **Predefinição de iluminação**: Clássico (1.3.0), Atual | `image/lighting_preset` | Atual | Base de iluminação (`0` = Clássico, `1` = Atual) |
| **Exposição** 0,05…3 | `image/exposure` | 0,95 | `Environment.tonemap_exposure` |
| **Contraste** 0,5…2 | `image/contrast` | 0,99 | `Environment.adjustment_contrast` |
| **Saturação** 0…3 | `image/saturation` | 1,35 | `Environment.adjustment_saturation` |
| **Brilho** | `image/glow` | Ligado | `Environment.glow_enabled` |
| **Intensidade do brilho** 0…1 | `image/glow_intensity` | 0,15 | `Environment.glow_intensity` (bloqueado enquanto Brilho está desligado) |
| **Oclusão de ambiente (SSAO)** | `image/ssao` | Ligado | `Environment.ssao_enabled` |
| **Brilho do sol** 0…5 | `image/sun_energy` | 1,50 | `DirectionalLight3D.light_energy` do sol do nível |
| **Luz nas sombras** 0…3 | `image/ambient_energy` | 0,80 | `Environment.ambient_light_energy` |
| **Ativar névoa** | `image/fog` | Ligado | `Environment.fog_enabled` |
| **Densidade da névoa** 0…0,04 | `image/fog_density` | 0,0040 | `Environment.fog_density` (bloqueado enquanto névoa está desligada) |

**Gráficos** e **Imagem** ocultam o escurecimento de fundo modal para que mudanças visuais possam ser avaliadas
diretamente. A tabela mostra os valores de **Atual**. **Redefinir tudo** seleciona **Atual** e restaura os valores de
renderização do projeto e do nível. **Contraste** e **Saturação** também funcionam em **Clássico (1.3.0)**: valores
não neutros ativam o ajuste de cor dessa predefinição, e valores neutros restauram seu processamento original. Valores
fora dos limites editados manualmente em `user://settings.cfg` são limitados aos intervalos válidos, e opções
desconhecidas voltam aos padrões.

## Som

| Configuração | Chave | Padrão | Aplicado a |
|---|---|---|---|
| **Volume** 0…100% ("mudo" em 0) | `sound/volume` | 100% | Volume do barramento de áudio `Master` (`0` silencia o barramento) |
| **Passos** | `sound/footsteps` | Ligado | `CharacterSounds.footsteps_enabled` |
| **Pulo e aterrissagem** | `sound/jump` | Ligado | `CharacterSounds.jump_enabled` |
| **Arranque e corrida rápida** | `sound/sprint` | Desligado | `CharacterSounds.sprint_enabled` (padrão do script: `true`) |

## Rede

Exibida apenas quando a demo em rede opcional e o addon `network` estão presentes no projeto (caso contrário, a aba
se oculta automaticamente).

| Configuração | Chave | Padrão | Aplicado a |
|---|---|---|---|
| **Criptografar conexões de rede (DTLS)** | `network/dtls_enabled` | Desligado | Criptografia de `ENetTransport` de servidor e cliente via `DemoNetTls` |

Ativar **Criptografar conexões de rede (DTLS)** cria um certificado autoassinado local (`user://net_dtls.key` e
`user://net_dtls.crt`) caso ainda não exista um. **Configurar criptografia** / **Recriar certificado** cria ou gera
novamente o certificado sob demanda e informa qualquer erro de arquivo ou permissão diretamente na aba. As alterações
valem para a próxima conexão de rede ou inicialização do servidor.

Uma segunda flag salva, `network/dtls_prompted`, registra se o aviso de criptografia na primeira execução do
inicializador já foi respondido; **Redefinir tudo** preserva `network/dtls_prompted` para que um aviso recusado
nunca reapareça.

## Atualizações

| Configuração | Chave | Padrão | Aplicado a |
|---|---|---|---|
| **Ativar verificação automática** | `updates/automatic_check` | Desligado | Verifica se há uma versão estável mais nova ao iniciar e ao ativar |

Exibe `application/config/version` e permite que **Verificar nova versão** consulte o GitHub Releases e a Godot Asset
Store. Se houver uma versão estável mais recente, a aba mostra a versão com sua data de lançamento, um botão que abre
sua página de download (a da Store quando a Store tem uma versão mais nova, senão a do GitHub) e um marcador na aba.
Nenhuma telemetria é enviada, e a verificação automática não roda dentro do editor. `UiRoot/UpdateChecker`
(`gdscript/updates/update_checker.gd`) persiste entre aberturas da janela para que verificações em andamento concluam em
segundo plano.

## Configurações dependentes

Opções sem efeito enquanto a opção pai estiver desligada ficam esmaecidas e bloqueadas automaticamente: redução de
velocidade no recuo sem **Lateral**, **Destacar objeto próximo para E** em **Somente mouse**, altura do pulo sem
**Pulo**, subopções de corrida rápida sem **Corrida rápida**, duração do fôlego sem **Cansaço na corrida rápida**,
tempos e alvos de pitch/altura do acompanhamento da câmera sem seus interruptores, e áudio de passos durante a
flutuação.

---

*Esta página corresponde ao Iso & Orbit 2.0.1.*

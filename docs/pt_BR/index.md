<!-- translation of docs/en/index.md @ 798dd2371bfc -->
# Documentação

[English](../en/index.md) · [Español](../es/index.md) · [日本語](../ja/index.md) · **Português (Brasil)** · [Русский](../ru/index.md) · [Türkçe](../tr/index.md) · [简体中文](../zh_CN/index.md)

> Esta é uma tradução do [original em inglês](../en/index.md).
> Onde houver diferenças, a versão em inglês é a correta.

O Iso & Orbit oferece um controlador de personagem com movimento por clique e uma câmera orbital para RPGs isométricos
e de visão superior. Inclui uma demo de três níveis para jogar solo ou em rede. O framework foi testado no Godot 4.7.2
e 4.8. Para uma visão geral, comece pelo [README](../../README.pt_BR.md).

A documentação em inglês é mantida primeiro e serve como referência para as traduções, que podem ficar defasadas em
relação a ela.

## Primeira integração funcional

1. [Execute a demo](getting-started.md) para testar os controles padrão e os níveis de demonstração.
2. [Transfira o herói da demo](integration.md#transferindo-o-herói-da-demo-para-o-seu-projeto) para um nível de teste
   mínimo no seu projeto. Conclua a cópia de arquivos, o **Input Map** (Mapa de Entrada) e a malha de navegação antes de
   personalizar o personagem.
3. [Escolha uma configuração](configurations.md): órbita manual, movimento com mouse guiado por caminho ou exploração
   com câmera em acompanhamento.
4. Use as referências de [Locomoção](systems/locomotion.md), [Entrada](systems/input.md) e [Câmera](systems/camera.md)
   para ajustar propriedades individuais, e [Personagens](systems/characters.md) para substituir o modelo ou conectar
   efeitos visuais.

## Índice da documentação

Escolha um tópico abaixo. Os guias de configuração de cada addon independente vêm logo após as referências de sistemas.

### Início

- [Primeiros passos](getting-started.md): requisitos, abertura e execução da demo (solo e em rede) e execução da suíte
  de testes.
- [Controles](controls.md): referência completa de mouse e teclado, clique com BEM vs. segurar BEM, modos BDM + WASD,
  controles da câmera e avisos de ação.
- [Configurações](settings.md): cada opção da janela interna **Configurações (F10)**, sua chave salva, seu padrão e a
  propriedade do nó controlada por ela.
- [Configurações do herói](configurations.md): como padrões de script, substituições de cena e configurações salvas
  interagem, caminhos exatos dos nós e três perfis prontos.
- [Editando cenas no editor](editor_authoring.md): referências de nós, avisos de configuração, pré-visualização da
  câmera no editor, objetos sólidos redimensionáveis, rotas de patrulha e verificações no editor.

### Código

- [Migrando de 1.3.0 para 2.0.0](migration-2.0.md): adicionando `NavigationMoverDrive`, atualizando cenas e código
  copiados e adotando as novas APIs da 2.0.0.
- [Arquitetura](architecture.md): hierarquia da cena, fluxo de dados ao longo de um tick de física, fronteiras entre
  pacotes e decisões de projeto.
- [Usando no seu projeto](integration.md): tabela de dependências dos addons, câmera isolada, corpo pronto,
  transferência completa do herói, corpos próprios e NPCs.
- [Configuração do projeto](project-setup.md): camadas de física, ações do **Input Map** (Mapa de Entrada), grupos de
  nós, autoloads e **Project Settings** (Configurações do Projeto) esperados pelos componentes.

### Sistemas

- [Locomoção](systems/locomotion.md): `LocomotionSettings`, `GroundMotion`, `NavigationMover`, `PatrolController`,
  `CharacterDrive`, `GroundCharacter`, sinais e consultas de estado (incluindo superfícies do chão e
  `CharacterMonitor`), degraus, encostas, pulo, `FallSettings`, fôlego, `LedgeGuard` e replays/réplicas de rede.
- [Câmera](systems/camera.md): `OrbitCameraRig` (órbita com BDM, curva de zoom da roda do mouse, acompanhamento
  automático) e `CameraArm` (colisão, aproximação sob oclusão e transparência gradual de perto).
- [Entrada](systems/input.md): `PointClickMoveInput` (clique/segurar BEM, olhar em volta com BDM, BDM + WASD,
  comportamento do cursor) e `CharacterActionInput`.
- [Personagens](systems/characters.md): modelos e equipamentos independentes, dez aparências do herói
  (`CharacterAppearance`), `HandSway`, `CharacterHover` e `OccludedSilhouette`.
- [Áudio](systems/audio.md): `CharacterSounds` e assets de áudio sintetizados.
- [UI](systems/ui.md): pilha de janelas `UiRoot`, janela de configurações, widgets do HUD, variações de tema e
  traduções.
- [Mundo e navegação](systems/world-and-navigation.md): níveis da demo, locais e NPCs, materiais de superfície e
  texturas pré-calculadas, a montanha e geração da malha de navegação.
- [Níveis](systems/levels.md): estrutura principal do jogo, `LevelHost`, `LoadingScreen`, `LevelPortal`, `SpawnPoint`,
  `PlayableHero` e Ilha Solitária.

### Guias de configuração dos addons

- [Componentes de clicar para mover](../../addons/iso_orbit/click_to_move/README.pt_BR.md)
- [Personagem terrestre](../../addons/iso_orbit/ground_character/README.pt_BR.md)
- [Clicar para mover → personagem
  terrestre](../../addons/iso_orbit/adapter_click_to_move_to_ground_character/README.pt_BR.md)
- [Interagíveis](../../addons/iso_orbit/interactables/README.pt_BR.md)
- [Clicar para mover → interagíveis](../../addons/iso_orbit/adapter_click_to_move_to_interactables/README.pt_BR.md)
- [Cursores](../../addons/iso_orbit/cursors/README.pt_BR.md)
- [Jogo em rede](../../addons/iso_orbit/network/README.pt_BR.md)
- [Personagem terrestre → rede](../../addons/iso_orbit/adapter_ground_character_to_network/README.pt_BR.md)
- [Níveis → rede](../../addons/iso_orbit/adapter_levels_to_network/README.pt_BR.md)
- [Câmera orbital](../../addons/iso_orbit/orbit_camera/README.pt_BR.md)
- [Silhueta sob oclusão](../../addons/iso_orbit/occluded_silhouette/README.pt_BR.md)
- [Pontos de interesse](../../addons/iso_orbit/points_of_interest/README.pt_BR.md)
- [Telas de interface](../../addons/iso_orbit/ui_screens/README.pt_BR.md)
- [Painéis de depuração](../../addons/iso_orbit/debug_panels/README.pt_BR.md)
- [Transições de nível](../../addons/iso_orbit/levels/README.pt_BR.md)

### Manutenção

- [Testes](testing.md): executando a suíte de testes headless, cobertura por suíte e criação de novas verificações.
- [Problemas conhecidos](known-issues.md): limitações atuais, peculiaridades da engine e soluções alternativas.
- [Glossário](glossary.md): termos canônicos usados no código e na documentação.
- [Roteiro](roadmap.md): trabalhos planejados para o futuro.

---

*Esta página corresponde ao Iso & Orbit 2.0.1.*

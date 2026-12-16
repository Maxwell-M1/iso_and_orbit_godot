<!-- translation of docs/en/editor_authoring.md @ 2ff0310b150e -->
# Editando cenas no editor

> Esta é uma tradução do [original em inglês](../en/editor_authoring.md).
> Onde houver diferenças, a versão em inglês é a correta.

[← Índice da documentação](index.md)

As cenas do projeto foram concebidas para edição direta no editor do Godot. Os componentes conectam-se a nós irmãos por
propriedades no **Inspector** (Inspetor), reportam configurações inválidas como avisos de configuração em tempo real no
painel **Scene** (Cena) e pré-visualizam o enquadramento inicial, modelos de personagens, placas de portais e tamanhos
de objetos sólidos diretamente na viewport 3D. As pré-visualizações do editor nunca são salvas em arquivos `.tscn`,
por isso nunca aparecem nos diffs do git.

## Vínculos e avisos

Os componentes ligam-se a nós colaboradores por propriedades exportadas (`PlayableHero.character`,
`GroundCharacter.drive`, `OccludedSilhouette.target`, etc.) — arraste um nó do painel **Scene** (Cena) para o campo no
**Inspector** (Inspetor) para vinculá-lo. Sempre que uma referência obrigatória estiver vazia, um nó estiver no lugar
errado (como um `NavigationMover` que não esteja diretamente sob seu corpo ou um `LevelPortal` sem `target_level`) ou
faltar uma ação no **Input Map** (Mapa de Entrada), um ícone de aviso aparece ao lado do nó no painel **Scene** (Cena);
passe o mouse sobre o ícone para ler a causa. Os avisos atualizam em tempo real conforme você edita propriedades, muda
pais de nós, altera curvas de patrulha ou ajusta `LedgeGuard.max_drop` e `FallSettings` — sem recarregar a cena.

Como esses scripts de componentes são scripts `@tool`, eles executam validação e pré-visualizações no editor sem rodar
entrada de jogabilidade, física ou temporizadores, e sem modificar dados salvos da cena.

## O nível inicial

`gdscript/main.tscn` contém `Levels` (`LevelHost`) com `World` como filho e `Levels.initial_level` definido como
`World`. Se `initial_level` estiver vazio, `LevelHost` escolhe seu primeiro filho `Node3D`; se houver vários filhos 3D
com `initial_level` vazio, um aviso de configuração aparece no painel **Scene** (Cena) (veja
[Níveis](systems/levels.md)).

## A câmera no editor

`Hero/CameraRig` pré-visualiza a visão inicial da câmera ao vivo na viewport 3D: posicionada `focus_height` acima de
`target`, girada para `start_yaw` e com inclinação vertical da câmera (pitch) e distância definidas por `start_zoom`,
com `CameraArm` colocando `Camera3D` nessa distância. Edite essas propriedades no **Inspector** (Inspetor) para
enquadrar a tomada inicial imediatamente.

Como a jogabilidade controla a transformação do suporte, a transformação de `Camera3D` e o `length` do braço (sob um
suporte) a cada quadro, eles se comportam como pré-visualizações somente leitura no editor: movimentos manuais retornam
à posição calculada, `CameraArm.length` é somente leitura sob um suporte, e salvar preserva os valores originais da cena
para que pré-visualizações nunca entrem nos diffs. Um suporte sem `target` mantém a posição definida no editor e
pré-visualiza apenas a rotação horizontal.

Para definir como a roda do mouse abaixa e eleva a câmera, use o editor de enquadramento acima de **Framing** no
**Inspector** (Inspetor) do suporte: seu controle deslizante **Path from the top** (Trajeto a partir do topo) move esta
pré-visualização ao longo do trajeto da câmera enquanto você edita as curvas de pitch e distância de um perfil de
enquadramento (veja [O editor de enquadramento](systems/camera.md#o-editor-de-enquadramento)). O cenário de
enquadramento `gdscript/player/framing_stand/framing_stand.tscn` posiciona objetos de tamanho conhecido ao longo da
visão da câmera para isso, e **Cinematic Preview** (Visualização Cinemática) no menu **Perspective** (Perspectiva) da
viewport 3D mostra a visão pela câmera.

## Configurações vindas da janela de configurações

Na demo, `SettingsApplier` aplica as preferências salvas de `user://settings.cfg` sobre os valores definidos na cena,
enquanto os valores da cena funcionam como padrão base para chaves não alteradas e para **Redefinir tudo**. Ao ajustar
nós do herói no **Inspector** (Inspetor), desative `SettingsApplier.use_saved_settings` (e
`DemoImageSettings.use_saved_settings` para iluminação do nível) para que as configurações salvas do usuário não
sobrescrevam suas edições da cena ao iniciar. `GameSettings` continua aplicando as preferências de engine e
renderização (veja [Configurações](settings.md)).

## Objetos sólidos

Um objeto sólido é uma cena cuja raiz é `StaticProp` (`StaticBody3D` com `shared/world/props/static_prop.gd`). Suas
malhas visíveis e nós `CollisionShape3D` são filhos agrupados para que um clique com BEM na viewport 3D selecione o
objeto inteiro:

- **Mova-o** arrastando a raiz `StaticProp`.
- **Redimensione-o** por `dimensions` no **Inspector** (Inspetor) (em metros nos eixos locais), escalando malhas e
  formas de colisão juntas. Deixar um eixo em `0` mantém o tamanho original (por exemplo, aumente apenas Y para alongar
  uma coluna). Não escale a raiz nem os nós filhos — escalar a raiz dispara um aviso de configuração.
- **Alinhe as seções da cerca** fazendo coincidir o marcador `End` de uma seção com o marcador `Start` da próxima. Um
  `Marker3D` que seja filho direto da raiz do objeto acompanha as alterações de `dimensions` sem afetar o tamanho
  original do objeto.
- **Altere o material** com `surface_material` se as malhas não tiverem materiais próprios. Para modelos importados,
  deixe o campo vazio e escolha uma cena com o acabamento desejado, como `trees/oak_autumn.tscn`. Para criar um novo
  acabamento, siga as [regras de importação de modelos](../../shared/README.pt_BR.md#princípios-básicos).

Áreas de interação (`Interactable`, `LevelPortal`, `PointOfInterest`) preservam seu próprio alcance configurado: suas
formas não contam para o tamanho natural do objeto, e `dimensions` não as redimensiona. Coloque-as fora de ramos visuais
móveis. A alavanca e o braseiro da demo seguem o mesmo contrato de objeto inteiro: suas formas sólidas pertencem aos
próprios prefabs, e o nível define apenas sua posição e `Lever.brazier`.

As cenas compartilhadas de objetos ficam em `shared/world/props/`: `solid_box.tscn` (paredes, caixas, plataforma,
rampa), `campfire.tscn`, `barrel/barrel.tscn`, `house/house.tscn`, `well/well.tscn`, `tent/tent.tscn`,
`trees/grove_tree.tscn` (mais árvores da floresta e arbusto em `trees/`), `stones/*.tscn`,
`signal_fire/signal_fire.tscn` e `teleport_pad/teleport_pad.tscn` (o arbusto não tem colisão).

Selecione a raiz de `StaticProp` para alterar o tamanho de uma única instância. Editar a cena do objeto atualiza
todas as instâncias. A geometria exclusiva de cada nível fica na pasta dele (`shared/world/levels/world/` ou
`shared/world/levels/island/`). As malhas do labirinto de cercas vivas têm tamanhos fixos porque o shader da folhagem
precisa de vértices a cada 25 cm.

Editar peças filhas dentro de um `StaticProp` atualiza seus limites naturais automaticamente (eixos com `dimensions = 0`
adotam o novo tamanho; eixos diferentes de zero preservam o tamanho-alvo). Ao criar um novo `StaticProp`, selecione sua
raiz e clique no botão **Group Selected Node(s)** (Agrupar Nó(s) Selecionado(s)) na **barra de ferramentas da viewport
3D** para que cliques na viewport selecionem o objeto inteiro. O redimensionamento cria cópias de formas por instância
ao carregar/iniciar sem sujar a cena salva; esferas e cápsulas esticadas de forma não uniforme convertem-se em formas
convexas esticadas.

Mantenha partes animadas sob um `Node3D` âncora simples para que `StaticProp` redimensione a âncora em vez de um nó
animado (por exemplo, `CrystalAnchor/Crystal` no Pico dos Ventos e `HandleAnchor/Handle` na alavanca).

Sempre que adicionar, mover, redimensionar ou excluir um objeto com colisão, gere novamente a malha de navegação (veja
[Regenerando a malha de navegação](systems/world-and-navigation.md#regenerando-a-malha-de-navegação)).

## Patrulhas

Para editar a patrulha do Cavaleiro no Vale Verde, abra `shared/world/levels/world/world.tscn` e selecione
`Routes/KnightPatrol` (`Path3D`) no painel **Scene** (Cena). Edite a curva na viewport 3D com as ferramentas de curva do
Godot: para arredondar uma quina, clique em **Select Control Points** (Selecionar Pontos de Controle) na **barra de
ferramentas da viewport 3D** e arraste a partir de um ponto segurando Shift para puxar alças Bézier. Mantenha a curva
afastada das cercas vivas por aproximadamente a largura do personagem, porque a patrulha guia diretamente ao longo da
curva sem busca de caminho. `NavigationRegion3D/Characters/Knight` (`gdscript/npc/knight_patrol.tscn`) referencia a
curva pela propriedade **Route**; o deslocamento do ponto de descanso até o ponto 0 e a volta usam busca de caminho. Na
Ilha Solitária, `island_patrol.tscn` segue `Routes/IslandPatrol`. Uma rota vazia ou um `Path3D` colocado dentro do
personagem exibe um aviso de configuração na raiz da patrulha.

No editor, `PatrolActor` pré-visualiza seu modelo e nome sobre a cabeça sem gravá-los na cena. Configure **Model
Scene**, **Speaker Name** e **Blocked Line** na raiz pelo **Inspector** (Inspetor). Para ajustar o comportamento da
patrulha, clique com BDM na instância no painel **Scene** (Cena), ative **Editable Children** (Filhos Editáveis),
selecione `Character/PatrolController` e edite **Cycle Wait** (10 s), **Waypoint Wait**, **Blocked Delay** (2,5 s para o
Cavaleiro), **Blocking Distance** (1 m) e **Blocking Angle** (25°); veja
[PatrolController](systems/locomotion.md#patrolcontroller-percorrendo-uma-rota).

## Alavanca, braseiro e barco

Os prefabs da alavanca e do braseiro são `shared/world/levels/world/brazier/brazier_lever.tscn` e `start_brazier.tscn`;
seus scripts e o barco (`boat.tscn`) ficam em `gdscript/things/`. No Vale Verde, `Things/Lever.brazier` aponta para
`Things/Brazier`. O `Interactable` da alavanca (`addons/iso_orbit/interactables/`) define `prompt_text`, `user_group`,
`cursor_shape` e `interaction_range` (ou `proximity_area`), enquanto seu filho `ClickShape` define o volume de clique e
foco. Defina os valores iniciais de `on` e `lit` no **Inspector** (Inspetor; a animação da alavanca e as mudanças de
chama/luz ocorrem em execução sem alterar o prefab no editor).

Na Ilha Solitária, `Things/Boat.route` aponta para `Routes/BoatRoute` (`Path3D`). Mantenha a curva fechada para circuito
contínuo; configure `speed` (m/s) e `progress` inicial (m ao longo da curva). O filho `Sailing` avança o progresso
durante o jogo; o barco é apenas visual e não tem colisão.

## Verificando as ferramentas do editor

O script headless `tests/run_checks.gd` exercita apenas a jogabilidade; o comportamento `@tool` do editor tem sua
própria cena de testes no editor. Abra `tests/editor_tool_checks.tscn` no Godot, selecione sua raiz no painel **Scene**
(Cena) e clique em **Run Checks** no **Inspector** (Inspetor). Os resultados aparecem em **Status** e **Results** (sem
serem salvos na cena), em **Output** (Saída) e em `.godot/editor_tool_checks/results.json`. Cenas temporárias são
gravadas apenas dentro de `.godot/editor_tool_checks/` (limpa a cada execução), deixando intactas todas as cenas
do projeto e configurações do usuário (veja [Verificações no editor](testing.md#verificações-no-editor)).

---

*Esta página corresponde ao Iso & Orbit 2.0.1.*

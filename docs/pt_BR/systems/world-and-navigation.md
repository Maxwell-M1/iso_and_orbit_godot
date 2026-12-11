<!-- translation of docs/en/systems/world-and-navigation.md @ 88c19037f04e -->
# Mundo e navegação

[← Índice da documentação](../index.md)

> Esta é uma tradução do [original em inglês](../../en/systems/world-and-navigation.md). Onde houver diferenças, a
> versão em inglês é a correta.

A demo começa no Vale Verde (`shared/world/levels/world/world.tscn`). Uma trilha de terra leva do braseiro inicial ao
Círculo Antigo, cuja abertura entre colunas enquadra a torre de sinais na encosta; a plataforma de teletransporte de
cristal ao lado do círculo leva à Ilha Solitária. Veja [Os níveis da demo](levels.md#os-níveis-da-demo) para o arranjo
de viagem entre níveis.

## Camadas de física e navegação

Obstáculos são nós `StaticBody3D` na camada de física 1 (`world`), personagens em movimento ficam na camada 2
(`characters`), bloqueadores exclusivos da câmera ficam na camada 3 (`camera`), muros perimetrais invisíveis ficam na
camada 4 (`bounds`) e volumes clicáveis de interagíveis ficam na camada 5 (`interactables`); veja
[Camadas de física](../project-setup.md#camadas-de-física). As malhas de navegação são geradas
a partir de colisores da camada 1 (mais a camada 4 na Ilha Solitária) com raio de agente de 0,5 m — mais largo que a
cápsula de 0,35 m do herói — para que as rotas passem com folga confortável pelos cantos.

| Grupo → propriedade no Inspector (Inspetor) | Propriedade de script | Valor na demo | Motivo |
|---|---|---|---|
| **Agents → Radius** | `agent_radius` | `0.5 m` | Mantém os caminhos afastados dos cantos ao redor da cápsula de 0,35 m |
| **Agents → Height** | `agent_height` | `1.75 m` | Valor pré-gerado da demo; use pelo menos a altura completa da cápsula (`1.8 m`) em novos níveis com tetos |
| **Agents → Max Climb** | `agent_max_climb` | `0.3 m` (12 células) | Coincide com `GroundCharacter.max_step_height` |
| **Agents → Max Slope** | `agent_max_slope` | `40°` | Abaixo de `floor_max_angle` (45°), mantendo paredes íngremes da montanha fora da malha |
| **Cells → Cell Height** | `cell_height` | `0.025 m` | Resolução vertical fina para escadas; deve coincidir com `navigation/3d/default_cell_height` |
| **Cells → Cell Size** | `cell_size` | `0.25 m` | Resolução horizontal da geração; deve coincidir com `navigation/3d/default_cell_size` |
| **Geometry → Parsed Geometry Type** | `geometry_parsed_geometry_type` | `Static Colliders` | Gera a partir de colisores físicos (incluindo muros invisíveis sem malha) em vez de malhas visuais |
| **Geometry → Collision Mask** | `geometry_collision_mask` | Camada 1 (ilha: 1 e 4) | Inclui obstáculos do mundo e limites da ilha; exclui personagens em movimento |
| **Geometry → Source Geometry Mode** | `geometry_source_geometry_mode` | `Group With Children` (Vale Verde) / `Root Node Children` (ilha) | O Vale Verde marca `World` em `navigation_mesh_source_group` para que adereços interativos sólidos ao lado de `NavigationRegion3D` também sejam gerados |
| **Filters → Walkable Low Height Spans** | `filter_walkable_low_height_spans` | **Off** na demo | Ative (**On**) em novos níveis com tetos para excluir espaços mais baixos que **Agents → Height** |

**Mantenha a navegação alinhada à física:** defina **Agents → Max Climb** não maior que
`GroundCharacter.max_step_height` (0,3 m) e **Agents → Max Slope** não mais íngreme que
`CharacterBody3D.floor_max_angle` (40° contra 45°), e então regenere a malha. Como a rasterização em voxels arredonda a
geometria aos limites das células, teste sempre no jogo o degrau subível mais alto e o menor ressalto proibido (a demo
verifica escadas de 0,2 m e rejeita um bloco de 0,4 m). Células verticais finas de 0,025 m tornam essas diferenças de
altura bem nítidas.

Em novos níveis com tetos, defina **Agents → Height** pelo menos igual à altura completa da cápsula (1,8 m), ative
**Filters → Walkable Low Height Spans** e inclua colisores de teto na geração. Lembre-se de que `CharacterHover` eleva o
modelo visual acima da cápsula, portanto verifique separadamente a folga visual sob tetos. Se redimensionar o raio da
cápsula, atualize **Agents → Radius**, teste corredores estreitos e regenere a malha.

Mantenha sempre o mapa de navegação e toda `NavigationMesh` sincronizados em **Cell Height** (`0.025 m` em
**Project → Project Settings → General → Navigation → 3D** (Projeto → Configurações do Projeto → Geral → Navegação → 3D)
→ **Default Cell Height**) e **Cell Size** (`0.25 m`, `default_cell_size`). Veja a
[documentação de NavigationMesh do Godot](https://docs.godotengine.org/en/stable/classes/class_navigationmesh.html) para
detalhes sobre voxelização.

Uma `NavigationMesh` gerada fica ligeiramente acima do piso físico; `NavigationMover` acompanha pontos de rota no plano
horizontal XZ enquanto a física governa a altura vertical. Camadas de física filtram as entradas da geração, enquanto as
camadas de navegação de `NavigationRegion3D` e `NavigationMover.navigation_layers` filtram consultas de caminho em tempo
de execução.

Quando não existe caminho, `NavigationMover` recua para movimento em linha reta; um alvo inacessível também pode gerar
um caminho parcial que para antes do ponto clicado. Antes de ajustar parâmetros de movimento, inspecione a malha via
**Debug → Visible Navigation** (Depuração → Navegação Visível) na barra de menus do editor e ative
**Configurações (F10) → Interface → Linha do caminho do personagem** no jogo (veja
[NavigationMover](locomotion.md#navigationmover)).

## Regenerando a malha de navegação

Cada nível armazena sua `NavigationMesh` pré-gerada diretamente dentro da sua cena
(`shared/world/levels/world/world.tscn` e `shared/world/levels/island/island.tscn`); o jogo não gera malhas em tempo de
execução. Sempre que modificar a geometria de um nível, regenere sua malha. O Vale Verde usa **Group With Children**
(`navigation_mesh_source_group` em `World`) para incluir adereços sólidos fora de `NavigationRegion3D`; a Ilha Solitária
usa **Root Node Children** com as camadas 1 e 4.

**Quando regenerar:** após adicionar, mover, excluir ou redimensionar qualquer colisor na camada 1 (`world`) — pedras,
caixotes, muros, árvores, instâncias de `StaticProp` (inclusive edições em `dimensions`), NPCs parados ou terreno — e na
Ilha Solitária após editar muros da camada 4 (`bounds`). Não é necessário regenerar para edições puramente visuais,
bloqueadores da camada 3 (`camera`), personagens móveis da camada 2 ou gatilhos `Area3D`. Pular a regeneração faz
caminhos atravessarem obstáculos movidos ou contornarem espaço vazio.

**Passos no editor:**

1. Abra a cena do nível (`world.tscn` ou `island.tscn`).
2. Selecione `NavigationRegion3D` no painel **Scene** (Cena).
3. Clique em **Bake NavigationMesh** (Gerar NavigationMesh) na **barra de ferramentas da viewport 3D** (no topo do
   editor 3D). Após um instante, a sobreposição azul de navegação é atualizada — recortando uma margem de 0,5 m ao redor
   dos obstáculos e preenchendo o espaço liberado.
4. Salve a cena (Ctrl+S) para gravar a `NavigationMesh` atualizada no arquivo da cena.

Para inspecionar ou editar as configurações de geração, selecione `NavigationRegion3D` no painel **Scene** (Cena) e
expanda **Inspector** (Inspetor) → **NavigationRegion3D → Navigation Mesh**.

Após regenerar os níveis da demo, execute os testes headless ([Testes](../testing.md)) para verificar se as rotas
continuam passando. Para inspecionar a navegação ao vivo ao executar pelo editor, ative **Debug → Visible Navigation**
(Depuração → Navegação Visível) na barra superior de menus do editor e
**Configurações (F10) → Interface → Linha do caminho do personagem** no jogo.

## O nível

- **Centro (área de surgimento):** cercado por um anel de colunas em ruínas, uma armadilha de busca de caminho em U
  voltada para o ponto inicial, um muro longo com abertura, caixotes, um bosque, um labirinto de sebes e uma plataforma
  de 1,6 m com rampa a oeste e sete degraus de 0,2 m (pisos de 0,4 m, um único corpo estático) a leste. Os testes
  automatizados dependem dessas posições.
- **Estradas:** faixas de terra ligando a cerca sul, pela abertura do muro, ao ponto inicial, ao início da trilha da
  montanha, às ruínas, ao acampamento, à rampa e ao sítio. Desenhadas proceduralmente por `ROADS` em
  `shared/world/shaders/terrain.gdshaderinc` (tanto no chão quanto na grama do pé da montanha) sem efeito de
  jogabilidade. O início da trilha entra pelo oeste; logo a leste há um penhasco íngreme de 4 m.
- **Adereços (`shared/world/props/`):** floresta perimetral e bosque a noroeste (`trees/`), arbustos, pedregulhos
  (`stones/`), Acampamento dos Viajantes a leste (tenda, fogueira cintilante, barris) e Sítio do Poço a sudoeste (casa e
  poço).
- **Montanha:** 10 m de altura a nordeste com uma única trilha em espiral até o cume.
- **Alavanca e braseiro:** prefabs `StaticProp` separados ao lado do início (`shared/world/levels/world/brazier/`),
  ambos incluídos na malha de navegação. O `Interactable` da alavanca controla o destaque ao passar o cursor, cliques
  com BEM à distância e o aviso de ação próximo, enquanto um colisor cilíndrico separado impede subir na base da
  alavanca; acionar a alavanca acende ou apaga as chamas e a luz do braseiro. O barco visual da Ilha Solitária está
  descrito em [Os níveis da demo](levels.md#os-níveis-da-demo).
- **Dez aparências do herói:** em fila numerada junto ao muro sul, a leste da abertura (veja
  [Aparências do herói](characters.md#aparências-do-herói)).

Todo adereço sólido tem uma raiz `StaticProp`: mova-o pela raiz e redimensione modelo e colisão juntos por `dimensions`
(veja [Objetos sólidos](../editor_authoring.md#objetos-sólidos)). O vale e a ilha compartilham os pedregulhos com
colisão convexa em `shared/world/props/stones/`. Após editar instâncias de adereços em um nível, regenere a navegação.
Como testes de regressão dependem de posições específicas dos obstáculos da demo, monte layouts próprios em um nível
separado ou atualize os testes junto com alterações na geometria da demo.

### Lugares e NPCs

Quatro áreas `PointOfInterest` no Vale Verde disparam um aviso "Descoberto: …" na primeira entrada. NPCs parados ficam
em cada marco com nomes em `Label3D` acima da cabeça; o Cavaleiro patrulha saindo do sítio.

| Lugar | Localização | NPCs |
|---|---|---|
| Pico dos Ventos | Cume da montanha (nordeste) | Mago ao lado de um altar de cristal |
| Acampamento dos Viajantes | Leste (tenda, fogueira, barris) | Patrulheiro e Anão perto do fogo |
| Sítio do Poço | Sudoeste (casa, poço) | Cavaleiro patrulhando pelo labirinto de sebes e voltando |
| Círculo Antigo | Anel de colunas em ruínas (noroeste do início) | Ladino ao lado do altar |

NPCs parados são cápsulas `StaticBody3D` na camada 1 sob `World/NavigationRegion3D/Characters` para que a navegação os
contorne. O Cavaleiro é um `PatrolActor` na camada 2 que percorre `World/Routes/KnightPatrol` pelo
labirinto de sebes e volta, pausando 10 s entre rodadas
([PatrolController](locomotion.md#patrolcontroller-percorrendo-uma-rota)).
Bloqueá-lo a menos de 1 m à frente detém sua patrulha e faz com que vire suavemente para quem bloqueia; após 2,5 s ele
diz uma linha de legenda. Na Ilha Solitária, um Patrulheiro percorre um pequeno circuito perto de `Arrival`, pausando
1 s em cada ponto de controle. As zonas de gatilho dos marcos ficam sob `World/Places` (o Pico dos Ventos fica dentro
de `mountain.tscn`).

**Adicionando um lugar:** adicione um `PointOfInterest` (`Area3D` com `collision_mask` incluindo a camada 2, uma
`CollisionShape3D` e um `title`) a qualquer nível. `DiscoveryToast` encontra todos os lugares automaticamente pelo grupo
`points_of_interest` sem fiação manual de sinais. Adicione `title` a `l10n/ui/*.po` (veja
[Traduções](ui.md#traduções)). A Ilha Solitária adiciona um quinto lugar, o Acampamento do Eremita.

## Superfícies

A maioria das superfícies do mundo usa shaders personalizados em `shared/world/shaders/` combinados com materiais de
paleta compartilhados em `shared/world/materials/` ou materiais locais de cena (as exceções em `StandardMaterial3D`
puro são listadas ao final desta seção). A estrutura macro que depende das dimensões do objeto — fiadas de alvenaria,
tábuas, enxaimel, aduelas de barril, caneluras de coluna, estradas de terra, camadas de rocha — é calculada no shader
para que caixas redimensionadas nunca estiquem padrões. O microdetalhe de alta frequência (lâminas de grama, seixos,
folhas, casca, granulação da pedra) vem de texturas contínuas pré-geradas.

| Superfície | Shader | Detalhes visuais |
|---|---|---|
| Muros, plataforma, rampa, escadas | `stone_masonry` | Fiadas de pedra intercaladas ajustadas à altura da caixa, tom/grão/lascas por bloco, relevo normal, sujeira e musgo junto ao chão |
| Labirinto de sebes | `hedge_foliage` | Folhas rotacionadas em duas camadas com vãos internos profundos e laterais irregulares deslocadas |
| Caixotes, cerca | `wood_planks` | Tábuas desgastadas com anéis, veios, nós, frestas, molduras/travessas/pregos de caixote e postes de cerca de 2,5 m |
| Colunas, poço | `stone_column` | Caneluras com mapa normal, tambores de 0,8 m, base lisa, escorridos, rachaduras, líquen e musgo (alvenaria circular no poço) |
| Pedregulhos, menires | `rock` | Pedra granulada triplanar (`triplanar.gdshaderinc`) com veios, rachaduras, líquen no topo e musgo na base |
| Paredes da casa | `timber_plaster` | Reboco com enxaimel, manchas, fissuras finas, vigas e embasamento de pedra |
| Telhados da casa e do poço | `thatch` | Fileiras sobrepostas de palha com sombras sob as camadas, palhas inclinadas, cumeeira amarrada e musgo |
| Tenda, aba, estandarte | `canvas` | Painéis tecidos com costuras, dobras, remendos e borda/emblema do estandarte |
| Barris | `barrel` | Aduelas individuais, aros de ferro enferrujado e tampa de tábuas |
| Toras, troncos, mastro do estandarte, veleiro | `bark` | Casca sulcada com musgo na base/norte; toras carbonizadas em brasa na fogueira; a madeira lisa do veleiro desliga o deslocamento pela posição do nó (`vary_by_position = false`), então seu padrão se move com ele |
| Copas de árvores, arbustos | `foliage` | Folhagem em duas camadas em três planos com topos mais claros; agulhas de pinheiro e cores de carvalho outonal |
| Chão | `ground_grid` | Grama e estradas em múltiplas escalas (veja abaixo); `island_ground.tres` desativa `roads` |
| Montanha | `mountain` | Grama, trilha de terra e camadas de rocha escolhidas por cor de vértice/face |
| Água do poço, lago da ilha | `water` | Ondulações suaves (`lake_water.tres` usa azul mais claro e `ripple = 0.55` contra `0.35`) |

Os shaders de alvenaria, reboco, tábuas e tecido leem as meias-dimensões da caixa pelos vértices de canto de uma
`BoxMesh` sem subdivisão (`abs(VERTEX)` passado por um varying `flat`), de modo que a interpolação de pixels nunca
tremule nas divisas de meia fiada. As fiadas laterais preenchem a altura da caixa em fiadas inteiras, e a fiada
superior de uma lateral é a borda das pedras de cima, de modo que suas juntas continuam as juntas da face de cima (a
laje fina da rampa é uma dessas fiadas). Já as caixas do labirinto de sebes se subdividem a cada 25 cm (`subdivide_*`) e
deslocam vértices por ruído em espaço do mundo para que vértices de arestas adjacentes permaneçam soldados enquanto a
física mantém colisores de caixa simples.

**Chão (`ground_grid.gdshader`, `terrain.gdshaderinc`):** combina ladrilhos pré-gerados de microdetalhe de 3,84 m
(lâminas de grama, flores, seixos, relevo normal) com uma `ground_mask` do nível inteiro para grandes manchas de grama e
estradas, esmaecendo por mipmaps à distância. Uma grade de medição de 1 m / 5 m vem desligada por padrão;
aumente `grid_strength` em `shared/world/levels/world/valley_ground.tres` (ou
`shared/world/levels/island/island_ground.tres`) para ativá-la.

Auxiliares compartilhados de shader ficam em `noise.gdshaderinc` e `leaves.gdshaderinc`. Apenas materiais de
equipamentos de personagens (`shared/characters/materials/`) e os materiais luminosos `crystal.tres` / `fire.tres`
(`shared/world/materials/`) usam `StandardMaterial3D` puro.

## Texturas pré-geradas

Padrões de alta frequência ficam como texturas contínuas pré-geradas em `shared/world/textures/`, trocando ruído caro
por pixel por leituras rápidas de textura. Mantenha suas configurações de importação intactas ao substituir arquivos,
pois os canais alfa e de cor empacotam dados de shader e não albedo comum:

- **Repetição contínua:** os detalhes continuam através das bordas do ladrilho (exceto `ground_mask`, que cobre uma
  única vez os 96 m inteiros do terreno).
- **Cor orientada por shader:** folhas, pedra de coluna, casca e veios de madeira armazenam máscaras e fatores de tom
  sem cores gravadas, de modo que um único mapa de folhas serve para carvalho, carvalho outonal e sebes. Apenas grama,
  flores e seixos gravam cor diretamente.
- **Relevo pré-gerado:** a inclinação normal é pré-calculada em dois canais a partir de diferenças de altura.
- **Formato de importação:** WebP sem perdas (preservando RGB sob alfa zero), comprimido na GPU (BPTC) com mipmaps e
  **Fix Alpha Border** desativado para manter os dados alfa intactos.

## A montanha e o Pico dos Ventos

A montanha de 10 m fica no canto nordeste (com encostas estendendo-se além da cerca), visível de todo o vale. Sua trilha
de 3 m de largura começa no fim da estrada `(23, 0, -19)` e sobe em espiral de 340° ao redor do pico com inclinação de
12°. As paredes laterais têm 76° acima e 60° abaixo — intransitáveis para a física (limite de 45°) e para a navegação
(limite de 40°) — enquanto `LedgeGuard` impede sair da trilha. Um clique com BEM no cume a partir do nível do chão traça
51 m pela trilha em ~9,8 s.

O cume abriga o santuário do Pico dos Ventos (altar de cristal flutuante, cinco menires, estandarte) e um
`PointOfInterest`.

A malha da montanha (`shared/world/levels/world/mountain/`) é gerada por mapa de alturas com cores de face em
sombreamento plano que selecionam grama, terra da trilha ou camadas de rocha em `mountain.tres`, pareada a uma forma de
colisão triangular exata (`*.res`). Três restrições geométricas garantem busca de caminho confiável ao longo da espiral:

- **Curvas internas suaves:** como a trilha permanece nivelada em sua largura, a borda interna é mais íngreme que a
  linha central. Os raios de curva permanecem amplos (`9.5 → 7 m`) para manter a borda interna abaixo de 16° (evitando
  quebras de voxel a 0,075 m de subida por célula de 0,25 m).
- **Entrada alargada da trilha:** abaixo de 1 m de elevação, a encosta externa suaviza para que a entrada nunca estreite
  além da margem de agente de 0,5 m.
- **Chegada nivelada ao cume:** os últimos 3 m nivelam na altura do cume para que a trilha se una ao topo por uma faixa
  inteira em vez de um único vértice.

Como a câmera padrão olha do sudeste, a montanha encobre o herói ao longo da encosta traseira, demonstrando
`OccludedSilhouette` (veja
[OccludedSilhouette](characters.md#occludedsilhouette-uma-forma-a-arma-contornada-uma-borda)).

---

*Esta página corresponde ao Iso & Orbit 2.0.0.*

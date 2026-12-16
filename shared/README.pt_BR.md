<!-- translation of shared/README.md @ 64526a721076 -->
# Organização dos recursos compartilhados (`shared/`)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · **Português (Brasil)** · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Esta é uma tradução do [original em inglês](README.md). Onde houver diferenças, a versão em inglês é a correta.

Estas regras definem onde ficam os assets da demo em `shared/` e o que eles podem referenciar.
`tests/resource_checks.gd` verifica as direções de dependência, os assets não usados, os materiais encobertos, a
importação de modelos, as alterações internas nos modelos importados, os formatos e tamanhos das texturas e o número
de arquivos `.tres` em `shared/world/materials/`; as demais regras são mantidas à mão. Mude a organização quando o
projeto precisar (veja [Evoluindo a organização](#evoluindo-a-organização)).

## Princípios básicos

1. **Regra de dois (primeiro local, depois compartilhado).**
   - Um recurso usado por um único modelo, zona ou nível fica junto do seu dono.
   - Assim que um segundo objeto ou nível independente precisar dele, mova-o para a biblioteca compartilhada (`props/`,
     `materials/`, `textures/`, `shaders/`).
2. **Direção de dependências rígida (do específico para o geral).** As referências vão apenas de `levels/<level>/`
   para `props/`, para `materials/`, para `textures/` e `shaders/`. A verificação lê cada caminho `res://` nas cenas,
   recursos, scripts, shaders e configurações de importação de modelos de `shared/`:
   - `shared/world/props/` nunca referencia `shared/world/levels/`;
   - `shared/world/materials/` nunca referencia `levels/` nem `props/`;
   - `shared/world/textures/` e `shared/world/shaders/` nunca referenciam `levels/`, `props/` nem `materials/`;
   - `shared/world/lighting/` nunca referencia `levels/` nem `props/`;
   - `shared/characters/`, `shared/audio/` e `shared/ui/` nunca referenciam `shared/world/levels/`;
   - nada em `shared/` referencia `gdscript/`, exceto os poucos arquivos que a verificação lista e que
     [Problemas conhecidos](../docs/pt_BR/known-issues.md#arquivos-do-projeto) descreve.
3. **Uma única fonte de verdade para malhas e materiais.**
   - Não inclua imagens em arquivos `.glb`. Em `shared/world/`, atribua um material com nome a cada superfície da malha
     e remova os slots sem uso. O nome do material deve coincidir com o nome do arquivo sem a extensão, por exemplo
     `weathered_larch` para `weathered_larch.tres`.
   - Nas configurações avançadas de importação do modelo, ative **Use External** (Usar Externo) para cada slot e escolha
     o arquivo `.tres` correspondente. Inclua o arquivo `.glb.import` no mesmo commit do modelo. O UID e o caminho
     alternativo de cada slot devem apontar para o mesmo material. Os vínculos com materiais e os scripts de
     importação contam como dependências do modelo.
   - Defina sombras, intervalos de visibilidade e camadas de renderização dos nós nas configurações de importação. Para
     propriedades que o importador não expõe, como `lod_bias` ou reprodução automática de animações, use um script
     `EditorScenePostImport`.
   - Mantenha **Editable Children** (Filhos Editáveis) desativado nos modelos importados, inclusive nos aninhados em
     outras cenas. Posicione o modelo pelo nó raiz. Edite a geometria no arquivo de origem. Coloque marcadores,
     luzes, áreas de interação e partes com animação própria ao lado do modelo na cena que o contém.
   - Deixe `StaticProp.surface_material` vazio em objetos com modelos importados. Para outro acabamento, use uma
     variante do modelo com configurações de importação próprias, como em `world/props/trees/oak_autumn.tscn`. Fora
     de `tests/`, use `material_override` ou `surface_material_override/N` apenas em malhas sem materiais próprios.
   - Toda cena, recurso, modelo, shader, textura e som em `shared/` é usado por um arquivo fora de `shared/` e de
     `tests/`, diretamente ou por meio de outros assets usados. Assets que só referenciam uns aos outros contam como não
     usados. Fixtures de teste pertencem a `tests/`.

## Mapa de pastas

- `shared/world/`
  - `levels/<level>/`: cenas de níveis jogáveis e os assets que só esse nível usa (material do chão, máscaras de
    trilhas, zonas e marcos específicos do nível, como `levels/world/ancient_circle/`, `levels/world/brazier/`,
    `levels/world/tower/`, `levels/world/mountain/`).
  - `props/`: objetos usados por vários níveis e os scripts de objetos (`static_prop.gd`, `flicker.gd`,
    `hover_spin.gd`, `interact_zone_ring.gd`):
    - objetos simples de uma única cena, sem assets próprios, podem dividir uma pasta de categoria (`props/trees/`,
      `props/stones/`) ou ficar diretamente em `props/`;
    - um objeto com seu próprio `.glb`, texturas ou materiais de uso único ganha uma pasta própria (`props/<name>/`, por
      exemplo `props/teleport_pad/`, `props/signal_fire/`, `props/barrel/`, `props/house/`, `props/well/`,
      `props/tent/`).
  - `materials/`: a paleta compartilhada do mundo, materiais usados por dois ou mais objetos ou níveis independentes.
  - `textures/`: texturas compartilhadas de repetição, detalhe, normais e máscaras.
  - `shaders/`: todos os arquivos `.gdshader` e `.gdshaderinc` do mundo e o autoload `shader_includes.gd`, que
    pré-carrega os includes.
  - `lighting/`: predefinições de ambiente compartilhadas (`world_environment_*.tres`, `world_shadow_curve.tres`) e
    `world_lighting.gd`.
- `shared/characters/`
  - `models/`: modelos de personagens e variantes do herói (`mage_options/`).
  - `equipment/`: armas, cajados e itens segurados.
  - `materials/`: materiais compartilhados de personagens e `character_lighting*.tres` (com uma dissolução controlada
    por malha pelos parâmetros de instância `dissolve_amount` e `dissolve_span`); os materiais de uma única aparência
    ficam em `materials/looks/`.
- `shared/audio/`: efeitos sonoros agrupados por área (`character/`, `lever/`).
- `shared/ui/`: o tema da UI e os assets da interface.

## Formatos, tamanhos e configurações de importação

- **Texturas:** toda imagem em `shared/` é um arquivo `.webp` com seu arquivo `.import`, importado com compressão VRAM
  (`compress/mode=2`) e mipmaps (`mipmaps/generate=true`). As imagens de cursor em `ui/cursors/` são a exceção: sem
  perdas (`compress/mode=0`) e sem mipmaps, porque um cursor por hardware usa os pixels da textura como estão.
- **Arquivos de origem:** um arquivo `.webp` cujos canais guardam dados (mapas normais e de rugosidade, máscaras, dados
  de shader empacotados, alfa) é sem perdas; uma textura só de cor, como as lajotas de pedra, é WebP com perdas na
  qualidade 90, com um quarto do tamanho, porque o WebP com perdas mistura os canais e reduz pela metade a resolução da
  cor.
- **Dimensões:** largura e altura são potências de dois: no máximo 1024 px em `shared/world/props/`, no máximo 2048 px
  no restante de `shared/`.
- **Mapas normais:** para uma textura cujo nome termina em `_normal`, um mapa RGB usa `compress/normal_map=1`. Um mapa
  RGBA compactado, que carrega dados extras de shader como rachaduras ou líquens em B e A, nunca usa
  `compress/normal_map=1`, já que essa compressão descarta B e A.
- **UIDs:** mova os arquivos `.uid` e `.import` junto com seus assets e mantenha `uid=` nas entradas `ext_resource`.

## Evoluindo a organização

A organização deve evitar a bagunça, não bloquear o trabalho. Mude-a quando uma destas situações acontecer:

- uma pasta plana passa de 25–30 arquivos: divida-a em subpastas por tema (a verificação permite no máximo 30 arquivos
  `.tres` em `shared/world/materials/`);
- um asset local ganha um segundo usuário independente: mova-o para a biblioteca compartilhada;
- surge um novo tipo de asset (por exemplo `vfx/`, `decals/`, `animations/`): adicione uma pasta sob as mesmas regras
  de dependência.

Ao mudar a organização, atualize esta página e `tests/resource_checks.gd` juntos e depois rode a verificação.

---

*Esta página corresponde ao Iso & Orbit 2.0.1.*

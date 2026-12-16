<!-- translation of addons/iso_orbit/occluded_silhouette/README.md @ 60b7343685d4 -->
# Occluded Silhouette (Silhueta sob oclusão)

[← Índice da documentação (repositório da demo)](../../../docs/pt_BR/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · **Português (Brasil)** · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Esta é uma tradução do [original em inglês](README.md). Onde houver diferenças, a versão em inglês é a correta.

Renderiza um personagem através de geometria oclusora como uma silhueta plana do corpo, com equipamentos segurados
contornados por cima e uma borda luminosa ao redor de toda a figura. Pixels desobstruídos permanecem intactos, e os
materiais base do modelo nunca são alterados, de modo que reutilizar o mesmo modelo em outro lugar não mostra silhueta.

Parte do Iso & Orbit. Testado no Godot 4.7.2 e 4.8. Licença MIT (veja `LICENSE`).
Independente — não requer nenhum outro addon.

## Conteúdo

| Arquivo | Responsabilidade |
|---|---|
| `occluded_silhouette.gd` | `OccludedSilhouette` (`Node`): aplica cadeias de passes via `material_overlay` em toda malha sob `target`, incluindo malhas adicionadas depois |
| `silhouette_mask.gdshader`, `.tres` | Máscara de estêncil com teste de profundidade que marca pixels visíveis do personagem |
| `silhouette_body.gdshader`, `.tres` | Preenchimento plano da silhueta do corpo |
| `silhouette_gear.gdshader`, `.tres` | Preenchimento mais claro para equipamentos segurados sob `gear_nodes` |
| `silhouette_outline.gdshader`, `.tres` | Borda externa inflada ao longo das normais de vértice |
| `silhouette_common.gdshaderinc` | Auxiliares compartilhados de linearização de profundidade e estêncil |

## Configuração

1. Copie esta pasta para `res://addons/iso_orbit/occluded_silhouette/` (os materiais incluídos referenciam os shaders
   por esse caminho).
2. Adicione um `Node` com `occluded_silhouette.gd` ao seu personagem. No **Inspector** (Inspetor), defina `target` como
   a raiz do modelo (a demo usa `Character/Visual`) e atribua `silhouette_mask.tres`, `silhouette_body.tres`,
   `silhouette_gear.tres` e `silhouette_outline.tres` a `mask`, `body_fill`, `gear_fill` e `outline`.
3. Malhas sob nós listados em `gear_nodes` (`RightHand`, `LeftHand` por padrão) recebem a cadeia de equipamentos; todas
   as demais malhas recebem o preenchimento do corpo. Atualize `gear_nodes` se o seu esqueleto usar outros nomes de
   soquetes de mão.

Personalize cores via `color` nos materiais de passe, a largura da borda via `width` em `silhouette_outline.tres` e
alterne a borda em tempo de execução com `outline_enabled`. A oclusão exige geometria pelo menos 30 cm à frente do
fragmento (`min_gap` em `silhouette_body`, `silhouette_gear` e `silhouette_outline` — altere os três juntos antes de
`_ready()` porque as cadeias de passes são montadas ao entrar na cena).

`OccludedSilhouette` controla `material_overlay` nas malhas sob `target` (inclusive modelos trocados adicionados via
`SceneTree.node_added`), substituindo qualquer sobreposição anterior. Usa o buffer de estêncil experimental do Godot
4.5+; verificado no renderizador Forward+.

## Exemplo e verificações

Com um modelo sob `Visual` e armas sob `RightHand`/`LeftHand`, atribua `target = Visual` para obter preenchimentos
distintos para corpo e equipamentos. Defina `outline_enabled = false` em tempo de execução para manter os
preenchimentos planos sem a borda externa.

No repositório da demo, execute `tests/run_checks.gd -- hero_look` (comando em `docs/pt_BR/testing.md`) para troca de
aparência e integração com configurações; inspecione também a silhueta renderizada em uma janela Forward+ ativa, pois
execuções headless não verificam a saída de estêncil.

## Documentação

No repositório da demo: `docs/pt_BR/systems/characters.md` e `docs/pt_BR/integration.md`.

---

*Esta página corresponde ao Iso & Orbit 2.0.1.*

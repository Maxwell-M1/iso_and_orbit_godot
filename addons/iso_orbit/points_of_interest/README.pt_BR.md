<!-- translation of addons/iso_orbit/points_of_interest/README.md @ fabbc34fd5c5 -->
# Points of Interest (Pontos de interesse)

[← Índice da documentação (repositório da demo)](../../../docs/pt_BR/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · **Português (Brasil)** · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Esta é uma tradução do [original em inglês](README.md). Onde houver diferenças, a versão em inglês é a correta.

Áreas de descoberta de locais (`PointOfInterest`) que anunciam a primeira entrada e um aviso de HUD com conexão
automática (`DiscoveryToast`) exibindo "Descoberto: …".

Parte do Iso & Orbit. Testado no Godot 4.7.2 e 4.8. Licença MIT (veja `LICENSE`).
Independente — não requer nenhum outro addon.

## Conteúdo

| Arquivo | Classe | Responsabilidade |
|---|---|---|
| `point_of_interest.gd` | `PointOfInterest` (`Area3D`) | Emite `discovered(title)` uma vez quando um corpo em `player_group` (`player`) entra; entra no grupo `points_of_interest`; expõe `is_discovered()` e `mark_discovered()` (marca como encontrado sem emitir, para recarregamentos ou salvamentos) |
| `discovery_toast.gd`, `discovery_toast.tscn` | `DiscoveryToast` (`Label`) | Exibe "Descoberto: …" por `show_time` segundos ao descobrir, observando lugares adicionados dinamicamente (`watch_added_places = true`) e restringindo-se ao próprio mundo 3D (`own_world_only = true`) |

## Configuração

1. Copie esta pasta para `res://addons/iso_orbit/points_of_interest/`.
2. Adicione o corpo do jogador ao grupo `player` (ou personalize `PointOfInterest.player_group` no **Inspector**
   (Inspetor)).
3. Para cada marco, adicione uma `Area3D` com `point_of_interest.gd` e uma `CollisionShape3D`, defina `title` e inclua
   a camada de física do jogador em `collision_mask`.
4. Instancie `discovery_toast.tscn` no seu HUD. Ele se conecta automaticamente a todos os nós `points_of_interest` na
   inicialização e ao carregar níveis (`watch_added_places = true`) sem fiação manual. `own_world_only = true` mantém
   mundos co-hospedados no servidor em silêncio; defina como `false` apenas se o seu HUD renderizar em um `World3D`
   diferente dos seus lugares.

O estado de descoberta fica em cada instância de `PointOfInterest`: liberar e recarregar um nível o redefine, salvo se
o jogo gravar os IDs descobertos (como `gdscript/main.gd` faz por nível) e chamar `mark_discovered()` ao recarregar. O
texto do aviso e os títulos dos lugares são localizados automaticamente via `TranslationServer`, estilizados pela
variação de tipo de tema `DiscoveryToast`.

## Exemplo e verificações

Chame `place.mark_discovered()` após instanciar um nível para restaurar descobertas salvas silenciosamente; conecte
`place.discovered` para persistir novas descobertas (por exemplo, pelo caminho da cena do nível e pelo caminho do nó).

No repositório da demo, execute `tests/run_checks.gd -- world_checks level_checks localization` (comando em
`docs/pt_BR/testing.md`), verificando detecção, isolamento entre vários mundos, localização e persistência entre trocas
de nível.

A detecção precisa tanto do grupo do corpo quanto de uma máscara de física correspondente. Salvar descobertas e regras
de descoberta por jogador em um jogo em rede ficam a cargo do seu jogo.

## Documentação

No repositório da demo: `docs/pt_BR/systems/world-and-navigation.md`, `docs/pt_BR/systems/ui.md` e
`docs/pt_BR/systems/levels.md`.

---

*Esta página corresponde ao Iso & Orbit 2.0.1.*

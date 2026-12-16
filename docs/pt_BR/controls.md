<!-- translation of docs/en/controls.md @ 82e80c1709cf -->
# Controles

> Esta é uma tradução do [original em inglês](../en/controls.md).
> Onde houver diferenças, a versão em inglês é a correta.

[← Índice da documentação](index.md)

A demo usa mouse e teclado. Os botões do mouse são indicados por **BEM** (botão esquerdo do mouse), **BMM** (botão
do meio do mouse) e **BDM** (botão direito do mouse). Ajuste os controles em [Configurações (F10)](settings.md).
Para saber como funcionam, consulte [Entrada](systems/input.md).

Todos os atalhos de teclado e mouse desta página e de toda a documentação referem-se aos padrões da demo em **Project →
Project Settings → Input Map** (Projeto → Configurações do Projeto → Mapa de Entrada). As dicas no jogo, os rótulos das
configurações e as dicas de carregamento leem os atalhos ativos em tempo real e atualizam automaticamente se você os
alterar (veja [Nomes de teclas nos textos](systems/ui.md#nomes-de-teclas-nos-textos)).

| Entrada | Ação |
|---|---|
| Clique com BEM no chão | Corre por um caminho de navegação até esse ponto contornando obstáculos; um marcador de clique aparece no chão |
| Clique com BEM em um interagível | Passar o cursor destaca o objeto e muda o cursor; clicar com BEM caminha por um caminho de navegação até sua posição de aproximação e o ativa sem colocar marcador no chão |
| Segurar BEM | Corre continuamente atrás do cursor; o cursor fica oculto durante a corrida |
| Segurar BEM e depois BDM | Olha em volta correndo: mover o mouse orbita a câmera enquanto o herói mantém o rumo. Solte BDM para retomar a condução pelo mouse |
| Segurar BDM e depois BEM (ou ambos dentro de 0,2 s) | Corre na direção frontal da câmera e gira junto com ela; A e D desviam na diagonal para frente. Solte BEM (ou ambos os botões em qualquer ordem) para parar |
| BDM + mouse | Orbita a câmera ao redor do herói; o cursor volta à posição anterior ao soltar |
| BMM ou C | [Deslocar a câmera](systems/camera.md#deslocar-a-câmera). O cursor permanece na posição inicial. Com **Manter BEM pressionado** ativado, use C + BEM ou BMM. |
| BDM + WASD | Move-se em relação à câmera no modo **Lateral** ou **Virar** (veja abaixo). Solte as teclas ou BDM para parar |
| Roda do mouse | Role para cima para aproximar a câmera ou para baixo para afastá-la. A roda também funciona durante o deslocamento. |
| Shift | Corrida rápida (sprint) enquanto segurado, ou alterna ao apertar (configurável). Com cansaço ativado, dura até o fôlego acabar (barra de fôlego na parte inferior da tela) |
| Space (Espaço) | Pula |
| E | Confirma o aviso de ação ativo (usar uma plataforma de teletransporte, puxar uma alavanca ou falar com um NPC em patrulha). Um clique com BEM no aviso faz o mesmo. O modo (**Mouse e tecla**, **Somente mouse** ou **Somente tecla**) é configurável em **Configurações (F10) → Controles** |
| F10 | Abre ou fecha **Configurações** (pausa jogos solo e hosts vazios; Esc também fecha). No multijogador com outros jogadores conectados, o mundo continua rodando enquanto a entrada do herói fica desativada |
| Tab | Somente na demo em rede: alterna a câmera entre outros jogadores no seu nível e de volta ao seu herói (os controles ficam desativados enquanto observa outro jogador; a câmera volta ao seu herói quando o jogador observado sai do seu nível) |
| F3 | Somente na demo em rede: exibe ou oculta o painel de depuração de rede (tempo de ida e volta, perdas, tráfego, réplicas, predições e comandos; um host também lista seus jogadores). `--net-debug` na linha de comando o exibe desde o início |

## Clique ou segurar

Um pressionamento de BEM é classificado como clique ou segurar após 0,2 s (`hold_delay`):

- **Clique com BEM (solto antes de 0,2 s):** O herói corre por um caminho de navegação até o ponto do chão amostrado no
  pressionamento, mesmo que o mouse tenha se movido antes de soltar, e um marcador de clique aparece ali. O movimento
  começa ao soltar. O marcador desaparece ao chegar ou quando segurar BEM ou teclas de movimento cancelam o caminho.
- **Segurar BEM (mantido além de 0,2 s):** O herói segue o cursor imediatamente, sem virar em direção ao ponto inicial
  do pressionamento.

Durante essa janela de 0,2 s, o herói mantém o movimento atual, o cursor permanece no lugar e o acompanhamento ativo da
câmera segue sem interrupção.

Escolha como segurar BEM guia o herói em **Configurações (F10) → Controles → BEM segurado**:

- **Direto ao cursor** (padrão): Condução direta sem busca de caminho. O herói desliza ao longo de obstáculos, sobe
  rampas em direção ao cursor e freia suavemente ao soltar.
- **Ao ponto por um caminho**: Segue um caminho de navegação até o ponto sob o cursor. Perto de mudanças de elevação
  (como uma rampa ou borda de plataforma), a rota pode alternar entre caminhos diferentes. Ao soltar, o herói termina de
  correr até o último ponto amostrado.

Enquanto BEM estiver segurado e a câmera girar — seja pelo acompanhamento automático ou ao olhar em volta com BDM — o
cursor se move com o mundo para permanecer sobre o mesmo ponto no chão e o herói mantém o rumo (**Configurações (F10) →
Câmera → O cursor mantém a mira enquanto a câmera gira**).

## Os dois botões: o que acontece em cada caso

BDM sempre orbita a câmera. Ele guiar também o herói depende da ordem em que os botões são pressionados. Com as
configurações padrão:

| Sequência de entrada | Herói | Câmera |
|---|---|---|
| Segurar BEM | Guia diretamente em direção ao cursor | Mantém o ângulo atual (o acompanhamento da câmera vem desativado por padrão) |
| …e então segurar BDM e mover o mouse | Mantém o rumo atual (olhar em volta não guia o herói; WASD não faz nada) | Orbita ao redor do herói |
| …e então soltar BDM mantendo BEM segurado | Continua correndo; o cursor oculto permanece no ponto de mira e mover o mouse retoma a condução | Fica onde você a deixou |
| …ou soltar BEM primeiro | Freia suavemente; o cursor reaparece sobre seu ponto de mira assim que BDM é solto | Continua orbitando até BDM ser solto |
| Segurar BDM e depois BEM (ou ambos dentro de 0,2 s) | Corre na direção frontal da câmera e gira junto com ela; A e D desviam na diagonal para frente | Orbita com o mouse |
| …e então soltar BDM mantendo BEM segurado | Mantém o rumo da câmera até o mouse se mover; então o cursor assume a condução a partir de 4 m à frente do herói | Fica onde você a deixou |
| …e pressionar BDM de novo antes de mover o mouse | Retoma a corrida na direção frontal da câmera. Depois que o mouse se move e o cursor passa a guiar, pressionar BDM passa a olhar em volta | Orbita com o mouse |
| Soltar BEM | Freia suavemente em cerca de 0,25 s. Se BDM e W estiverem segurados, BDM + WASD assume imediatamente | — |
| Soltar ambos os botões em qualquer ordem (mouse parado entre eles) | Para no rumo atual sem virar em direção ao cursor | — |
| Clique com BEM e depois segurar BDM | Continua correndo até o destino clicado | Orbita ao redor do herói |
| BDM + WASD | Move-se em relação à câmera, virando para encarar a direção do movimento | Orbita com o mouse |

Para alternar de olhar em volta para correr na direção da câmera sem parar, solte e pressione BEM novamente mantendo
BDM segurado.

### O que as configurações mudam

Todas as opções abaixo ficam em **Configurações (F10)** na aba indicada entre parênteses:

- **BDM durante a corrida com BEM só gira a câmera** (**Controles**), desativado: BEM + BDM guia pela direção da câmera
  independentemente da ordem dos cliques. Pressionar BDM durante a condução pelo cursor vira o herói imediatamente para
  acompanhar a câmera.
- **O cursor mantém a mira enquanto a câmera gira** (**Câmera**), desativado: Ao olhar em volta ou durante o
  acompanhamento automático da câmera, o cursor fica fixo na tela, curvando a corrida do herói junto com a rotação da
  câmera.
- **BEM segurado → Ao ponto por um caminho** (**Controles**): Ao olhar em volta — e depois até o mouse se mover — o alvo
  permanece fixo em relação ao herói em vez de refazer o raycast sob o cursor a partir do novo ângulo (o que poderia
  acertar uma rampa ou plataforma). Soltar BEM permite ao herói concluir a corrida até o último ponto de destino.
- **Ocultar o cursor ao correr segurando o BEM** (**Controles**), desativado: Depois de olhar em volta, o cursor visível
  salta para a posição de tela correspondente ao seu ponto de mira no mundo após a rotação da câmera.
- **Virar a câmera para seguir a corrida**, alinhar a inclinação vertical da câmera (pitch) na corrida (**Alinhar a
  inclinação da câmera na corrida** na interface) e **Alinhar a altura da câmera na corrida** (**Câmera**): A câmera se
  alinha suavemente atrás de corridas guiadas pelo cursor ou por clique, pausando enquanto BDM está segurado. Após uma
  órbita manual com BDM (incluindo olhar em volta), o ângulo escolhido permanece até o herói parar ou você iniciar um
  novo comando de movimento com BEM (um clique em novo ponto ou um novo segurar). Corridas com BDM + WASD nunca são
  acompanhadas porque BDM está segurado.
- **BDM + WASD** e **BEM + BDM + A/D** (**Controles**): Escolhem como as teclas de movimento se comportam (veja a
  próxima seção).

## Teclas com BDM

WASD funciona somente enquanto BDM está segurado; sem BDM as teclas não têm efeito. Configure **BDM + WASD** e
**BEM + BDM + A/D** independentemente em **Configurações (F10) → Controles**, cada um oferecendo **Desligado** e dois
modos de movimento:

| Entrada | Lateral | Virar / Diagonal (padrão) |
|---|---|---|
| BDM + W | Para frente na direção da câmera | Para frente na direção da câmera |
| BDM + A / D | Para os lados, olhando na direção da câmera | Vira para a esquerda / direita e corre para lá |
| BDM + S | Para trás, olhando na direção da câmera (mais lento) | Dá meia-volta e corre em direção à câmera |
| Duas teclas (W + A, S + D, etc.) | Na diagonal, olhando na direção da câmera | Na diagonal, olhando na direção do movimento |
| BEM + BDM + A / D | Diagonal para frente, olhando na direção da câmera | Diagonal para frente, olhando na direção do movimento |

O movimento diagonal corre em velocidade máxima. O recuo reto é 30% mais lento por padrão (3,85 m/s em vez de 5,5 m/s;
**Configurações (F10) → Controles → Recuo (S) mais lento em**). O recuo diagonal desacelera proporcionalmente (S + D no
modo **Lateral** fica 21% mais lento), enquanto o movimento puramente lateral não tem penalidade. Como o modo **Virar**
encara a direção do deslocamento, a redução no recuo só se aplica ao modo **Lateral**.

Depois de parar, o herói mantém sua orientação até que um clique com BEM ou segurar BEM o gire na próxima corrida.

Definir qualquer um dos modos de tecla como **Desligado** também oculta a linha correspondente na dica de controles.
Para transições entre botões e teclas, veja
[Os dois botões: o que acontece em cada caso](#os-dois-botões-o-que-acontece-em-cada-caso).

WASD está vinculado às posições físicas das teclas em um layout QWERTY dos EUA, enquanto os rótulos do HUD mostram seu
layout de teclado ativo (por exemplo, ZQSD em AZERTY). Edite os atalhos em **Project → Project Settings → Input Map**
(Projeto → Configurações do Projeto → Mapa de Entrada); a demo não possui menu interno de remapeamento de teclas.

## Câmera

- **Órbita:** Segure BDM e mova o mouse. O movimento vertical do mouse também ajusta o pitch se **Configurações (F10) →
  Câmera → BDM inclina a câmera na vertical** estiver ativado (desativado por padrão).
- **Zoom:** Role a roda do mouse para cima ou para baixo para mudar distância e pitch em conjunto. Abaixo do ponto
  médio, o pitch nivela rapidamente para permitir enxergar mais longe à frente.
- **Acompanhamento** (desativado por padrão): Ative **Virar a câmera para seguir a corrida**, **Alinhar a inclinação da
  câmera na corrida** e **Alinhar a altura da câmera na corrida** em **Configurações (F10) → Câmera**. O acompanhamento
  pausa enquanto BDM está segurado; cliques com BEM não o interrompem. Após uma órbita manual com BDM (incluindo olhar
  em volta), a câmera preserva o ângulo escolhido até o herói parar ou você emitir um novo comando de movimento com BEM,
  nunca voltando bruscamente durante a frenagem ou o fim de um caminho clicado. Corridas com BDM + WASD nunca são
  acompanhadas.
- **Obstáculos:** O braço da câmera detém-se diante de paredes, montanhas e telhados atrás da câmera e pode
  opcionalmente se aproximar quando um obstáculo encobre o herói. Atrás de obstáculos, o herói é renderizado como uma
  silhueta contornada.

Detalhes: [Câmera](systems/camera.md).

## Avisos de ação e plataformas de teletransporte

Plataformas de teletransporte e objetos utilizáveis compartilham um único aviso de ação na parte inferior da tela.
Quando áreas de gatilho se sobrepõem, é exibida a de maior prioridade e, entre iguais, a mais próxima; sair dela exibe
a próxima. Pressionar E ou clicar no aviso com BEM confirma apenas a ação exibida. Perto do ponto de partida na
clareira, a alavanca exibe "Puxar a alavanca": use-a uma vez para acender o braseiro e outra vez para apagá-lo.

Uma plataforma de teletransporte brilhante ao lado do Círculo Antigo leva à Ilha Solitária, e uma plataforma equivalente
na ilha retorna ao Vale Verde. Pisar em uma plataforma exibe "E Teletransporte: …"; sair dela oculta o aviso. Pressione
E (funciona mesmo segurando Shift depois de correr até a plataforma) ou dê um clique com BEM no aviso: o herói se
dissolve em luz a partir dos pés, depois a tela de carregamento cobre a transição, e o herói chega inteiro ao lado da
plataforma de destino com a câmera atrás dele e os controles restaurados. Um BEM mantido segurado durante a transição
é ignorado até ser pressionado de novo; teclas BDM + WASD ou Shift segurados retomam imediatamente. Detalhes:
[Níveis](systems/levels.md).

## Corrida rápida e pulo

- **Corrida rápida:** Corre 1,5× mais rápido enquanto Shift estiver segurado e o herói estiver em movimento. Com
  cansaço ativado, uma barra de fôlego cheia dura 5 s; ao ficar exausto, o herói volta à velocidade normal até o fôlego
  recuperar para 30%, retomando a corrida rápida automaticamente se Shift continuar segurado. Ficar parado segurando
  Shift não drena fôlego. No modo de alternância (**Configurações (F10) → Personagem → Shift**), pressionar Shift liga
  ou desliga a corrida rápida, e a exaustão a desliga.
- **Pulo:** Pressione Space para pular 1 m de altura. O buffer de pulo dispara um comando feito pouco antes de
  aterrissar, e a margem após sair de uma borda (coyote time) permite pular logo após pisar fora de uma beirada. A
  proteção contra quedas de bordas nunca bloqueia um pulo intencional para fora de uma borda.

Detalhes: [Locomoção](systems/locomotion.md).

---

*Esta página corresponde ao Iso & Orbit 2.0.1.*

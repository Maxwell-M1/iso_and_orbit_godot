<!-- translation of docs/en/getting-started.md @ c416c82a2aa1 -->
# Primeiros passos

> Esta é uma tradução do [original em inglês](../en/getting-started.md).
> Onde houver diferenças, a versão em inglês é a correta.

[← Índice da documentação](index.md)

## Requisitos

- **Godot 4.7.2 ou 4.8** (a compilação padrão é suficiente; o projeto é escrito em GDScript puro e não requer o .NET
  SDK).
- **Sem dependências externas:** o Jolt Physics já vem integrado ao Godot, o renderizador é o Forward+ e todos os
  modelos, texturas e sons estão incluídos no repositório.

## Abrir e executar

1. Clone o repositório.
2. Abra o **Project Manager** (Gerenciador de Projetos) do Godot, clique em **Import** (Importar), selecione
   `project.godot` e abra o projeto. Aguarde a primeira importação terminar (o cache `.godot/` não é armazenado no git).
3. Pressione F5 para executar a demo. A cena principal (`res://gdscript/boot.tscn`) inicia o modo solo em uma sessão
   local loopback (local loopback) — jogo e servidor no mesmo processo — sem aceitar conexões remotas. Se a pasta da
   demo em rede (`gdscript/network/`) ou o addon `network` estiver ausente, `boot.tscn` abre `res://gdscript/main.tscn`
   diretamente sem rede. Ambos jogam de forma idêntica.

Na primeira execução, `LanguagePrompt` pede que você escolha um idioma da interface (já destacando a localidade do seu
sistema operacional) antes do início do jogo e salva a escolha em `user://settings.cfg`. Execuções seguintes restauram
automaticamente as configurações salvas; abra **Configurações (F10)** e clique em **Redefinir tudo** para restaurar os
padrões (preservando os indicadores únicos de primeira execução). Em um clone novo, deixe a importação concluir antes de
abrir scripts ou rodar testes, e nunca copie uma pasta `.godot/` de outro projeto.

## O que você vê

O herói surge no centro de uma clareira cercada. A dica de controles ativa aparece no canto superior esquerdo e o
contador de FPS no canto superior direito.

- **Clique com BEM no chão:** Corre até esse ponto contornando obstáculos; um marcador de clique indica o destino.
- **Segurar BEM:** Guia continuamente atrás do cursor.
- **BDM + mouse:** Orbita a câmera. **Roda do mouse:** Aproxima ou afasta o zoom.
- **Segurar BDM e depois BEM:** Corre na direção frontal da câmera. **Segurar BEM e depois BDM:** Olha em volta
  mantendo o rumo. **BDM + WASD:** Move-se em relação à câmera.
- **Shift** ativa a corrida rápida (sprint), **Space (Espaço)** pula, **E** confirma avisos de ação e **F10** abre
  **Configurações**.

Veja [Controles](controls.md) para a referência completa.

Pontos de referência para explorar na demo:

- **Círculo Antigo** (noroeste do ponto inicial): Caminhe atrás das colunas para ver a silhueta do herói sob oclusão.
- **Acampamento dos Viajantes** (leste) e **Sítio do Poço** (sudoeste): Conheça os NPCs parados. O Cavaleiro patrulha
  do sítio até o labirinto de cercas vivas — bloqueie o caminho dele e ele se vira para você e fala após uma breve
  espera.
- **Pico dos Ventos** (nordeste): Dê um clique com BEM no topo para ver o herói percorrer a trilha em espiral.
- **Elementos de teste de busca de caminho:** O labirinto de cercas vivas, a plataforma com rampa e escadas e a
  armadilha em U perto do ponto inicial.
- **Fila de aparências do herói:** Todas as dez aparências do herói ficam em fila junto à muralha sul. Troque de
  aparência em **Configurações (F10) → Personagem → Aparência do herói**.
- **Plataforma de teletransporte** ao lado do Círculo Antigo: Pise na plataforma e pressione E (ou dê um clique com BEM
  no aviso de ação) para viajar até a **Ilha Solitária** e o **Acampamento do Eremita**. Use a plataforma da ilha
  ("Teletransporte: Vale Verde") para retornar.
- **Alavanca e braseiro** perto do ponto inicial: Aproxime-se da alavanca e confirme "Puxar a alavanca" com E ou com um
  clique com BEM para acender ou apagar o braseiro. Na Ilha Solitária, observe o veleiro contornar a margem.

## Jogar em rede

A demo em rede é iniciada pela própria cena: abra `res://gdscript/network/net_launcher.tscn` no editor e pressione F6
(**Run Current Scene** / Executar Cena Atual), ou execute `godot --path . res://gdscript/network/net_launcher.tscn` pelo
terminal. Até oito jogadores compartilham os mesmos níveis em um único servidor.

- **Teste local:** Forma mais rápida de testar multijogador na mesma máquina. Inicia um servidor headless e uma segunda
  janela de cliente à direita da tela, enquanto a janela inicial se torna o primeiro cliente. Passe `-- --local-test` na
  linha de comando para abrir diretamente nesse modo. Fechar a primeira janela encerra o servidor e a segunda janela
  automaticamente. O segundo cliente usa seu próprio arquivo de reconexão, então **Voltar ao jogo** sempre restaura a
  sessão da primeira janela.
- **Entrar:** Informe o endereço do servidor, a porta (`7777` por padrão) e o nome do jogador, depois clique em
  **Entrar**. Nomes duplicados são numerados automaticamente no servidor (por exemplo, "Andarilho 2").
- **Hospedar:** Inicia um servidor integrado e um cliente local no mesmo processo para que outros jogadores entrem pela
  porta escolhida. **F10** pausa o host enquanto nenhum outro jogador estiver conectado. Fechar a janela encerra o
  servidor para todos.
- **Servidor:** Abre uma janela de servidor dedicado listando os jogadores conectados. Para um servidor headless,
  execute `godot --headless --path . res://gdscript/network/net_server.tscn -- --port 7777`.
- **Voltar ao jogo:** Aparece apenas após um encerramento inesperado do cliente enquanto o servidor ainda reserva sua
  vaga (um minuto por padrão). Clique para reconectar ao seu herói exatamente de onde parou; o cliente nunca reconecta
  automaticamente.
- **Criptografia de rede (DTLS):** Na primeira execução, o inicializador pergunta uma vez se deseja configurar a
  criptografia DTLS opcional com um certificado autoassinado local (após a escolha de idioma caso nenhum idioma da
  interface tenha sido definido ainda, para que o diálogo de criptografia abra já traduzido). Recusar registra
  sua escolha e não pergunta mais; você pode ativar, desativar ou recriar o certificado a qualquer momento em
  **Configurações de rede** no inicializador ou em **Configurações (F10) → Rede**.

O que acontece em um cliente multijogador:

- Seu próprio herói responde imediatamente ao mouse e teclado via predição no cliente enquanto o servidor valida cada
  tick de física. Outros jogadores e NPCs são exibidos como réplicas de rede guiadas pelos instantâneos do servidor.
- Plataformas de teletransporte e a alavanca enviam solicitações ao servidor para que todos os jogadores vejam o mesmo
  resultado. Por padrão, acionar uma plataforma de teletransporte leva todos no nível juntos.
- Um pilar de luz marca onde outro jogador entra ou sai. Pressione **Tab** para alternar a câmera entre outros
  jogadores no seu nível e de volta ao seu herói (seu herói ignora comandos de movimento enquanto você observa outro
  jogador).
- A linha de status no canto inferior esquerdo exibe seu nome, endereço do servidor, contagem de jogadores no nível e no
  total, e tempo de ida e volta dos pacotes.
- Se a conexão cair, uma faixa superior mostra a contagem regressiva de reconexão e o botão **Sair**, enquanto outros
  jogadores veem um aviso de "sem conexão" acima do seu herói. Quando o tempo expira ou o servidor encerra, **OK** leva
  você de volta ao inicializador.
- **F10** abre **Configurações** sem pausar uma sessão multijogador; um host só pausa quando não há outros jogadores
  conectados.
- **F3** exibe ou oculta o painel de depuração de rede no canto inferior direito: tempo de ida e volta, perdas, tráfego,
  réplicas, predições e comandos; o painel de um host também lista seus jogadores. Para exibi-lo desde o início, passe
  `-- --net-debug` na linha de comando; o teste local repassa essa opção para a segunda janela.

## Configurações

Pressione F10 para abrir **Configurações** (pausa jogos solo) e Esc ou F10 para fechar. As alterações têm efeito
imediato e são salvas em `user://settings.cfg`. Para ocultar a dica no canto superior esquerdo, desative
**Configurações (F10) → Interface → Dica de controles e velocidade**; o idioma da interface fica na mesma aba.
Referência completa: [Configurações](settings.md).

## Executar os testes

```bash
godot --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd
```

Substitua `godot` pelo seu executável do Godot 4.7.2 ou 4.8 (no Windows, use o executável `_console.exe` para ver a
saída padrão e os códigos de retorno corretos). Em um clone novo, importe o projeto uma vez antes — no editor ou via
`godot --headless --path . --import`. Detalhes: [Testes](testing.md).

## Próximos passos

- [Migrar um jogo da versão 1.3.0](migration-2.0.md): conecte `NavigationMoverDrive` e atualize arquivos copiados da
  demo.
- [Transferir o herói da demo](integration.md#transferindo-o-herói-da-demo-para-o-seu-projeto): lista exata de
  arquivos, nível de teste mínimo e passos de verificação.
- [Configurações do herói](configurations.md): compare a configuração padrão com o movimento com mouse guiado por
  caminho e a exploração com câmera em acompanhamento.
- [Arquitetura](architecture.md): responsabilidades dos nós e fluxo de dados por tick.
- [Configuração do projeto](project-setup.md): camadas de física, ações do **Input Map** (Mapa de Entrada) e ajustes
  opcionais da demo.

---

*Esta página corresponde ao Iso & Orbit 2.0.1.*

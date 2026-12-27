# Backlog: Palco Abaixo

Fonte das issues iniciais. `~/.claude/templates/criar-issues.sh` lê este arquivo e cria uma issue por bloco `## `. Depois de criadas, a issue no GitHub é a fonte e este arquivo vira histórico.

Formato do bloco: `## título`, linhas de metadado (`id:`, `labels:`, `pai:` vira sub-issue, `depende:` vira "bloqueada por") e corpo em Markdown.

Status: Aprovado em 2026-12-25 (Lucas). As issues de aprovar testes, arquitetura e design saíram porque isso já foi feito.

## epic: Fundação
id: fundacao
labels: epic

Base do projeto antes de qualquer fase: esteira, testes, arquitetura, marca, telas e contas externas.

## epic: MVP
id: mvp
labels: epic
depende: fundacao

Protótipo cinza, fase completa de Torres e lançamento do Rio Grande do Sul.

## epic: Depois do lançamento
id: depois
labels: epic
depende: mvp

Versão em inglês e próximos estados. Novas histórias entram aqui.

## chore(ci): esteira de CI e lefthook rodando
id: ci
labels: fundacao
pai: fundacao

Rodar cada passo do CI localmente, `lefthook install`, ligar o CI no GitHub e marcar como obrigatório.

Aceite: PR de teste passa no CI; commit com segredo é barrado pelo hook.

## chore(net): cadastro do jogo na Epic
id: epic-cadastro
labels: fundacao
pai: fundacao

O Lucas cria o produto na Epic e guarda as credenciais fora do git. O repositório recebe só os nomes das variáveis.

Aceite: `.env.example` com os nomes; sala criada em teste local.

## chore(suporte): formulário e aviso de privacidade
id: formulario
labels: fundacao
pai: fundacao

O Lucas cria a conta na ferramenta aprovada. Formulário com tipo, mensagem e contato opcional com consentimento, mais aviso de privacidade.

Aceite: resposta enviada sem login em janela anônima, com jogo e versão registrados; exportar e apagar testados.

## chore(build): projeto vazio exportado para os três sistemas
id: esqueleto
labels: prototipo
pai: mvp
depende: ci

Criar `project.godot`, pastas, gdUnit4 e `export_presets.cfg`, copiando do Templo Torto o que a arquitetura lista. Conferir de novo as versões do ADR 0001 antes de instalar.

Aceite: os três arquivos saem do CI e abrem em máquina real.

## feat(net): dois jogadores com atraso simulado no mesmo Mac
id: rede-local
labels: prototipo
pai: mvp
depende: us-03

Boia, gangorra, objeto e dois personagens a 100 ms, conforme o ADR 0002.

Aceite: cinco travessias seguidas sem salto acima de 0,5 m; resultado registrado no ADR 0002.

## test(playtest): protótipo cinza com gente jogando
id: playtest
labels: prototipo
pai: mvp
depende: us-07, us-08

Roteiro com as perguntas da seção 13 do GDD, sozinho e em dupla.

Aceite: respostas registradas e decisão do Lucas: seguir, mudar ou parar.

## docs(design): prototipar e aprovar as telas
id: telas
labels: fatia-vertical, design
pai: mvp
depende: playtest

Um protótipo por tela de `design/telas.md`, com os tokens do `DESIGN.md`.

Aceite: toda tela do lançamento com protótipo e data de aprovação.

## feat(ui): menu, sala, HUD, pausa e fim de fase
id: interface
labels: fatia-vertical, design
pai: mvp
depende: telas, us-08, us-09, us-17

Telas T01, T03, T04, T05, T07, T09 e T11 no lugar dos textos e argumentos do protótipo. As outras telas ficam nas próprias histórias.

Aceite: cada tela igual ao protótipo aprovado, usável só com teclado ou só com controle; sala criada e acessada por código sem linha de comando.

## docs(assets): teste de arte de personagem e cenário
id: arte
labels: fatia-vertical, design
pai: mvp
depende: playtest

Costureira, saco, boia e um trecho de Torres na Godot, em 360 linhas.

Aceite: capturas em três tamanhos de janela aprovadas pelo Lucas.

## feat(audio): som e música do lançamento
id: audio
labels: lancamento
pai: mvp
depende: us-10

Efeitos das ações, madeira rangendo, uma faixa por cidade e uma para o chefe, com origem em `docs/ASSETS.md`.

Aceite: toda ação importante tem som e equivalente visual.

## US-01: peso muda o caminho
id: us-01
labels: feature, prototipo
pai: mvp
depende: esqueleto

Como jogador, quero que o chão responda ao meu peso, para planejar por onde passar.

Aceite: Dado uma boia, um elevador, uma gangorra ou uma trava, quando um peso conhecido fica sobre ela, então a peça chega à posição da tabela do GDD com diferença de até 0,5 grau ou 5 cm; trava aberta não fecha mais.

## US-02: andar e pular em 3D
id: us-02
labels: feature, prototipo
pai: mvp
depende: us-01

Como jogador, quero correr e pular com precisão, para atravessar a fase.

Aceite: Dado uma fase cinza com vãos de 3 m e degraus de 1,2 m, quando corro e pulo por 60 segundos, inclusive sobre peça que se move, então não atravesso o chão e a sombra de pouso marca onde vou cair.

## US-03: agarrar e arremessar
id: us-03
labels: feature, prototipo
pai: mvp
depende: us-02

Como jogador, quero agarrar e arremessar objetos e colegas, para mover peso.

Aceite: Dado algo ao alcance, quando agarro, então o peso dele soma ao meu e ando mais devagar; quando arremesso, então ele cai na distância da tabela; colega agarrado se solta ao pular; objeto que cai da fase volta em 3 segundos.

## US-04: quatro personagens
id: us-04
labels: feature, prototipo
pai: mvp
depende: us-03

Como jogador, quero personagens com peso e habilidade próprios, para jogar do meu jeito.

Aceite: Dado cada um dos quatro, quando uso a habilidade, então o feirante arremessa mais longe, o sanfoneiro pula de novo, a costureira plana e o pedreiro afunda o chão com a pancada, com os números do GDD.

## US-05: poderes que mudam o peso
id: us-05
labels: feature, fatia-vertical
pai: mvp
depende: us-03

Como jogador, quero poderes que mudam meu peso e que posso passar adiante, para inventar soluções.

Aceite: Dado um poder, quando o pego, então meu peso muda por 10 segundos; quando o arremesso para um colega, então ele passa a valer para o colega; nenhum caminho obrigatório pede poder.

## US-06: vidas da equipe
id: us-06
labels: feature, prototipo
pai: mvp
depende: us-02

Como equipe, queremos dividir as vidas, para cuidar uns dos outros.

No protótipo, as vidas aparecem como texto de depuração, não como tela.

Aceite: Dado uma fase, quando alguém cai, então a equipe perde uma vida e a pessoa volta em 2 segundos na última bandeira; quando as vidas acabam, então a fase recomeça com as vidas cheias.

## US-07: jogar sozinho sem internet
id: us-07
labels: feature, prototipo
pai: mvp
depende: us-04, us-06

Como jogador, quero jogar sozinho, para não depender de ninguém.

No protótipo, a fase abria direto; hoje abre pelo menu.

Aceite: Dado um computador sem internet, sem addon da Epic e sem credencial, quando começo uma fase, então ela abre e pode ser vencida com qualquer um dos quatro personagens.

## US-08: jogar com amigos pela internet
id: us-08
labels: feature, prototipo
pai: mvp
depende: rede-local, epic-cadastro

Como jogador, quero entrar na sala de um amigo com um código, para jogar junto de casas diferentes.

No protótipo, criar e entrar na sala é por argumento de linha de comando, sem tela. A tela da sala vem na issue `interface`.

Aceite: Dado dois computadores em redes diferentes, quando um cria a sala e o outro digita o código, então a fase começa sem mexer no roteador; com 100 ms de atraso, cinco travessias seguidas terminam sem salto acima de 0,5 m; quando um convidado cai, então a fase segue; quando quem hospeda sai, então todos veem o aviso em até 10 segundos.

## US-09: empurrão, pedaços e coroa
id: us-09
labels: feature, fatia-vertical
pai: mvp
depende: us-03

Como jogador, quero atrapalhar de leve e disputar os pedaços, para rir com o grupo.

Aceite: Dado uma fase em grupo, quando empurro alguém, então a pessoa anda 2 m e só posso repetir depois de 1 segundo; ao fim, o grupo soma os pedaços e quem pegou mais entra de coroa na fase seguinte, com coroa para todos em caso de empate.

## US-10: fase Torres
id: us-10
labels: feature, fatia-vertical
pai: mvp
depende: us-07, us-08, us-09, us-17, interface, arte

Como jogador, quero atravessar a praia e as falésias de Torres, para recuperar a lona.

Aceite: Dado cada personagem sozinho e cada grupo de 2 a 4, nas três dificuldades, quando sigo o caminho obrigatório, então ele pode ser vencido; a fase tem 5 pedaços e apresenta a boia.

## US-11: fase Gramado
id: us-11
labels: feature, lancamento
pai: mvp
depende: us-10

Como jogador, quero atravessar a serra e o chocolate de Gramado, para recuperar as luzes.

Aceite: Dado cada personagem sozinho e cada grupo de 2 a 4, nas três dificuldades, quando sigo o caminho obrigatório, então ele pode ser vencido; a fase tem 5 pedaços e apresenta o elevador de contrapeso.

## US-12: fase Bento Gonçalves
id: us-12
labels: feature, lancamento
pai: mvp
depende: us-10

Como jogador, quero atravessar o trem e a uva de Bento Gonçalves, para recuperar o som.

Aceite: Dado cada personagem sozinho e cada grupo de 2 a 4, nas três dificuldades, quando sigo o caminho obrigatório, então ele pode ser vencido; a fase tem 5 pedaços e apresenta a gangorra nos vagões.

## US-13: fase São Miguel das Missões
id: us-13
labels: feature, lancamento
pai: mvp
depende: us-10

Como jogador, quero atravessar os restos do palco em volta das ruínas, para recuperar o tablado.

Aceite: Dado cada personagem sozinho e cada grupo de 2 a 4, nas três dificuldades, quando sigo o caminho obrigatório, então ele pode ser vencido; a fase tem 5 pedaços e apresenta a tábua frágil; nenhuma ruína quebra ou é alvo de piada.

## US-14: fase Porto Alegre e chefe
id: us-14
labels: feature, lancamento
pai: mvp
depende: us-11, us-12, us-13

Como jogador, quero enfrentar a churrasqueira gigante em Porto Alegre, para fechar o estado.

Aceite: Dado cada personagem sozinho e cada grupo de 2 a 4, nas três dificuldades, quando junto o peso pedido na borda da grelha por 2 segundos, então ela vira; na terceira vez o chefe cai e o estado termina.

## US-15: mapa com caminho
id: us-15
labels: feature, fatia-vertical
pai: mvp
depende: telas, us-18

Como jogador, quero um mapa com caminho, para escolher a cidade.

Aceite: Dado uma fase vencida, quando volto ao mapa, então a próxima está livre e as vencidas podem ser repetidas; online, vale o mapa de quem abriu a sala.

## US-16: história em cenas curtas
id: us-16
labels: feature, fatia-vertical
pai: mvp
depende: telas

Como jogador, quero cenas curtas antes e depois de cada cidade, para acompanhar a história.

Aceite: Dado uma cidade, quando entro e quando venço, então vejo uma cena de até 20 segundos, com texto; sozinho posso pular na hora, e em grupo ela pula quando todos aceitam.

## US-17: três dificuldades
id: us-17
labels: feature, fatia-vertical
pai: mvp
depende: us-06

Como jogador, quero fácil, médio e difícil, para ajustar o desafio.

Aceite: Dado a escolha antes da fase, quando mudo a dificuldade, então mudam as vidas da equipe, os obstáculos e a inclinação do chão, conforme o GDD, e o peso das pessoas não muda.

## US-18: progresso guardado
id: us-18
labels: feature, fatia-vertical
pai: mvp
depende: us-07

Como jogador, quero que meu progresso fique guardado, para continuar depois.

Aceite: Dado progresso salvo, quando o jogo fecha no meio da gravação ou abre um arquivo de versão antiga, então o progresso anterior continua legível; arquivo de versão mais nova não é sobrescrito; online, a vitória é gravada para todos que chegaram.

## US-19: opções e acessibilidade
id: us-19
labels: feature, fatia-vertical
pai: mvp
depende: telas

Como jogador, quero ajustar som, controles, texto e movimento, para jogar com conforto.

Aceite: Dado as opções, quando mudo algo e reabro o jogo, então a escolha continua valendo; tudo funciona só com teclado ou só com controle, e os ícones de botão acompanham o aparelho em uso.

## US-20: falar com a gente
id: us-20
labels: feature, lancamento
pai: mvp
depende: telas, formulario

Como quem joga, comprou ou instalou, quero pedir ajuda, avisar de erro ou mandar ideia, para o jogo melhorar.

Aceite: Dado o menu ou a pausa, quando escolho Fale com a gente, então o formulário abre no navegador com jogo e versão, e nada mais, no endereço; o contato é opcional e pede consentimento; sem navegador, a tela mostra o endereço para copiar.

## US-21: baixar e abrir
id: us-21
labels: feature, lancamento
pai: mvp
depende: us-05, us-08, us-09, us-14, us-15, us-16, us-17, us-19, us-20, audio, loja

Como jogador de Mac, Windows ou Linux, quero baixar e abrir sem ajuda, para jogar com qualquer amigo.

Aceite: Dado um usuário novo no Mac e no Windows e um Linux recém-instalado, todos sem dados do jogo, quando sigo as instruções da página, então o jogo abre e entra na mesma sala que os outros dois.

## US-22: versão em inglês
id: us-22
labels: feature, depois-do-lancamento
pai: depois
depende: us-21

Como jogador de fora do Brasil, quero jogar em inglês, para entender a história.

Aceite: Dado a opção de idioma, quando escolho inglês, então todo o texto aparece em inglês, com o nome Stage Down, o logo em inglês e um ícone sem a letra P.

## docs(loja): página, capa e imagens da loja
id: loja
labels: lancamento, design
pai: mvp
depende: us-14

Capa com o logo sobre arte do jogo, imagens de cada cidade, texto da página, instruções para abrir, aviso de privacidade e declaração de uso de IA.

Aceite: página completa em rascunho, aprovada pelo Lucas antes de publicar.

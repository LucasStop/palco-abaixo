# GDD: Palco Abaixo (Stage Down)

Documento de design do jogo: regras, conteúdo e sensação. Histórias e aceite ficam no [PRD](PRD.md); visual no [DESIGN](../DESIGN.md); origem dos arquivos em [ASSETS](ASSETS.md).

Status: aprovado em 2026-12-25 (Lucas).

Como ler: o que não tem marca foi decidido pelo Lucas em 2026-12-25. O que tem **(proposta)** foi sugerido por IA e aceito como ponto de partida nessa aprovação; pode mudar com o protótipo.

## 1. Resumo
- **Em uma frase:** a turma atravessa um Brasil exagerado para recolher os pedaços da maior festa do país, e o peso de cada pessoa muda o caminho.
- **Gênero, câmera e jogadores:** plataforma 3D em linha, com começo e fim, no estilo de Super Mario 3D World. De 1 a 4 pessoas, sozinho ou online. Câmera oblíqua que acompanha cada jogador (proposta).
- **Duração:** 5 fases de 4 a 6 minutos (proposta), cerca de meia hora no lançamento.
- **Clima:** engraçado.
- **Pilares**, em ordem de desempate (proposta):
  1. O peso explica tudo. Quem afunda, vira ou despenca entende por quê.
  2. Ninguém fica preso. Toda fase dá para vencer sozinho, com qualquer personagem.
  3. Atrapalhar é permitido, estragar não. O empurrão rende risada e o grupo ainda chega junto.

### Parentes próximos e o que muda

| Jogo | Em comum | O que muda aqui |
|---|---|---|
| Super Mario 3D World | Fases 3D em linha, mapa com caminho | O peso de cada um muda a fase |
| PEAK | Subir em grupo, humor de queda | Fases curtas com história, possíveis sozinho |
| Chained Together | Depender do outro para avançar | Sem corrente: cada um anda livre |
| Templo Torto, do mesmo estúdio | Chão que inclina com o peso | Lá é uma arena de saque; aqui é percurso, com habilidades e história |

## 2. Ciclo de jogo
- **A cada segundo:** correr, pular, olhar o que o chão faz com o seu peso, agarrar e arremessar.
- **A cada fase:** achar o caminho, mover peso para abrir passagem, procurar pedaços da festa, chegar junto.
- **Entre fases:** cena curta, coroa de brincadeira, próxima cidade no mapa.

## 3. Regras

### Peso
Peso é um número inteiro, e a peça do cenário responde à soma do peso que está sobre ela (proposta). Na gangorra, conta também a distância até o centro.

| Quem ou o quê | Peso (proposta) |
|---|---|
| Costureira | 1 |
| Sanfoneiro | 2 |
| Feirante | 3 |
| Pedreiro | 4 |
| Saco | 1 |
| Caixa | 2 |
| Barril | 3 |

1. Quem carrega alguma coisa soma o peso dela ao seu (proposta).
2. No ar, o peso não conta para a peça de onde a pessoa saiu (proposta). Pular alivia o chão.
3. O peso vem da pessoa e do que ela carrega. Dificuldade não muda peso, só o cenário.

### Peças de cenário que reagem ao peso (proposta)

| Peça | O que faz | Aparece primeiro em |
|---|---|---|
| Boia | Afunda conforme o peso e volta quando alivia | Torres |
| Elevador de contrapeso | Dois lados ligados; o mais pesado desce | Gramado |
| Gangorra | Inclina para o lado com mais peso vezes distância | Bento Gonçalves |
| Tábua frágil | Quebra com a pancada do pedreiro ou com um objeto arremessado; volta em 3 s | São Miguel das Missões |
| Trava de peso | Abre quando recebe o peso pedido e **fica aberta** | todas |

### Nenhum caminho sem saída
Regra decidida: toda fase é possível sozinho, com qualquer personagem, nas três dificuldades. Para garantir isso (proposta):
1. Cada passagem obrigatória declara em dado o peso mínimo, o peso máximo e o peso solto por perto.
2. O mínimo nunca passa de 1 mais o peso solto por perto. A costureira sozinha abre tudo.
3. O máximo nunca é menor que 4. O pedreiro sozinho passa por tudo; em gangorra que o faria escorregar, há contrapeso solto do mesmo lado de onde ele chega.
4. Grupo pesado passa um de cada vez. Passagem aberta não fecha, então ninguém fica para trás.
5. Vão obrigatório tem no máximo 3 m e degrau obrigatório no máximo 1,2 m. Nenhum caminho obrigatório exige segundo pulo, planar, arremesso longo ou pancada.
6. O peso solto fica do mesmo lado da passagem que ele abre. Se for preciso carregá-lo por um vão, o vão tem no máximo 2 m, porque quem carrega pula menos longe.
7. Objeto solto que cai da fase volta ao lugar de origem em 3 segundos.

### Agarrar e arremessar
1. Dá para agarrar objetos e também colegas (colegas: proposta). Serve para mover peso de um lugar para outro.
2. Quem está carregado se solta apertando pular (proposta).
3. Carregando, a pessoa anda mais devagar, conforme o peso (proposta).
4. O mesmo botão agarra e arremessa. Quem é agarrado larga o que carregava, e quem carrega larga tudo ao cair (a confirmar). Não há como só soltar sem arremessar (a confirmar).

### Empurrão
Um toque empurra quem está na frente (proposta). Tem intervalo de 1 segundo e não vale para quem acabou de voltar de uma queda (proposta). Fora do empurrão, os corpos não se bloqueiam (proposta), para ninguém travar passagem estreita nem depender da rede para andar.

### Poderes (proposta)
No lançamento, os poderes só mudam o peso. Cada pessoa leva um por vez e pode arremessá-lo para outra: é assim que se trocam.

| Poder | Efeito | Duração |
|---|---|---|
| Balão de festa | Peso cai para 1 | 10 s |
| Saco de milho | Peso sobe 2 | 10 s |

Poder nunca é exigido no caminho obrigatório.

### Queda, vidas e recomeço
1. As vidas são da equipe. Cada queda gasta uma, de quem quer que seja.
2. Quem cai volta em 2 segundos na última bandeira alcançada (proposta).
3. Acabaram as vidas, a fase recomeça, com as vidas cheias.
4. A bandeira vale para o grupo inteiro assim que uma pessoa encosta nela (proposta).

### Fim da fase
1. A fase termina quando todos os conectados estão na chegada (proposta). Quem está voltando de uma queda é esperado.
2. Quem chega antes pode voltar para ajudar ou procurar pedaços (proposta).

### Pedaços da festa e coroa
1. Cada fase esconde pedaços da festa. O grupo soma o total para a história.
2. Quem pegou mais ganha uma coroa de brincadeira, usada na fase seguinte (proposta). Empate dá coroa a todos os empatados (proposta).
3. São 5 pedaços por fase, 25 no lançamento, e todo pedaço pode ser alcançado sozinho por qualquer personagem (proposta).
4. Faltar pedaço não bloqueia a história (proposta).

### Dificuldade
Escolhida ao entrar na fase, por quem abriu a sala (proposta). Muda só vidas e perigos.

| | Fácil | Médio | Difícil |
|---|---|---|---|
| Vidas da equipe, uma pessoa (proposta) | 8 | 5 | 3 |
| Vidas a mais por pessoa extra (proposta) | 1 | 1 | 1 |
| Obstáculos | poucos | normal | mais |
| Chão que inclina | menos | normal | mais |

### Casos de borda (proposta)
- **Entrar no meio:** espera na sala e joga a fase seguinte.
- **Alguém cai da conexão:** o que carregava cai no lugar, o grupo segue e as vidas não mudam.
- **Quem abriu a sala sai:** a fase termina para todos com aviso. As fases já vencidas continuam salvas.
- **Pausa sozinho:** o jogo para. **Pausa online:** só abre o menu de quem pausou.
- **Todos voltando ao mesmo tempo:** normal, enquanto houver vida.

## 4. Números de balanceamento
Todos são proposta e moram em `data/balance.tres`.

| Número | Valor inicial |
|---|---|
| Velocidade | 5 m/s; menos 0,5 por unidade de peso carregada, mínimo 3 |
| Gravidade | 20 m/s² |
| Altura do pulo | 1,6 m, 0,8 s no ar, cerca de 4 m de distância |
| Segundo pulo do sanfoneiro | 1,2 m |
| Queda da costureira planando | 1,5 m/s |
| Arremesso | 6 m; feirante 9 m |
| Empurrão | 2 m |
| Boia | afunda 0,25 m por unidade de peso |
| Gangorra | meia barra de 3 m; escorrega acima de 20 graus; inclina no máximo 35 |
| Rigidez da gangorra | fácil 1,25; médio 1,5; difícil 2 graus por unidade de peso e metro |

Números que faltavam e foram escolhidos ao programar o protótipo. **(a confirmar)**: o Lucas ainda não viu.

| Número | Valor inicial |
|---|---|
| Boia | desce e sobe a 1 m/s; afunda no máximo 2,5 m |
| Elevador | cada lado anda 1,2 m para cima ou para baixo do meio, a 1 m/s; pesos iguais voltam ao meio |
| Gangorra | gira a 30 graus por segundo |
| Desnível que se sobe andando | 0,25 m |
| Escorregar | 1 m/s ao passar de 20 graus, mais 0,5 m/s por grau, até 8 m/s |
| Passagem da trava | desce a 2 m/s |
| Alcance de agarrar | 1,6 m |
| Poderes | veste quem chega a 1 m, com as mãos livres; o botão de agarrar o arremessa quando não há nada à mão nem por perto; pega o colega no caminho; os 10 s contam desde que alguém pega e não recomeçam ao passar; gasto ou de quem caiu, volta ao lugar em 3 s |
| Empurrão | o tranco dura 0,4 s; alcança quem está a até 1,6 m, 60 graus para cada lado; quem voltou de uma queda fica 2 s protegido |
| Pedaços | pega quem chega a 1 m; coroa só em grupo e só para quem pegou ao menos um |
| Obstáculos da fase cinza | muretas de 0,8 m que se pulam: 1 no fácil, 2 no médio, 4 no difícil |
| Pancada do pedreiro | soma 4 de peso por 1 s, só com o pé no chão; pode repetir em seguida |
| Alcance da bandeira | 1,5 m, com o pé no chão |
| Resultado na tela antes de recomeçar | 1,5 s |
| Arremesso | sobe 1 m acima da mão; a distância conta do chão de quem arremessa |

### Elevador em Gramado
O elevador entra na fase de três jeitos: 1,2 m acima do chão, para subir a serra (pisa em cima, ele desce, e a saída fica no alto); na altura do chão, para descer; e com carga de 5 do outro lado, que segura no alto qualquer pessoa sozinha e desce com duas pesadas.

### Gangorra em Bento Gonçalves
Cada gangorra é um vagão-prancha sobre um truque, com as pontas listradas. Todas têm um saco solto na plataforma ou no vagão de onde se chega, para o pedreiro equilibrar no difícil. A primeira fica na altura do chão; as outras servem de degrau para subir e para descer.

### Tábua frágil em São Miguel das Missões
A tábua é um pedaço claro e rachado do tablado. Quebra na hora com a pancada do pedreiro (enquanto ela durar, 1 s) ou quando um objeto arremessado pousa nela. Andar, pular, carregar peso, largar um objeto, arremessar um colega ou um poder não a quebra. Volta em 3 s e, no último meio segundo, cresce no lugar para avisar. Quem ficou embaixo passa por ela pulando.

No caminho, ela é o chão que não convém quebrar. Fora dele, duas tábuas tampam buracos de 1,2 m com um pedaço da festa dentro, e cada uma tem um saco solto por perto: qualquer personagem quebra a tampa sozinho.

As ruínas, os arcos e a cruz são só paisagem, inteiros e fora do alcance. O que se pisa e o que quebra é terra ou pedaço do palco.

### Conta da gangorra
Uma pessoa parada na ponta, a 3 m do centro:

| | Fácil | Médio | Difícil |
|---|---|---|---|
| Costureira | 3,75 | 4,5 | 6 |
| Sanfoneiro | 7,5 | 9 | 12 |
| Feirante | 11,25 | 13,5 | 18 |
| Pedreiro | 15 | 18 | 24, escorrega |
| Pedreiro, com um saco na outra ponta | 11,25 | 13,5 | 18 |

No difícil o pedreiro escorrega se parar na ponta, e um saco do outro lado resolve. É o tipo de situação que o jogo procura.

## 5. Controles (proposta)

| Ação | Teclado e mouse | Controle |
|---|---|---|
| Andar | WASD | Analógico esquerdo |
| Pular | Espaço | A / Cruz |
| Agarrar e arremessar | E | X / Quadrado |
| Habilidade | Espaço no ar ou Ctrl, conforme o personagem | A no ar ou B / Círculo |
| Empurrar | F | Y / Triângulo |
| Apontar um lugar | Botão do meio | Direcional para cima |
| Pausar | Esc | Start |

O lugar apontado aparece para a equipe por 4 s, com o ícone de quem apontou. Dá para apontar uma vez por segundo, até 30 m do personagem. No controle, o lugar fica 3 m à frente (proposta; números em `data/balance.tres`).

Toda tecla pode ser trocada. Não há voz no jogo.

## 6. Personagens
Uma turma de pessoas estilizadas. Peso e habilidade mudam; velocidade e pulo são iguais para todos (proposta).

| Personagem | Peso | Habilidade | Silhueta (proposta) |
|---|---|---|---|
| Feirante | pesado | Arremessa mais longe | Avental, caixote nas costas |
| Sanfoneiro | médio | O fole dá um segundo pulo | Sanfona aberta no peito |
| Costureira | leve | Plana com o pano | Pano comprido e fita métrica |
| Pedreiro | muito pesado | Pancada que afunda o chão | Capacete e marreta |

- Cada pessoa escolhe um personagem diferente na sala (proposta). Sozinho, dá para trocar entre fases.
- Cada personagem tem cor e símbolo, para não depender só de cor (proposta).
- Animações do lançamento (proposta): parado, andar, pular, cair, planar, segundo pulo, pancada, agarrar, carregar, arremessar, empurrar, ser carregado, escorregar, comemorar.

## 7. História
A festa desabou. O maior palco de festa do país tombou por excesso de peso e espalhou tudo. A turma recolhe os pedaços antes da noite da festa, estado por estado, do Sul até o Norte.

A história aparece em cenas curtas antes e depois de cada cidade. Cada cena dura até 20 segundos, com texto, e pode ser pulada quando todos concordam (proposta).

## 8. Fases do lançamento: Rio Grande do Sul
Cidades com nome real em versão exagerada: quem mora lá reconhece, mas tudo é maior, torto e engraçado. A região vem no mapa com caminho, no estilo de Super Mario World.

| Ordem | Cidade | Lugar | Peça nova (proposta) | Pedaço principal recuperado (proposta) |
|---|---|---|---|---|
| 1 | Torres | Praia e falésias | Boia | Lona do toldo |
| 2 | Gramado | Serra e chocolate | Elevador de contrapeso | Cordão de luzes |
| 3 | Bento Gonçalves | Uva e trem | Gangorra nos vagões | Caixas de som |
| 4 | São Miguel das Missões | Ruínas | Tábua frágil | Tablado |
| 5 | Porto Alegre | Cidade grande, com o chefe | Tudo junto | Letreiro da festa |

**Cuidado com São Miguel das Missões (proposta):** as ruínas são patrimônio e lembram a história do povo Guarani. O que balança e quebra é pedaço do palco caído em volta. A ruína nunca é destruída nem vira piada.

### Chefe: churrasqueira gigante
Depois da última bandeira fica a churrasqueira: duas bordas fixas, a 4 m do centro cada uma, ligadas por dois espetos que giram e servem de plataforma. O peso da turma faz a grelha virar:
1. Uma placa mostra a borda que pede peso, e quanto. Começa pela borda de longe e alterna: longe, perto, longe.
2. Quem está nos espetos é arrastado contra quem vai para a borda pedida.
3. Peso bastante na borda pedida por 2 segundos seguidos vira a grelha e derruba carvão. Sair antes zera a conta.
4. A cada virada, os espetos giram mais rápido: 1, 1,75 e 2,5 m/s.
5. Na terceira virada a churrasqueira cai e a fase acaba. Não há chegada.

A grelha vira com 4 (fácil), 6 (médio) ou 8 (difícil) de peso vezes distância: peso 1, 2 e 2 na borda. A costureira sozinha faz 4 e, segurando um saco de sal, 8. Então vence nas três. Peso solto numa borda conta, mas cai na brasa quando a grelha vira e volta ao lugar. Quem cai entre os espetos perde uma vida, como em qualquer queda.

Só a grelha do meio tomba, e só no desenho: as bordas não se mexem debaixo de ninguém. O letreiro da festa fica preso no fundo e é o que a turma veio buscar.

### Depois do lançamento
Cada estado tem 5 fases, com chefe no fim. O próximo é Santa Catarina (proposta). Os 26 estados e o Distrito Federal dariam 135 fases. As três ideias completas (peso, poderes que se trocam, agarrar e arremessar) crescem nas atualizações.

## 9. Som e música (proposta)
- Madeira rangendo avisa que uma peça está perto do limite, junto com poeira e tremor.
- Cada personagem pesa no som do passo.
- Uma faixa por cidade e uma para o chefe. A sanfona aparece em todas.
- Toda ação importante responde em som e imagem, sem mudar o estado do jogo.

## 10. Progressão
- Fases são liberadas em ordem no mapa. Fase vencida pode ser repetida (proposta).
- Online, vale o mapa de quem abriu a sala, e a vitória é gravada para todos que chegaram (proposta).
- Guarda por fase: vencida, melhor dificuldade e pedaços achados (proposta).

## 11. Acessibilidade (proposta)
- Teclas e botões configuráveis; segurar ou alternar para agarrar.
- Sombra redonda e marca de pouso embaixo de cada personagem, sempre visíveis.
- Reduzir movimento, tamanho do texto, legendas para sons importantes.
- Perigo nunca depende só de cor ou só de som.

## 12. Fora do primeiro lançamento
Duas pessoas no mesmo computador, roupas e enfeites, outros idiomas, criador de fases, outros estados. Também ficam fora (proposta): voz, jogar com desconhecidos, ranking, celular e console.

## 13. Perguntas do protótipo e do playtest
1. A pessoa entende em um minuto que o peso muda o chão?
2. Dá para julgar a distância do pulo com câmera ortográfica? Se não, mudar a câmera antes de fazer arte.
3. Os quatro personagens são divertidos sozinhos, ou alguém vira obrigação?
4. O empurrão faz rir ou irrita?
5. Com 100 ms de atraso, andar em peça que se move continua firme?
6. Pedem para jogar de novo?

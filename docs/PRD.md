# PRD: Palco Abaixo (Stage Down)

Jogo de plataforma 3D para 1 a 4 pessoas, sozinho ou online, em que o peso de cada uma muda a fase. Regras completas no [GDD](GDD.md).

Status: aprovado em 2026-12-25 (Lucas).

## Problem Statement
Grupos pequenos de amigos querem jogos curtos, baratos e engraçados, mas muitos deles não funcionam para quem está sozinho naquele dia. E são raros os que mostram o Brasil como lugar de verdade, com cidade que quem mora lá reconhece. Para o Lucas, o jogo também amplia o que o Templo Torto ensinou.

## Solution
Cinco fases curtas no Rio Grande do Sul, com uma história completa de cerca de meia hora. Uma ideia central, o peso, atravessa tudo. Todas as fases dão para vencer sozinho ou em grupo, com qualquer personagem, em três dificuldades.

## User Stories
Cada história tem critério de aceite, que vira teste ([TESTING.md](TESTING.md), Rastreabilidade). História com tela aparece em [../design/telas.md](../design/telas.md).

Marcos: "P" é o protótipo cinza; "V", uma fase completa com arte (Torres); "L", o lançamento; "D", depois dele. Os critérios com números são proposta, como no GDD.

| ID | Marco | História | Critério de aceite (dado / quando / então) |
|---|---|---|---|
| US-01 | P | Como jogador, quero que o chão responda ao meu peso, para planejar por onde passar | Dado uma boia, um elevador, uma gangorra ou uma trava, quando um peso conhecido fica sobre ela, então a peça chega à posição da tabela do GDD com diferença de até 0,5 grau ou 5 cm; trava aberta não fecha mais |
| US-02 | P | Como jogador, quero correr e pular com precisão, para atravessar a fase | Dado uma fase cinza com vãos de 3 m e degraus de 1,2 m, quando corro e pulo por 60 segundos, inclusive sobre peça que se move, então não atravesso o chão e a sombra de pouso marca onde vou cair |
| US-03 | P | Como jogador, quero agarrar e arremessar objetos e colegas, para mover peso | Dado algo ao alcance, quando agarro, então o peso dele soma ao meu e ando mais devagar; quando arremesso, então ele cai na distância da tabela; colega agarrado se solta ao pular; objeto que cai da fase volta em 3 segundos |
| US-04 | P | Como jogador, quero personagens com peso e habilidade próprios, para jogar do meu jeito | Dado cada um dos quatro, quando uso a habilidade, então o feirante arremessa mais longe, o sanfoneiro pula de novo, a costureira plana e o pedreiro afunda o chão com a pancada, com os números do GDD |
| US-05 | V | Como jogador, quero poderes que mudam meu peso e que posso passar adiante, para inventar soluções | Dado um poder, quando o pego, então meu peso muda por 10 segundos; quando o arremesso para um colega, então ele passa a valer para o colega; nenhum caminho obrigatório pede poder |
| US-06 | P | Como equipe, queremos dividir as vidas, para cuidar uns dos outros | Dado uma fase, quando alguém cai, então a equipe perde uma vida e a pessoa volta em 2 segundos na última bandeira; quando as vidas acabam, então a fase recomeça com as vidas cheias |
| US-07 | P | Como jogador, quero jogar sozinho, para não depender de ninguém | Dado um computador sem internet, sem addon da Epic e sem credencial, quando começo uma fase, então ela abre e pode ser vencida com qualquer um dos quatro personagens |
| US-08 | P | Como jogador, quero entrar na sala de um amigo com um código, para jogar junto de casas diferentes | Dado dois computadores em redes diferentes, quando um cria a sala e o outro digita o código, então a fase começa sem mexer no roteador; com 100 ms de atraso, cinco travessias seguidas terminam sem salto acima de 0,5 m; quando um convidado cai, então a fase segue; quando quem hospeda sai, então todos veem o aviso em até 10 segundos |
| US-09 | V | Como jogador, quero atrapalhar de leve e disputar os pedaços, para rir com o grupo | Dado uma fase em grupo, quando empurro alguém, então a pessoa anda 2 m e só posso repetir depois de 1 segundo; ao fim, o grupo soma os pedaços e quem pegou mais entra de coroa na fase seguinte, com coroa para todos em caso de empate |
| US-10 | V | Como jogador, quero atravessar a praia e as falésias de Torres, para recuperar a lona | Dado cada personagem sozinho e cada grupo de 2 a 4, nas três dificuldades, quando sigo o caminho obrigatório, então ele pode ser vencido; a fase tem 5 pedaços e apresenta a boia |
| US-11 | L | Como jogador, quero atravessar a serra e o chocolate de Gramado, para recuperar as luzes | Dado cada personagem sozinho e cada grupo de 2 a 4, nas três dificuldades, quando sigo o caminho obrigatório, então ele pode ser vencido; a fase tem 5 pedaços e apresenta o elevador de contrapeso |
| US-12 | L | Como jogador, quero atravessar o trem e a uva de Bento Gonçalves, para recuperar o som | Dado cada personagem sozinho e cada grupo de 2 a 4, nas três dificuldades, quando sigo o caminho obrigatório, então ele pode ser vencido; a fase tem 5 pedaços e apresenta a gangorra nos vagões |
| US-13 | L | Como jogador, quero atravessar os restos do palco em volta das ruínas, para recuperar o tablado | Dado cada personagem sozinho e cada grupo de 2 a 4, nas três dificuldades, quando sigo o caminho obrigatório, então ele pode ser vencido; a fase tem 5 pedaços e apresenta a tábua frágil; nenhuma ruína quebra ou é alvo de piada |
| US-14 | L | Como jogador, quero enfrentar a churrasqueira gigante em Porto Alegre, para fechar o estado | Dado cada personagem sozinho e cada grupo de 2 a 4, nas três dificuldades, quando junto o peso pedido na borda da grelha por 2 segundos, então ela vira; na terceira vez o chefe cai e o estado termina |
| US-15 | V | Como jogador, quero um mapa com caminho, para escolher a cidade | Dado uma fase vencida, quando volto ao mapa, então a próxima está livre e as vencidas podem ser repetidas; online, vale o mapa de quem abriu a sala |
| US-16 | V | Como jogador, quero cenas curtas antes e depois de cada cidade, para acompanhar a história | Dado uma cidade, quando entro e quando venço, então vejo uma cena de até 20 segundos, com texto; sozinho posso pular na hora, e em grupo ela pula quando todos aceitam |
| US-17 | V | Como jogador, quero fácil, médio e difícil, para ajustar o desafio | Dado a escolha antes da fase, quando mudo a dificuldade, então mudam as vidas da equipe, os obstáculos e a inclinação do chão, conforme o GDD, e o peso das pessoas não muda |
| US-18 | V | Como jogador, quero que meu progresso fique guardado, para continuar depois | Dado progresso salvo, quando o jogo fecha no meio da gravação ou abre um arquivo de versão antiga, então o progresso anterior continua legível; arquivo de versão mais nova não é sobrescrito; online, a vitória é gravada para todos que chegaram |
| US-19 | V | Como jogador, quero ajustar som, controles, texto e movimento, para jogar com conforto | Dado as opções, quando mudo algo e reabro o jogo, então a escolha continua valendo; tudo funciona só com teclado ou só com controle, e os ícones de botão acompanham o aparelho em uso |
| US-20 | L | Como quem joga, comprou ou instalou, quero pedir ajuda, avisar de erro ou mandar ideia, para o jogo melhorar | Dado o menu ou a pausa, quando escolho Fale com a gente, então o formulário abre no navegador com jogo e versão, e nada mais, no endereço; o contato é opcional e pede consentimento; sem navegador, a tela mostra o endereço para copiar |
| US-21 | L | Como jogador de Mac, Windows ou Linux, quero baixar e abrir sem ajuda, para jogar com qualquer amigo | Dado um usuário novo no Mac e no Windows e um Linux recém-instalado, todos sem dados do jogo, quando sigo as instruções da página, então o jogo abre e entra na mesma sala que os outros dois |
| US-22 | D | Como jogador de fora do Brasil, quero jogar em inglês, para entender a história | Dado a opção de idioma, quando escolho inglês, então todo o texto aparece em inglês, com o nome Stage Down, o logo em inglês e um ícone sem a letra P |

## Implementation Decisions
- Godot 4.7.2 com GDScript tipado, com partes copiadas do Templo Torto: [ADR 0001](adr/0001-stack.md).
- Movimento e peças por conta própria, decididos por quem hospeda: [ADR 0002](adr/0002-fisica-e-rede.md).
- Sem servidor, banco de dados nem cadastro.
- Suporte por formulário externo, aberto por botão no jogo. Ferramenta: Tally ([ARCHITECTURE](ARCHITECTURE.md)).

## Design Decisions
- Marca, cores e interface: [../DESIGN.md](../DESIGN.md) e [guia de marca](../design/brand/README.md).
- 3D com cara de pixel art, com contorno, clima de cartaz de festa.
- Lançamento só em português. Todo texto já nasce em arquivo de tradução.

## Testing Decisions
- Estratégia por parte: [TESTING.md](TESTING.md).
- O teste mais importante confere que toda fase é possível para os 4 personagens sozinhos e todos os grupos, nas três dificuldades.
- Diversão e sensação de controle só são aprovadas com gente jogando.

## Out of Scope
- Do lançamento: duas pessoas no mesmo computador, roupas e enfeites, outros idiomas, criador de fases, outros estados.
- Proposta: voz, jogar com desconhecidos, ranking, celular e console.

## Medidas de sucesso (proposta)
- **Protótipo:** o agente testa no Mac e no Nitro, sozinho e com as duas máquinas na mesma sala, e tudo funciona. Quando o Lucas joga, o sinal bom é: ele entende o peso, acerta o pulo e quer jogar de novo. Se não, a ideia muda antes da arte. O teste com três pessoas foi adiado em 2026-12-26; o teste do Lucas não trava. A diversão que ninguém testou é um risco aceito.
- **Lançamento:** três pessoas de fora terminam o Rio Grande do Sul, uma em cada sistema, sem ajuda.

## Further Notes
- O lançamento fica em cerca de meia hora, abaixo da hora combinada para os outros jogos. O Lucas aceitou isso porque o próximo estado vem logo em seguida.
- "Downstage" é marca registrada no INPI, classe 41 (923912053). É parecida com Stage Down: consultar um profissional antes de registrar ou lançar em inglês.

### Decisões da revisão
Propostas que estavam abertas e valem desde a aprovação de 2026-12-25:
1. Cada pessoa escolhe um personagem diferente.
2. Os dois poderes que mudam o peso entram no lançamento, e só esses dois.
3. Online, a vitória conta para todos que chegaram.
4. Quem entra no meio espera a próxima fase. A saída de alguém não muda as vidas.
5. O Rio Grande do Sul sai grátis no itch.io. Steam quando houver mais estados.

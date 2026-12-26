# ADR 0002: Física e rede

- Status: aceita, aprovada em 2026-12-25 (Lucas)
- Data: 2026-12-25

## Contexto
O chão se move com o peso, as pessoas se agarram, se arremessam e se empurram, e tudo isso acontece online. A física da engine não garante resultado igual em computadores diferentes. No Templo Torto, contas próprias em `core/` com posição relativa ao chão funcionaram, mas lá ninguém agarra nem empurra o colega.

## Decisão
1. Movimento, peças de cenário, arremesso e empurrão são contas de `core/`, em passo fixo.
2. Quem hospeda decide tudo que envolve mais de uma pessoa ou objeto. Cada um prevê só o próprio andar e pular.
3. A posição de quem está sobre uma peça trafega relativa a ela.
4. Os corpos dos personagens não se bloqueiam. O contato existe só como ação: agarrar ou empurrar.
5. A física da engine fica para efeito visual e para achar chão e parede do cenário fixo.

## Alternativas consideradas
- **Corpos rígidos da engine só em quem hospeda:** mais bagunça engraçada, mas com atraso visível em tudo que se toca.
- **Personagens que se bloqueiam:** parece natural, mas trava passagem estreita e faz a rede corrigir o tempo todo.

## Como confirmar
Protótipo cinza com boia, gangorra, objeto e dois personagens, a 100 ms de atraso, antes de qualquer arte. Aprovado quando cinco travessias seguidas terminam sem salto acima de 0,5 m. Se arremessar colega falhar, o lançamento fica só com objetos, com aprovação do Lucas.

### Resultado em 2026-12-26
Confirmado no Mac, com duas instâncias sem janela e 50 ms por sentido (ida e volta medida: 125 a 128 ms). Em cada travessia os dois se agarram e se arremessam, um deles arremessa a caixa, e os dois passam por boia, trava, gangorra e elevador até a chegada (`tests/e2e/two_players.sh`).

| Pior de duas provas de cinco travessias | Quem hospeda | Convidado |
|---|---|---|
| Maior salto na tela | 0,225 m | 0,279 m |
| Maior correção antes de suavizar | 0,560 m | 0,921 m |

- **O limite só vale com a correção suavizada.** Movimento possível aparece inteiro; o que sobra aparece em 20% por passo. Sem isso, o convidado veria saltos de quase 1 m.
- A porcentagem começou em 35% e a prova falhou depois: dois estados atrasados chegaram juntos com a caixa caindo, a correção foi de 1,11 m e o convidado viu 0,56 m. Com 20% o pior caso cai, e o objeto leva mais passos para chegar ao lugar certo. Se um poder ou o empurrão aumentar a correção, o primeiro ajuste é essa porcentagem.
- Arremessar colega funcionou: fica no jogo.
- Quem hospeda não muda o estado de outra pessoa na hora: manda uma ordem para 4 passos adiante, e todos a aplicam no mesmo passo.
- Falta provar com quatro pessoas e entre redes reais (issue #9), e com gente jogando.

## Consequências
- **Positivas:** regras testáveis sem abrir cena; o mesmo código serve para sozinho e online.
- **Negativas:** menos acaso físico; a graça precisa vir da animação e do desenho das fases.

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

## Consequências
- **Positivas:** regras testáveis sem abrir cena; o mesmo código serve para sozinho e online.
- **Negativas:** menos acaso físico; a graça precisa vir da animação e do desenho das fases.

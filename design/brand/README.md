# Guia de marca: Palco Abaixo

Status: aprovada em 2026-12-25 (Lucas).

Em português: **Palco Abaixo**. Em inglês: **Stage Down**. Estúdio: **Draft Take**.

## Conceito
- **Produto:** jogo de plataforma cooperativo em que o peso de cada pessoa muda a fase.
- **Público:** de 1 a 4 pessoas, no computador, em fases curtas; quem gosta de rir do tombo do outro.
- **Personalidade:** barulhento, caloroso, atrapalhado.
- **Ideia central:** cartaz de festa popular que despencou. O palco torto segura o nome e a última letra já caiu.
- **Visual do jogo:** formas simples, estampa de chita, bandeirinhas, cores quentes.
- **Evitar:** festa genérica de confete, cartum infantil demais, caricatura que debocha de quem mora no lugar.

## Logo

| Arquivo | Uso |
|---|---|
| `logo-pt.svg`, `logo-pt.png` | Versão completa em português |
| `logo-en.svg`, `logo-en.png` | Versão completa em inglês, com o mesmo desenho |
| `logo-pt-uma-cor.svg`, `logo-en-uma-cor.svg` (e PNG) | Uma cor só: impressão, carimbo, marca d'água |
| `icone.svg`, `icone.png`, `icone-32.png` | Versão reduzida: a letra P sobre o tablado torto. Aplicativo, avatar, janela |

- **Regra própria:** A última letra da primeira palavra fica sempre caída e vermelha; nunca endireitar o tablado.
- **Área livre:** 5% da largura do logo em todos os lados.
- **Tamanho mínimo:** logo completo com 240 px de largura; abaixo disso, usar o ícone.
- **Fundos:** creme, amarelo claro, branco ou céu claro. Não usar sobre vermelho, amarelo da marca ou tinta: toldo, tablado ou contorno somem. Sobre cena do jogo ou fundo escuro, pôr uma chapa clara atrás.
- **Ícone em inglês:** a letra P vem do nome em português e não serve para Stage Down. O ícone em inglês é desenhado junto com a versão em inglês.
- **Abertura:** `assets/ui/logo-pt.png` sobre creme, no lugar do logo da Godot (`boot_splash` em `project.godot`).
- **Dentro do jogo:** usar o PNG. A Godot pode não desenhar os filtros e recortes do SVG.
- **Origem:** gerado por `draft-take/ferramentas/`, fora deste repositório. O SVG daqui é o mestre.

## Cores

| Nome | Cor | Função |
|---|---|---|
| vermelho | `#D7263D` | toldo, letra caída, fundo do ícone |
| amarelo | `#F9B233` | tablado e destaque |
| verde | `#1F6F54` | apoio: bandeirinhas e mato; não aparece no logo |
| creme | `#FFF3DC` | letras e fundo claro |
| tinta | `#2B1A2F` | contorno e texto |

Contraste medido. Texto pequeno pede pelo menos 4,5; texto grande e ícone, 3.

| Texto | Fundo | Contraste | Uso |
|---|---|---|---|
| tinta | creme | 14,7 | qualquer texto |
| tinta | amarelo | 8,8 | qualquer texto |
| creme | vermelho | 4,5 | qualquer texto |
| creme | verde | 5,5 | qualquer texto |

## Fontes
- **Título e logo:** Bowlby One, em `fonte/BowlbyOne-Regular.ttf`, licença OFL em `fonte/OFL.txt`. Tem os acentos do português. Só em títulos curtos.
- **Texto e interface:** Nunito (proposta), licença OFL, a mesma do Templo Torto. Entra em `assets/fonts/` quando a interface começar.

## Tom de voz
Frases curtas, em português do Brasil, com "você". Humor na situação, nunca contra quem joga. Erro diz o que houve e o próximo passo.

| Momento | Exemplo |
|---|---|
| Entrega | O palco voltou. O sanfoneiro, ainda não. |
| Queda | O palco pediu demissão. De novo. |
| Erro de conexão | A sala caiu. Tente entrar de novo com o mesmo código. |

## Usos proibidos
- Esticar, girar, trocar cores ou refazer o nome com outra fonte.
- Acrescentar brilho, degradê ou sombra que não esteja no desenho.
- Usar a versão completa em tamanho de ícone.
- Misturar o nome em português com o desenho em inglês, ou o contrário.

## Loja
Capas e imagens da Steam e do itch.io dependem de cenas do jogo e ficam para uma issue própria. O logo vai sobre arte do jogo, sem frase de propaganda. A capa pequena usa logo grande e, no máximo, um personagem.

## Uso de IA
Logo e ícone foram desenhados por IA (Claude, em SVG) e escolhidos por Lucas Stopinski. Isso entra em `docs/ASSETS.md` e na declaração da Steam.

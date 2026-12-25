# Palco Abaixo: DESIGN.md

Fonte única da identidade visual e dos padrões de interface. Regras do jogo ficam no [GDD](docs/GDD.md).

Status do design system: aprovado em 2026-12-25 (Lucas).

## 1. Brand
- Produto: jogo de plataforma cooperativo em que o peso de cada pessoa muda a fase.
- Público: de 1 a 4 pessoas, no computador, em fases curtas; quem gosta de rir do tombo do outro.
- Personalidade: barulhento, caloroso, atrapalhado.
- Conceito visual: cartaz de festa popular que despencou. O palco torto segura o nome e a última letra já caiu.
- Visual do jogo: formas simples, estampa de chita, bandeirinhas, cores quentes.
- Anti-referências: festa genérica de confete, cartum infantil demais, caricatura que debocha de quem mora no lugar.
- Logo, ícone, cores, fontes e regras de uso: [design/brand/README.md](design/brand/README.md)

## 2. Princípios
1. Ler o chão vem antes de enfeitar.
2. A silhueta identifica; a cor confirma.
3. Perigo aparece sempre em som e imagem.
4. O jogo é pixelado; o texto é nítido.

## 3. Imagem do jogo (proposta)

| Item | Regra |
|---|---|
| Altura interna | 360 linhas, ampliadas por número inteiro com `nearest` |
| Janela fora de 16:9 | O fator continua inteiro e a câmera mostra mais cenário; nunca estica |
| Câmera | Ortográfica, oblíqua, acompanha o próprio personagem. O protótipo confirma se dá para julgar o pulo |
| Contorno | 1 pixel externo na cor `outline` |
| Luz | Um sol em 4 níveis, sombra de borda dura |
| Sombra de pouso | Disco escuro embaixo de cada personagem e objeto arremessado, sempre visível |
| Formas | Simples, tortas, maiores que o real; estampa de chita só em pano e lona |

Diferença para o Templo Torto: percurso no lugar de arena, bandeirinhas e tecido no lugar de pedra, vermelho e verde no lugar de turquesa e areia.

## 4. Tokens da interface (proposta)
Valores no tema da Godot. Nenhum componente usa valor literal. Tema único, claro.

### 4.1 Cor

| Token | Valor | Uso | Contraste |
|---|---|---|---|
| `background` | `#FFF3DC` | Fundo de tela |  |
| `surface` | `#FFFAF0` | Painel e HUD |  |
| `foreground` | `#2B1A2F` | Texto | 14,7 |
| `muted` | `#6A5560` | Texto secundário | 6,2 |
| `outline` | `#2B1A2F` | Bordas e contorno do jogo | 14,7 |
| `primary` | `#1F6F54` | Ação principal, com texto branco | 6,0 |
| `highlight` | `#F9B233` | Seleção e destaque, com texto `foreground` | 8,8 |
| `danger` | `#B3152B` | Erro e perigo, com texto branco | 6,8 |
| `warning` | `#8A5200` | Atenção | 5,8 |
| `focus-ring` | `#1B5796` | Foco de teclado e controle | 6,7 |

Contraste medido contra `background`, ou contra o texto indicado.

HUD sobre o jogo usa painel opaco, nunca texto solto.

### 4.2 Tipografia
Títulos em Bowlby One, texto e interface em Nunito. As duas têm licença OFL e acentos do português.

| Estilo | Tamanho / linha em 1080p | Fonte | Uso |
|---|---|---|---|
| `display` | 72 / 80 | Bowlby One | Fim de fase |
| `h1` | 48 / 56 | Bowlby One | Título de tela |
| `h2` | 32 / 40 | Bowlby One | Seção |
| `body` | 24 / 32 | Nunito 600 | Texto e botões |
| `caption` | 20 / 28 | Nunito 600 | Dicas e legendas |
| `code` | 40 / 48 | Nunito 700 | Código da sala |

O texto acompanha a altura da janela. A opção de tamanho vai de 100% a 150%.

### 4.3 Espaço, forma e movimento
- Escala em 1080p: 8, 16, 24, 32, 48, 64. Margem de segurança: 48.
- Raio de 8 em botão e 16 em painel. Borda de 3. Elevação é faixa sólida de 4, sem desfoque.
- Resposta de botão em 100 ms, painel em 200 ms, resultado em 400 ms.
- Com "reduzir movimento", a câmera não treme e o painel aparece sem deslizar.

### 4.4 Ícones
PNG de 16 × 16 ampliado por número inteiro, com contorno. O ícone de botão muda conforme teclado ou controle.

## 5. Componentes
Estados obrigatórios: padrão, foco, pressionado e desabilitado; carregando e erro quando houver rede.

| Componente | Variantes | Telas |
|---|---|---|
| Botão | primário, secundário, perigo | todas |
| Cartão de fase | bloqueada, livre, vencida | T02 |
| Cartão de personagem | livre, ocupado, escolhido | T03 |
| Seletor de dificuldade | fácil, médio, difícil | T03 |
| Campo de código | vazio, preenchido, erro | T04 |
| Vidas da equipe | normal, última vida | T05 |
| Contador de pedaços | | T05, T07 |
| Placa de peso | número e ícone, falta peso, peso certo | T05 |
| Quadro de cena | texto, avançar, pular | T06 |
| Linha de tecla | normal, ouvindo, conflito | T08 |
| Diálogo e aviso | confirmação, informação, erro | todas |

## 6. Padrões
- Tudo funciona só com teclado ou só com controle. O foco começa na ação principal.
- Um botão primário por tela.
- Espera de rede mostra texto depois de 300 ms, sempre com opção de cancelar.
- Só sair da fase pede confirmação.

## 7. Acessibilidade
- Contraste mínimo de 4,5:1 em texto e 3:1 em ícone.
- Teclas configuráveis, texto ajustável, legendas, reduzir movimento.
- Peso aparece em número e em forma, nunca só em cor.
- Conferência manual com teclado, controle, imagem em cinza e som desligado.

## 8. Texto
- Português do Brasil, "você", frases curtas. Botão começa com verbo: "Criar sala".
- Erro diz o que houve e o que fazer: "Sala não encontrada. Confira o código com quem criou."
- Texto mora em `ui/texts.csv`, nunca na cena. O inglês entra depois, na mesma tabela.

## 9. Regras
Nenhuma tela é prototipada antes da B00 aprovada, nem implementada sem protótipo aprovado ([design/telas.md](design/telas.md)). Mudança em token ou componente atualiza este arquivo no mesmo PR.

## Histórico
- 2026-12-25: marca escolhida pelo Lucas; primeira versão deste documento.

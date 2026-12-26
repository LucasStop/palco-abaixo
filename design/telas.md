# Inventário de telas: Palco Abaixo

Fluxo e regras em [README.md](README.md). Tela só vai para desenvolvimento com status `aprovada`, e nenhuma tela é prototipada antes da B00 (identidade visual) estar `aprovada`.

| ID | Tela / fluxo | História (PRD) | Estados prototipados | Protótipo | Status | Aprovada em | Notas |
|---|---|---|---|---|---|---|---|
| B00 | Identidade visual: logo ou ícone, paleta e tipografia (`DESIGN.md` §1 e `brand/`) | todas | n/a | brand/ | aprovada | 2026-12-25 | Aprovar antes da primeira tela |
| T00 | Licença na primeira abertura | US-08 | padrão | prototypes/telas.html | implementada | 2026-12-26 | Pedida pelo acordo da Epic; texto resumido, o completo fica em Opções |
| T01 | Menu inicial | US-07, US-20 | padrão | prototypes/telas.html | implementada | 2026-12-26 |  |
| T02 | Mapa do Rio Grande do Sul | US-15 | começo, no meio, cidade vencida, completo, convidado | prototypes/telas.html | implementada | 2026-12-26 |  |
| T03 | Escolha de personagem e dificuldade | US-04, US-17 | sozinho, em grupo, personagem ocupado, esperando alguém escolher | prototypes/telas.html | implementada | 2026-12-26 | A sala não pede nome: cada pessoa aparece como o personagem dela |
| T04 | Criar e entrar em sala | US-08 | criar ou entrar, criando, procurando, sala (vazia, código copiado, grupo, queda, convidado, no meio da fase), dez erros | prototypes/telas.html | implementada | 2026-12-26 | Mostra o personagem no lugar do nome da pessoa. Com controle, as letras do código ficam na tela |
| T05 | HUD da fase | US-01, US-06, US-09 | normal, dica (teclado e controle), última vida, balão, milho, falta peso, peso certo, aviso de perigo, queda, bandeira, esperando na chegada, lugar apontado, chefe parado e virando | prototypes/telas.html | implementada | 2026-12-26 |  |
| T06 | Cena da história | US-16 | sozinho, em grupo, esperando o grupo pular, textos das cinco cidades | prototypes/telas.html | implementada | 2026-12-26 | Fundo com as pessoas e os objetos do jogo, parados. Cada cidade entra com a fase dela; Torres está pronta |
| T07 | Fim de fase | US-09 | venceu, em grupo, empate, sem pedaço, vidas acabaram | prototypes/telas.html | implementada | 2026-12-26 |  |
| T08 | Opções | US-19 | som, jogo, teclado, ouvindo tecla, conflito, controle, sobre | prototypes/telas.html | implementada | 2026-12-26 |  |
| T09 | Pausa | US-08, US-20 | sozinho, online, confirmar saída (sozinho, convidado, anfitrião) | prototypes/telas.html | implementada | 2026-12-26 |  |
| T10 | Fale com a gente | US-20 | abriu, navegador não abriu | prototypes/telas.html | implementada | 2026-12-26 |  |
| T11 | Avisos de conexão | US-08 | convidado saiu, quem hospeda saiu, conexão caiu | prototypes/telas.html | implementada | 2026-12-26 |  |

Estados: padrão, vazio, carregando, erro (marcar os que se aplicam e foram prototipados).
Status: rascunho, em revisão, aprovada, implementada.

## Fluxos

| Fluxo | Telas | Protótipo navegável | Status |
|---|---|---|---|
| Jogar sozinho | T00, T01, T02, T03, T06, T05, T07 | prototypes/telas.html | aprovada |
| Jogar com amigos | T01, T04, T02, T03, T06, T05, T07, T11 | prototypes/telas.html | aprovada |

## Conferir o protótipo
Abrir `prototypes/telas.html` no navegador. A barra de baixo troca de tela, de estado e de tamanho de texto; setas, Enter e Esc funcionam como no jogo.

`node design/prototypes/capturar.mjs PASTA` fotografa todos os estados em 16:9 e 4:3, com texto a 100% e a 150%, e falha se algo cortar, sair da tela, se sobrepor, perder o foco ou ficar com contraste abaixo de 4,5.

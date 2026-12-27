# Página do itch.io: Palco Abaixo

Textos da página, escritos para a versão 1.0.0. **Publicada em 2026-12-27**, a pedido do Lucas: https://drafttake.itch.io/stage-down. Os três pacotes baixados da página pública são idênticos aos jogados nos testes. Antes de mudar um texto, conferir cada frase com o jogo pronto: o que não entrou sai do texto.

## Configuração

| Campo | Valor |
|---|---|
| Título | Palco Abaixo (Stage Down) |
| Endereço sugerido | `stage-down` |
| Tipo de projeto | Downloadable |
| Classificação | Game |
| Estado | Released |
| Preço | No payments (grátis) |
| Gênero | Platformer |
| Tags | `co-op`, `3d-platformer`, `physics`, `funny`, `brazil`, `voxel`, `casual` |
| Línguas | Portuguese (Brazil) |
| Jogadores | 1 a 4, Online multiplayer (networked) |
| Entradas | Keyboard, Gamepad (any), Xbox controller, Playstation controller |
| Acessibilidade | Subtitles, Configurable controls |
| Uso de IA generativa | Sim: Graphics, Sound, Text & Dialog, Code |
| Capa | `design/store/cover.gif` (animada, 630 × 500, no ar); estática em `cover.png` |
| Capturas | `design/store/1-torres.png` a `5-porto_alegre.png`, 1920 × 1080, nesta ordem |
| Trailer | https://www.youtube.com/watch?v=jcmCl914Jyw (canal https://www.youtube.com/@drafttake) |
| Banner | `design/store/banner.png`, 960 × 300 |
| Tema | BG `#1b8a9e`, BG2 `#fff3dc`, texto `#2e1f33`, link `#c4202f` |
| GIFs da descrição | `design/store/gifs/`, 640 × 360 |

| Arquivo | Marcar como |
|---|---|
| `palco-abaixo-1.0.0-windows.zip` | Windows |
| `palco-abaixo-1.0.0-mac.zip` | macOS |
| `palco-abaixo-1.0.0-linux.zip` | Linux |

## Português

**Descrição curta** (o itch.io aceita até 120 caracteres): O maior palco do país caiu. Atravesse o Rio Grande do Sul, de 1 a 4 pessoas: o peso de cada uma muda o caminho.

> O palco da maior festa do Brasil tombou por excesso de peso e espalhou tudo. A turma tem que recolher os pedaços antes da noite da festa.
>
> O chão sente quem pisa. A boia afunda, a gangorra vira e a tábua quebra conforme o peso que está em cima: o seu, o dos amigos e o do que vocês carregam.
>
> - De 1 a 4 pessoas, sozinho ou online por código de sala. Sem conta e sem mexer no roteador.
> - Quatro personagens: a Costureira plana, o Sanfoneiro pula de novo no ar, o Feirante arremessa longe e o Pedreiro dá uma pancada que afunda o chão.
> - Cinco fases: Torres, Gramado, Bento Gonçalves, São Miguel das Missões e Porto Alegre, com uma churrasqueira gigante no fim.
> - Todas podem ser vencidas sozinho, com qualquer personagem, em três dificuldades.
> - Teclado ou controle, com botões que dá para trocar, texto maior, menos movimento e legendas de som.
>
> Este primeiro lançamento é o Rio Grande do Sul, com cidades reais em versão exagerada.
>
> **Como abrir**
>
> O jogo não tem assinatura paga, então o sistema avisa na primeira vez.
>
> - **Windows (64 bits):** extraia o zip inteiro e abra `palco-abaixo.exe`. Se aparecer "O Windows protegeu o computador", clique em "Mais informações" e em "Executar assim mesmo".
> - **macOS 11 ou mais novo:** abra o app uma vez e feche o aviso. Depois vá em Ajustes do Sistema, Privacidade e Segurança, e clique em "Abrir Mesmo Assim".
> - **Linux (64 bits):** extraia o zip e abra `palco-abaixo.x86_64`. Se precisar, marque o arquivo como executável antes.
>
> **Privacidade**
>
> O jogo não pede nome, e-mail nem conta. O progresso e as opções ficam no seu computador. As salas online usam o Epic Online Services: a Epic cria um identificador anônimo para o seu computador e recebe o nome do sistema, o modelo do computador, o endereço IP e dados de qualidade da conexão. Quem está na sala também pode conseguir ver o seu endereço IP. O autor não recebe nada disso.
>
> O botão "Fale com a gente" abre um formulário no navegador só com o nome e a versão do jogo no endereço. Deixar contato é opcional.
>
> **Uso de IA**
>
> O código, os modelos 3D, as texturas, os ícones e os textos foram feitos com o Claude, um modelo de IA, sob a direção do autor. A música foi gerada com o ACE-Step 1.5. Alguns efeitos sonoros partem de gravações CC0. As fontes são Bowlby One e Nunito, feitas por pessoas.
>
> Este jogo usa o Epic Online Services, mas não é feito, patrocinado nem apoiado pela Epic Games.

## English

**Short description:** The country's biggest stage fell. For 1 to 4 people: everyone's weight changes the way. Brazilian Portuguese only.

## Blocos acrescentados em 2026-12-27

- Topo: **In English:** Brazil's biggest party stage collapsed. Cross Rio Grande do Sul with 1 to 4 players: everyone's weight changes the way. Buoys sink, seesaws tip, planks break. **The game is in Brazilian Portuguese only.** Em seguida o GIF 1; os GIFs 2 e 3 vêm depois de "O chão sente quem pisa".
- Antes de "Privacidade": "Comandos" (tabela de `docs/LEIA-ME.txt`) e como jogar junto.
- No fim: "Créditos e contato": Um jogo do estúdio Draft Take. Achou um problema ou quer contar como foi a partida? Use o botão "Fale com a gente" dentro do jogo ou comente aqui na página.

## Antes de publicar uma versão nova
A 1.0.0 saiu com os itens 1 e 3 sem registro de que foram feitos; continuam valendo.

1. Ler a licença (`ui/legal/license_pt.txt`), escrita sem advogado.
2. Conferir a declaração de IA com `docs/ASSETS.md`.
3. Pesquisar "Palco Abaixo" e "Stage Down" nas classes 9 e 41, na [base do INPI](https://busca.inpi.gov.br/pePI/) e no [TMview](https://www.tmdn.org/tmview/). Ninguém fez essa busca ainda.
4. Rodar `tests/release_build.sh` na `main` e enviar os três pacotes de `build/release/`. A licença, os avisos que a Epic exige e as instruções já vão dentro de cada um.
5. Marcar o sistema de cada pacote, salvar, baixar os três como visitante e comparar com `shasum -a 256`.

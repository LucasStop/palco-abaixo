# Assets: Palco Abaixo

Lista de produção e registro de origem. Arquivo sem linha aqui não entra no jogo. A coluna IA alimenta a declaração exigida por itch.io e Steam.

Regra: só entra em repositório público o que permite redistribuição do arquivo.

## Onde cada coisa é feita

| Tipo | Ferramenta | Original | No jogo |
|---|---|---|---|
| Personagens, objetos e peças | Blockbench | `art/models/*.bbmodel` | `assets/models/*.glb` |
| Paleta e peças da interface | Pixelorama | `art/ui/*.pxo` | `assets/ui/*.png` |
| Montagem das fases | Editor da Godot | `game/levels/*.tscn` | o mesmo arquivo |
| Efeitos sonoros | A decidir na issue de áudio; o Templo Torto usa Earshot | `art/audio/` | `assets/audio/sfx/` |
| Música | A decidir na issue de áudio; o Templo Torto usa ACE-Step | pedido em texto, anotado aqui | `assets/audio/music/` |
| Logo e ícone | SVG gerado por script | `design/brand/` | `assets/ui/` |

## Lista de produção
Status: aprovado em 2026-12-25 (Lucas).

| ID | Nome | Tipo | Marco | Estado |
|---|---|---|---|---|
| A01 | Costureira | personagem | fatia | em revisão |
| A02 | Feirante | personagem | fatia | a fazer |
| A03 | Sanfoneiro | personagem | fatia | a fazer |
| A04 | Pedreiro | personagem | fatia | a fazer |
| A05 | Saco, caixa e barril | objeto | fatia | a fazer |
| A06 | Boia e trava de peso | peça | fatia | a fazer |
| A07 | Balão de festa e saco de milho | poder | fatia | a fazer |
| A08 | Bandeira, chegada e pedaços da festa | objeto | fatia | a fazer |
| A09 | Torres | cenário | fatia | a fazer |
| A10 | Mapa do Rio Grande do Sul | cenário | fatia | a fazer |
| A11 | Elevador, gangorra e tábua frágil | peça | lançamento | a fazer |
| A12 | Gramado | cenário | lançamento | a fazer |
| A13 | Bento Gonçalves | cenário | lançamento | a fazer |
| A14 | São Miguel das Missões | cenário | lançamento | a fazer |
| A15 | Porto Alegre | cenário | lançamento | a fazer |
| A16 | Churrasqueira gigante | chefe | lançamento | a fazer |
| A17 | Cenas da história | ilustração | lançamento | a fazer |

## Origem e licença

| Arquivo | Autor / fonte | Licença | IA | Alterações |
|---|---|---|---|---|
| `design/brand/logo-*`, `design/brand/icone*` | Claude (IA), escolha de Lucas Stopinski | reservada, ver `LICENSE-ASSETS.md` | sim | nenhuma |
| `design/brand/fonte/BowlbyOne-Regular.ttf` | Bowlby One, Google Fonts | SIL OFL 1.1 | não | nenhuma |
| `assets/fonts/Nunito.ttf` | Nunito, Google Fonts | SIL OFL 1.1, em `assets/fonts/OFL-Nunito.txt` | não | nenhuma |
| `art/models/`, `assets/models/` | Claude (IA), por `art/generator/` no Blockbench | reservada, ver `LICENSE-ASSETS.md` | sim | nenhuma |
| `assets/textures/` | Claude (IA), por `art/textures/generate.gd` | reservada, ver `LICENSE-ASSETS.md` | sim | nenhuma |
| `design/prototypes/icones.js` | Claude (IA) | reservada, ver `LICENSE-ASSETS.md` | sim | nenhuma |
| `addons/netfox`, `addons/netfox.internals` | Gálffy Tamás e colaboradores | MIT, no `LICENSE` de cada pasta | não | nenhuma |
| `addons/gdUnit4` | Mike Schulze | MIT, no `LICENSE` da pasta; fora dos builds | não | nenhuma |

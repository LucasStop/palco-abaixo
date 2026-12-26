# Assets: Palco Abaixo

Lista de produção e registro de origem. Arquivo sem linha aqui não entra no jogo. A coluna IA alimenta a declaração exigida por itch.io e Steam.

Regra: só entra em repositório público o que permite redistribuição do arquivo.

## Onde cada coisa é feita

| Tipo | Ferramenta | Original | No jogo |
|---|---|---|---|
| Personagens, objetos e peças | Blockbench | `art/models/*.bbmodel` | `assets/models/*.glb` |
| Paleta e peças da interface | Pixelorama | `art/ui/*.pxo` | `assets/ui/*.png` |
| Fases e aparência das cidades | texto | `data/*.tres`, `data/looks/*.tres` | o mesmo arquivo |
| Efeitos sonoros | Earshot 1.0.0 | `art/audio/generate.py` | `assets/audio/sfx/*.wav` |
| Música | ACE-Step 1.5 | `art/music/generate.py` | `assets/audio/music/*.ogg` |
| Logo e ícone | SVG gerado por script | `design/brand/` | `assets/ui/` |

## Lista de produção
Status: aprovado em 2026-12-25 (Lucas). Estilo da arte aprovado por ele em 2026-12-26, pelas capturas de `design/screenshots/teste-de-arte/`.

| ID | Nome | Tipo | Marco | Estado |
|---|---|---|---|---|
| A01 | Costureira | personagem | fatia | aprovado em 2026-12-26 |
| A02 | Feirante | personagem | fatia | no jogo |
| A03 | Sanfoneiro | personagem | fatia | no jogo |
| A04 | Pedreiro | personagem | fatia | no jogo |
| A05 | Saco, caixa e barril | objeto | fatia | no jogo |
| A06 | Boia e trava de peso | peça | fatia | no jogo |
| A07 | Balão de festa e saco de milho | poder | fatia | no jogo |
| A08 | Bandeira, chegada e pedaços da festa | objeto | fatia | no jogo |
| A09 | Torres | cenário | fatia | no jogo |
| A10 | Mapa do Rio Grande do Sul | cenário | fatia | no jogo |
| A11 | Elevador, gangorra e tábua frágil | peça | lançamento | no jogo |
| A12 | Gramado | cenário | lançamento | no jogo |
| A13 | Bento Gonçalves | cenário | lançamento | no jogo |
| A14 | São Miguel das Missões | cenário | lançamento | no jogo |
| A15 | Porto Alegre | cenário | lançamento | no jogo |
| A16 | Churrasqueira gigante | chefe | lançamento | no jogo |
| A17 | Cenas da história | ilustração | lançamento | no jogo |

## Origem e licença

| Arquivo | Autor / fonte | Licença | IA | Alterações |
|---|---|---|---|---|
| `design/brand/logo-*`, `design/brand/icone*` | Claude (IA), escolha de Lucas Stopinski | reservada, ver `LICENSE-ASSETS.md` | sim | nenhuma |
| `design/store/*.png` | capturas do jogo 1.0.0 com o robô de `tests/support/shots.gd`; capa montada pelo Claude (IA) com o logo da marca | reservada, ver `LICENSE-ASSETS.md` | sim | capa: recorte de captura com o logo em chapa creme |
| `design/brand/fonte/BowlbyOne-Regular.ttf` | Bowlby One, Google Fonts | SIL OFL 1.1 | não | nenhuma |
| `assets/fonts/BowlbyOne-Regular.ttf` | Bowlby One, Google Fonts | SIL OFL 1.1, em `assets/fonts/OFL-BowlbyOne.txt` | não | cópia da fonte da marca |
| `assets/ui/logo-pt.png` | Claude (IA), escolha de Lucas Stopinski | reservada, ver `LICENSE-ASSETS.md` | sim | cópia do logo da marca |
| `assets/ui/icons/*.png` | Claude (IA), desenhados em `design/prototypes/icones.js` | reservada, ver `LICENSE-ASSETS.md` | sim | exportados em PNG |
| `assets/ui/icons/key_*`, `xbox_*`, `ps_*`, `switch_*`, `pad_*`, `mouse_middle.png` | Claude (IA), copiados do Templo Torto, do mesmo autor | reservada, ver `LICENSE-ASSETS.md` | sim | contorno na cor `outline` deste jogo |
| `assets/fonts/Nunito.ttf` | Nunito, Google Fonts | SIL OFL 1.1, em `assets/fonts/OFL-Nunito.txt` | não | nenhuma |
| `art/models/`, `assets/models/` | Claude (IA), por `art/generator/` no Blockbench | reservada, ver `LICENSE-ASSETS.md` | sim | nenhuma |
| `assets/textures/` | Claude (IA), por `art/textures/generate.gd` | reservada, ver `LICENSE-ASSETS.md` | sim | nenhuma |
| `design/prototypes/icones.js` | Claude (IA) | reservada, ver `LICENSE-ASSETS.md` | sim | nenhuma |
| `assets/audio/sfx/*.wav`, `art/audio/generate.py` | Projeto, gerado com o [Earshot](https://github.com/Leonxlnx/earshot) 1.0.0 (código MIT) | reservada, ver `LICENSE-ASSETS.md`; o que o Earshot gera é de quem gerou, e as gravações de origem são CC0 | sim: pedidos e receitas escritos pelo Claude; nenhum modelo gera áudio | corte, volume e emenda pelo script |
| `assets/audio/music/*.ogg`, `art/music/*.py` | Projeto, gerado com o ACE-Step 1.5 | reservada, ver `LICENSE-ASSETS.md`; programa e modelos com licença MIT | sim: a música é gerada por modelo; pedidos escritos pelo Claude, sementes em `art/music/README.md` | corte em repetição e volume por `art/music/loop.py` |
| `addons/netfox`, `addons/netfox.internals` | Gálffy Tamás e colaboradores | MIT, no `LICENSE` de cada pasta | não | nenhuma |
| `addons/gdUnit4` | Mike Schulze | MIT, no `LICENSE` da pasta; fora dos builds | não | nenhuma |

### Efeitos sonoros
Quarenta e três arquivos WAV, 48 kHz, mono, 16 bits. `python3 art/audio/generate.py [nome ...]` gera de novo; pedido, semente e volume ficam no script. Os passos vão do personagem mais leve ao mais pesado, mais graves e mais fortes.

As gravações por trás de cada som estão nos `CREDITS.md` instalados com o Earshot (`earshot/data/`), todas CC0. O que não aparece lá é sintetizado pelo programa.

O jogo toca todos. Ninguém ouviu nem aprovou ainda: só o volume, o pico e a duração foram medidos.

### Música
Sete faixas que se repetem: menu, uma por cidade e o chefe. A sanfona foi pedida em todas. O jogo toca todas. Ninguém ouviu nem aprovou ainda.

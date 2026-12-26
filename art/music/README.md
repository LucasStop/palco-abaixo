# Música

Gerada no Mac com o ACE-Step 1.5 (licença MIT, código `v0.1.8` de `ACE-Music/ACE-Step-1.5`, modelos de `ACE-Music/Ace-Step1.5`, revisão `19671f406d603126926c1b7e2adc169acbcade22`). O programa e os modelos ocupam cerca de 12 GB e não ficam no repositório.

Para gerar de novo, dentro da pasta do ACE-Step instalada com `uv sync`:

```
PYTHONPATH=. .venv/bin/python <repo>/art/music/generate.py . saida torres 202
.venv/bin/python <repo>/art/music/loop.py saida/torres_202.wav torres.ogg 116
.venv/bin/python <repo>/art/music/loop.py --check torres.ogg
```

| Faixa | Semente | Batidas por minuto | Encaixe da repetição |
|---|---|---|---|
| `menu` | 11 | 100 | 0,99 |
| `torres` | 202 | 116 | 0,95 |
| `gramado` | 42 | 104 | 0,85 |
| `bento` | 23 | 126 | 0,91 |
| `sao_miguel` | 42 | 84 | 0,88 |
| `porto_alegre` | 11 | 112 | 0,92 |
| `boss` | 23 | 140 | 0,95 |

`generate.py` guarda os pedidos. `loop.py` acha o trecho que se repete melhor e faz a emenda. A semente foi escolhida pelo encaixe da repetição, que vai de 0 a 1, entre três ou seis tentativas: é medida, não gosto.

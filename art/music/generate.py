"""Gera as candidatas de música com o ACE-Step 1.5.

Uso: python generate.py <pasta do ACE-Step> <pasta de saída> [faixa] [semente ...]
A pasta do ACE-Step precisa ter os modelos em checkpoints/ (ver README.md).
"""

import json
import shutil
import sys
from pathlib import Path

SEEDS = [11, 23, 42]
# A sanfona aparece em todas (GDD, seção 9).
STYLE = (
    "instrumental, no vocals, steady tempo, clean mix, "
    "seamless looping background music for a funny platform video game"
)
TRACKS = {
    "menu": {
        "caption": (
            "warm southern Brazilian festa music, accordion melody, nylon guitar strumming, "
            "light triangle and soft hand drum, cheerful and inviting, small town party at dusk, " + STYLE
        ),
        "bpm": 100,
        "keyscale": "G major",
        "duration": 80,
    },
    "torres": {
        "caption": (
            "sunny beach vaneira, bouncy accordion melody, ukulele and nylon guitar, "
            "light shaker, upright bass, sea breeze, playful and carefree, " + STYLE
        ),
        "bpm": 116,
        "keyscale": "D major",
        "duration": 90,
    },
    "gramado": {
        "caption": (
            "cozy mountain waltz feeling in four, accordion and glockenspiel melody, pizzicato strings, "
            "soft clarinet, tuba bass, snowy chocolate village, whimsical, " + STYLE
        ),
        "bpm": 104,
        "keyscale": "F major",
        "duration": 90,
    },
    "bento": {
        "caption": (
            "lively Italian Brazilian tarantella style polka, fast accordion melody, mandolin, "
            "tuba bass, snare brushes like a rolling steam train, wine harvest party, " + STYLE
        ),
        "bpm": 126,
        "keyscale": "C major",
        "duration": 90,
    },
    "sao_miguel": {
        "caption": (
            "calm and respectful evening music, slow accordion long notes, nylon guitar arpeggios, "
            "soft wooden flute, warm strings, wide open field at sunset, sense of wonder, " + STYLE
        ),
        "bpm": 84,
        "keyscale": "A minor",
        "duration": 90,
    },
    "porto_alegre": {
        "caption": (
            "urban southern Brazilian groove, accordion riff, electric bass, funky rhythm guitar, "
            "drum kit, brass stabs, big city at night, energetic and funny, " + STYLE
        ),
        "bpm": 112,
        "keyscale": "E minor",
        "duration": 90,
    },
    "boss": {
        "caption": (
            "comic boss fight music, frantic chamame accordion, galloping hand drums, low brass, "
            "tuba, distorted nylon guitar, giant barbecue on fire, tense and silly, " + STYLE
        ),
        "bpm": 140,
        "keyscale": "D minor",
        "duration": 90,
    },
}


def main() -> None:
    root, out = Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve()
    names = [sys.argv[3]] if len(sys.argv) > 3 else list(TRACKS)
    seeds = [int(s) for s in sys.argv[4:]] or SEEDS
    from acestep.handler import AceStepHandler
    from acestep.inference import GenerationConfig, GenerationParams, generate_music
    from acestep.llm_inference import LLMHandler

    model = AceStepHandler()
    status, ok = model.initialize_service(project_root=str(root), config_path="acestep-v15-turbo", device="auto")
    print(status)
    if not ok:
        sys.exit(1)
    out.mkdir(parents=True, exist_ok=True)
    for name in names:
        for seed in seeds:
            params = GenerationParams(
                lyrics="[Instrumental]", instrumental=True, timesignature="4",
                thinking=False, use_cot_metas=False, use_cot_caption=False, use_cot_language=False,
                inference_steps=8, seed=seed, **TRACKS[name],
            )
            config = GenerationConfig(batch_size=1, use_random_seed=False, seeds=[seed], audio_format="wav")
            result = generate_music(model, LLMHandler(), params, config, save_dir=str(out / "raw"))
            if not result.success:
                sys.exit(f"{name} {seed}: {result.error}")
            shutil.move(result.audios[0]["path"], out / f"{name}_{seed}.wav")
            print(json.dumps({"track": name, "seed": seed, "time": result.extra_outputs.get("time_costs")}, default=str))


if __name__ == "__main__":
    main()

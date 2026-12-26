#!/usr/bin/env python3
"""Gera assets/audio/sfx/ com o Earshot 1.0.0. Uso: python3 art/audio/generate.py [nome ...]

Cada linha de SOUNDS é o pedido inteiro (design ou receita, argumentos e semente) e o
volume. A mesma linha gera o mesmo arquivo.
"""

import array
import json
import math
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "assets" / "audio" / "sfx"
RATE = 48000
CEILING_DB = -1.5


def scatter(sound, rate, dur, jitter=4, softer=8, **layer):
    spread = {"rate": rate, "dur": dur, "pitch": jitter, "gain": softer}
    return {"sound": sound, "scatter": spread, **layer}


def noise(dur, **layer):
    return {"source": "noise", "color": "brown", "dur": dur, **layer}


def recipe(name, says, *layers, **whole):
    return {"name": name, "says": says, "layers": list(layers), "space": "dry", **whole}


# Madeira perto do limite: gemidos soltos de tábua e porta, com estalo de galho por cima.
CREAK = recipe(
    "wood_creak",
    "a wooden platform creaking under too much weight",
    scatter("floor/creak", 2.2, 8, 3, 6, pitch=-5, highpass=90, lowpass=2600),
    scatter("door/creak", 1.2, 8, 3, 8, pitch=-9, highpass=80, lowpass=1600, gain=-3),
    scatter("twigs/snap", 1.0, 8, 3, 10, pitch=-6, lowpass=3000, gain=-14),
)
SLIDE = recipe(
    "shoe_slide",
    "shoes sliding down a wooden board",
    noise(4, color="pink", highpass=700, lowpass=4200, gain=-8),
    scatter("slide/sweep", 7, 4, 3, 4, gain=-4),
)
GLIDE = recipe(
    "cloth_glide",
    "a big cloth held open against the wind",
    noise(5, color="pink", highpass=200, lowpass=1400, gain=-14),
    scatter("cloth/flag", 2.2, 5, 3, 5, pitch=-3, gain=-2),
)
LIFT = recipe(
    "rope_lift",
    "a wooden lift moving on ropes and a pulley",
    scatter("floor/creak", 1.6, 5, 2, 6, pitch=-2, lowpass=2600, gain=-4),
    scatter("tick/wood", 7, 5, 2, 5, pitch=-7, gain=-6),
    noise(5, lowpass=500, gain=-18),
)
SKEWER = recipe(
    "skewer_turn",
    "a huge metal skewer turning over hot coals",
    scatter("chain/rattle", 1.4, 5, 3, 8, pitch=-8, lowpass=3000, gain=-6),
    noise(5, lowpass=420, gain=-10),
)
FALL = recipe(
    "cartoon_fall",
    "a cartoon character falling off a ledge",
    {"sound": "whoosh/fast", "stretch": 2.0, "pitch": 2, "glide": -10},
    {"sound": "whoosh/fast", "stretch": 2.0, "pitch": -5, "glide": -14, "at": 0.25, "gain": -4},
)
SLAM = recipe(
    "ground_slam",
    "a builder slamming the ground and shaking a wooden deck",
    {"sound": "heavy_drop/floor", "pitch": -3},
    {"sound": "hit/wood", "pitch": -8, "gain": -3},
    {"sound": "thump/soft", "pitch": -6, "gain": 2},
)
SNAP = recipe(
    "board_snap",
    "a fragile board breaking in two",
    {"sound": "break/crate"},
    {"sound": "twigs/snap", "pitch": -5, "gain": -4},
)
GRILL = recipe(
    "grill_tip",
    "a giant barbecue grill tipping over and dropping coal",
    {"sound": "gate/metal", "pitch": -7},
    {"sound": "break/rock", "pitch": -4, "at": 0.5, "gain": -3},
    {"sound": "fire/whoosh", "pitch": -3, "at": 0.4, "gain": -3},
)

# nome: (pedido do Earshot, semente, volume em dBFS, duração máxima em s)
# O volume é o maior RMS em 50 ms; nas repetições, o RMS do arquivo inteiro.
# Os quatro passos vão do personagem mais leve ao mais pesado: mais graves e mais fortes.
STEPS = {
    "seamstress": (["--sound", "step/floorboard", "--size", "-0.6"], -24.0),
    "accordionist": (["--sound", "step/floorboard"], -22.0),
    "vendor": (["--sound", "step/floorboard", "--size", "0.5"], -20.0),
    "builder": (["--sound", "land/wood", "--size", "0.7"], -17.0),
}
SOUNDS = {
    **{
        f"step_{who}_{i}": (want, 40 + i, loud, 0.35)
        for who, (want, loud) in STEPS.items()
        for i in range(1, 4)
    },
    "creak_loop": (CREAK, 12, -25.0, 5.0),
    "slide_loop": (SLIDE, 31, -28.0, 2.0),
    "glide_loop": (GLIDE, 32, -27.0, 3.0),
    "lift_loop": (LIFT, 33, -28.0, 3.0),
    "skewer_loop": (SKEWER, 34, -27.0, 3.0),
    "jump": (["--sound", "jump/soft"], 50, -20.0, 0.35),
    "double_jump": (["--sound", "jump/spring"], 51, -18.0, 0.6),
    "land": (["--sound", "land/wood"], 52, -19.0, 0.5),
    "slam": (SLAM, 53, -12.0, 0.9),
    "grab": (["--sound", "leather/grab"], 54, -18.0, 0.35),
    "throw": (["--sound", "whoosh/airy"], 55, -17.0, 0.4),
    "push": (["--sound", "punch/body"], 56, -17.0, 0.4),
    "sack_drop": (["--sound", "bag/drop"], 57, -17.0, 0.45),
    "fall": (FALL, 63, -15.0, 1.0),
    "splash": (["--sound", "splash/big"], 58, -15.0, 1.2),
    "board_snap": (SNAP, 59, -13.0, 0.9),
    "latch": (["--sound", "lock/latch"], 60, -16.0, 0.3),
    "lift_stop": (["--sound", "hit/wood"], 61, -18.0, 0.4),
    "flag": (["--sound", "cloth/flag"], 62, -16.0, 1.0),
    "piece": (["--sound", "coin/bright", "--voice", "marimba"], 66, -15.0, 0.9),
    "power_on": (["--sound", "power_up/synth"], 67, -16.0, 0.7),
    "power_off": (["--sound", "balloon/burst"], 68, -17.0, 0.35),
    "goal": (["--sound", "success/triad", "--voice", "marimba"], 69, -14.0, 1.2),
    "life_lost": (["--sound", "error/fall", "--voice", "marimba"], 70, -15.0, 0.6),
    "crown": (["--sound", "crowd/cheer"], 76, -17.0, 2.5),
    "grill_tip": (GRILL, 77, -12.0, 2.5),
    "ui_move": (["--sound", "tick/wood"], 71, -24.0, 0.12),
    "ui_confirm": (["--sound", "success/fifth", "--voice", "marimba"], 72, -17.0, 0.6),
    "ui_back": (["--sound", "back/step", "--voice", "marimba"], 73, -19.0, 0.3),
    "ui_error": (["--sound", "error/double", "--voice", "marimba"], 74, -17.0, 0.5),
    "danger": (["--sound", "warning/pulse", "--voice", "marimba", "--pitch", "A5"], 81, -12.0, 0.7),
}


def render(want, seed, folder):
    """Chama o Earshot e devolve as amostras mono em -1..1."""
    path = Path(folder) / "take.wav"
    args = want
    if isinstance(want, dict):
        source = Path(folder) / "recipe.json"
        source.write_text(json.dumps(want))
        args = ["--recipe", str(source)]
    command = ["earshot", "make", *args, "--seed", str(seed), "--mono", "-o", str(path)]
    subprocess.run(command, check=True, capture_output=True, stdin=subprocess.DEVNULL)
    # O Earshot grava PCM de 24 bits, que o módulo wave só entrega como bytes.
    with wave.open(str(path), "rb") as file:
        assert (file.getframerate(), file.getnchannels(), file.getsampwidth()) == (RATE, 1, 3)
        data = file.readframes(file.getnframes())
    return [
        int.from_bytes(data[i : i + 3], "little", signed=True) / 2**23
        for i in range(0, len(data), 3)
    ]


def db(value):
    return 20 * math.log10(max(value, 1e-9))


def rms(samples):
    return math.sqrt(sum(s * s for s in samples) / max(len(samples), 1))


def loudest(samples, window=RATE // 20):
    starts = range(0, max(len(samples) - window, 0) + 1, window // 4)
    return max(rms(samples[i : i + window]) for i in starts)


def loop(samples, length):
    """Sobrepõe a sobra do fim ao começo, com potência constante: a emenda vira áudio contínuo."""
    frames, fade = int(length * RATE), RATE
    skip = RATE // 2  # o começo do Earshot entra com as camadas ainda se formando
    part = samples[skip : skip + frames + fade]
    assert len(part) == frames + fade, "render curto demais para a repetição"
    out = part[:frames]
    for i in range(fade):
        angle = math.pi / 2 * i / fade
        out[i] = part[i] * math.sin(angle) + part[frames + i] * math.cos(angle)
    return out


def level(samples, low=0.5, high=2.0):
    """Aplana o volume em janelas de 0,5 s: um acento isolado entregaria a repetição,
    e no jogo o volume vem do peso."""
    hop, total = RATE // 4, len(samples)
    count = total // hop
    target = rms(samples)
    gains = []
    for n in range(count):
        window = [samples[(n * hop - hop // 2 + i) % total] for i in range(hop * 2)]
        gains.append(min(max(target / max(rms(window), 1e-9), low), high))
    out = []
    for i, sample in enumerate(samples):
        position = i / total * count - 0.5
        left = math.floor(position)
        mix = position - left
        out.append(sample * (gains[left % count] * (1 - mix) + gains[(left + 1) % count] * mix))
    return out


def trim(samples, length):
    peak = max(abs(s) for s in samples)
    over = [i for i, s in enumerate(samples) if abs(s) > peak * 0.01]
    start = max(over[0] - RATE // 1000, 0)
    out = samples[start : min(over[-1] + 1, start + int(length * RATE))]
    cut = start + len(out) < over[-1]
    head, tail = RATE // 1000, min(len(out) // 3 if cut else RATE // 50, len(out) // 3)
    for i in range(head):
        out[i] *= i / head
    for i in range(tail):
        out[-1 - i] *= i / tail
    return out


def gain_to(samples, target_db, looping):
    """Leva ao volume pedido; o que passar do teto é arredondado, sem corte seco."""
    measure = rms if looping else loudest
    ceiling = 10 ** (CEILING_DB / 20)
    knee = ceiling * 0.6
    gain = 10 ** (target_db / 20) / measure(samples)
    for _ in range(3):
        out = []
        for s in samples:
            value = s * gain
            if abs(value) > knee:
                over = math.tanh((abs(value) - knee) / (ceiling - knee))
                value = math.copysign(knee + (ceiling - knee) * over, value)
            out.append(value)
        gain *= 10 ** (target_db / 20) / measure(out)
    return out


def write(path, samples):
    with wave.open(str(path), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(array.array("h", [round(s * 32767) for s in samples]).tobytes())


def main(names):
    OUT.mkdir(parents=True, exist_ok=True)
    for name in names or SOUNDS:
        want, seed, target, length = SOUNDS[name]
        looping = name.endswith("_loop")
        with tempfile.TemporaryDirectory() as folder:
            samples = render(want, seed, folder)
        if looping:
            # nivelado só de leve: os gemidos da madeira são o que a separa de um chiado
            samples = level(loop(samples, length), 0.7, 1.4)
        else:
            samples = trim(samples, length)
        samples = gain_to(samples, target, looping)
        write(OUT / f"{name}.wav", samples)
        print(f"{name}: {len(samples) / RATE:.3f} s, pico {db(max(map(abs, samples))):.1f} dBFS")


if __name__ == "__main__":
    main(sys.argv[1:])

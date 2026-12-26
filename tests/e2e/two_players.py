#!/usr/bin/env python3
"""Duas pessoas em instâncias da Godot por ENet, com o proxy de 100 ms no meio.

  two_players.py         cinco travessias seguidas; salto acima de 0,5 m reprova
  two_players.py jump    salto proposital de 3 m, no plano e na altura: tem de ser pego
  two_players.py report  uma travessia; salto só é relatado (CI: depende da carga da máquina)

Cada instância é `driver.tscn`. Só encerra processos que ele mesmo criou.
"""

import os
import queue
import re
import signal
import socket
import subprocess
import sys
import threading
import time

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PROXY = os.path.join(ROOT, "tests", "e2e", "udp_proxy.py")
DELAY_MS = 50  # por sentido
ERRORS = re.compile(r"SCRIPT ERROR|previously freed|ERROR:|\[ERR\]")
# Quem hospeda ainda manda um passo a quem acabou de sair.
LEAVING_NOISE = "Unable to send packet on channel 0, max channels: 0"
STARTED = []


def free_port():
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as probe:
        probe.bind(("127.0.0.1", 0))
        return probe.getsockname()[1]


def spawn(*command):
    process = subprocess.Popen(
        command,
        stdin=subprocess.DEVNULL,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
    )
    STARTED.append(process)
    process.lines = queue.Queue()
    process.log = []

    def read():
        for line in process.stdout:
            process.log.append(line.rstrip())
            process.lines.put(line.strip())

    process.reader = threading.Thread(target=read, daemon=True)
    process.reader.start()
    return process


def expect(process, prefix, timeout=30.0):
    end = time.monotonic() + timeout
    while True:
        try:
            line = process.lines.get(timeout=max(0.0, end - time.monotonic()))
        except queue.Empty:
            tail = "\n".join(process.log[-15:])
            raise SystemExit(f"FALHOU: sem '{prefix}' em {timeout} s\n{tail}") from None
        if line.startswith(prefix):
            return


def game(*arguments):
    # 30000 quadros a 60 fps: a instância morre sozinha se este script for morto.
    scene = "res://tests/e2e/driver.tscn"
    command = ("godot", "--headless", "--path", ROOT, "--quit-after", "30000", scene)
    return spawn(*command, "--", *arguments)


def values(process, pattern):
    return [found.group(1) for line in process.log if (found := re.search(pattern, line))]


def play(rounds, *extra):
    """Joga e devolve as falhas e as linhas de salto de cada lado."""
    host_port, proxy_port = free_port(), free_port()
    proxy = spawn(
        sys.executable, "-u", PROXY, "--port", str(proxy_port),
        "--target", f"127.0.0.1:{host_port}", "--delay-ms", str(DELAY_MS),
    )  # fmt: skip
    expect(proxy, "proxy em")
    count = f"--e2e-rounds={rounds}"
    host = game("--host", "--players=2", "--who=3", f"--port={host_port}", count, *extra)
    expect(host, "E2E up")
    guest = game("--join=127.0.0.1", f"--port={proxy_port}", count)
    return judge(host, guest, rounds, 2 * DELAY_MS)


def judge(host, guest, rounds, least_rtt):
    """Espera os dois terminarem e confere o que cada um contou."""
    failures, jumps = [], []
    end = time.monotonic() + 60.0 * rounds + 40.0
    for role, process in (("host", host), ("convidado", guest)):
        try:
            code = process.wait(max(0.1, end - time.monotonic()))
        except subprocess.TimeoutExpired:
            process.kill()
            code = "tempo estourado"
        process.reader.join(5.0)
        if code != 0:
            failures.append(f"{role}: saiu com {code}")
        done = False  # o ruído de saída só se aceita depois de a partida acabar
        for line in process.log:
            done = done or line.startswith("E2E done")
            if ERRORS.search(line) and not (done and LEAVING_NOISE in line):
                failures.append(f"{role}: {line}")
            if "E2E FAIL" in line:
                failures.append(f"{role}: {line}")
            if "E2E JUMP" in line:
                jumps.append(f"{role}: {line}")
        crossed = values(process, r"E2E crossed (\d+)")
        if crossed != [str(number) for number in range(1, rounds + 1)]:
            failures.append(f"{role}: travessias {crossed}, esperadas {rounds}")
        if values(process, r"E2E saved (-?\d+)") != ["1"]:
            failures.append(f"{role}: a vitória no médio não ficou gravada")
        # Sem isto, um robô que nunca agarrou ninguém passaria por prova.
        for kind, least in (("colega", 2 * rounds), ("objeto", rounds)):
            thrown = len(values(process, rf"E2E (soltou {kind})"))
            if thrown < least:
                failures.append(f"{role}: soltou {kind} {thrown} vezes, esperado {least}")
        pushed = len(values(process, r"E2E (empurrou)"))
        if pushed < rounds:
            failures.append(f"{role}: viu {pushed} empurrões, esperado {rounds}")
        worst = values(process, r"done worst=([\d.]+)")
        raw = values(process, r"raw=([\d.]+)")
        rtt = values(process, r"rtt_ms=(\d+)")
        frame = values(process, r"frame_ms=(\d+)")
        print(f"{role}: pior salto {worst} m na tela e {raw} m antes de suavizar, ida e volta {rtt} ms, maior quadro {frame} ms")
        if role == "convidado" and (not rtt or int(rtt[0]) < least_rtt):
            failures.append(f"latência medida {rtt} ms, configurada {least_rtt} ms")
    return failures, jumps


def main():
    mode = " ".join(sys.argv[1:])
    if mode not in ("", "jump", "report"):
        raise SystemExit(__doc__)
    started = time.monotonic()
    try:
        failures, jumps = play(5 if mode == "" else 1, *(["--e2e-jump"] if mode == "jump" else []))
    finally:
        for process in STARTED:
            process.kill()
            process.wait()
    for line in jumps:
        print("SALTO:", line)
    if mode == "":
        failures += jumps
    elif mode == "jump":
        # O objeto 3 é o barril que o `driver.gd` desloca.
        for role in ("host", "convidado"):
            caught = [line for line in jumps if line.startswith(role) and "objeto 3" in line]
            if len(caught) < 2:
                failures.append(f"{role}: o medidor pegou {len(caught)} dos 2 saltos propositais")
    for failure in failures:
        print("FALHOU:", failure)
    print(f"{'FALHOU' if failures else 'ok'} em {time.monotonic() - started:.0f} s")
    sys.exit(1 if failures else 0)


if __name__ == "__main__":
    # Sem isso, SIGTERM pula o `finally` e deixa processos rodando.
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(1))
    main()

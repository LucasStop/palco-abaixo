#!/usr/bin/env python3
"""Sala pela Epic entre este Mac e um Windows em outra rede, com os pacotes de
tests/online_build.sh. O robô joga nos dois, sem janela.

  online.py USUARIO@WINDOWS cross [N]  o Mac hospeda; N travessias (padrão 5)
  online.py USUARIO@WINDOWS swap [N]   o Windows hospeda
  online.py USUARIO@WINDOWS drops      convidado e anfitrião mortos sem sair, 3 vezes cada
  online.py USUARIO@WINDOWS rooms      sala criada e acessada só pelos botões; cada lado cria uma vez
Acrescente `relay` para passar tudo pela retransmissão da Epic.

O Windows precisa estar com a pessoa conectada: por SSH a Epic não consegue guardar
o identificador do aparelho. Por isso o jogo roda numa tarefa agendada temporária,
apagada no fim. O salto é relatado; quem reprova por salto é two_players.py.
"""

import os
import queue
import re
import subprocess
import sys
import tempfile
import threading
import time

import two_players
from two_players import ROOT, expect, judge, spawn

MAC = os.path.join(ROOT, "build/online/mac/Palco Abaixo.app/Contents/MacOS/Palco Abaixo")
WINDOWS = os.path.join(ROOT, "build/online/windows")
FOLDER = "Downloads\\palco-online"
TASK = "PalcoAbaixoE2E"
NOTICE_LIMIT = 10.0
SOCKET = os.path.join(tempfile.mkdtemp(), "ssh")
target = ""


def ssh(command, check=False):
    options = ["-o", "BatchMode=yes", "-o", "ConnectTimeout=10", "-o", "ControlMaster=auto"]
    options += ["-o", f"ControlPath={SOCKET}", "-o", "ControlPersist=60"]
    result = subprocess.run(
        ["ssh", *options, target, command], capture_output=True, stdin=subprocess.DEVNULL, check=False
    )
    text = result.stdout.decode("utf-8", "replace")
    if check and result.returncode != 0:
        raise SystemExit(f"FALHOU no Windows: {command}\n{text}{result.stderr.decode('utf-8', 'replace')}")
    return text


class Remote:
    """O jogo no Windows, com a mesma cara de um processo de `two_players.spawn`."""

    def __init__(self, *arguments):
        self.lines, self.log, self.code = queue.Queue(), [], None
        line = f"palco-abaixo.exe --headless --log-file log.txt -- {' '.join(arguments)}"
        ssh(f"cd {FOLDER} && (if exist log.txt del log.txt) && (echo @cd /d %~dp0& echo @{line})>run.cmd", True)
        ssh(f"schtasks /run /tn {TASK}", True)
        self.reader = threading.Thread(target=self._read, daemon=True)
        self.reader.start()

    def _read(self):
        started, absent = False, 0
        while True:
            running = "palco-abaixo.exe" in ssh('tasklist /FI "IMAGENAME eq palco-abaixo.exe"')
            text = ssh(f"type {FOLDER}\\log.txt 2>nul").splitlines()
            started = started or running or bool(text)
            for line in text[len(self.log) :]:
                self.log.append(line.rstrip())
                self.lines.put(line.strip())
            # O jogo pode nascer entre as duas consultas: só duas ausências seguidas valem.
            absent = 0 if running else absent + 1
            if started and absent > 1:
                self.code = 0 if any(re.match(r"E2E saved|SALA \w+ ok", line) for line in self.log) else 1
                return
            time.sleep(0.5)

    def wait(self, timeout=None):
        self.reader.join(timeout)
        if self.reader.is_alive():
            raise subprocess.TimeoutExpired("palco-abaixo.exe", timeout)
        return self.code

    def kill(self):
        ssh("taskkill /F /IM palco-abaixo.exe")


def local(*arguments):
    return spawn(MAC, "--headless", "--quit-after", "60000", "--", *arguments)


def code_of(host):
    expect(host, "E2E code", 40.0)
    return next(m.group(1) for line in host.log if (m := re.match(r"E2E code (\w+)", line.strip())))


def cross(first, second, rounds, relay):
    count = f"--e2e-rounds={rounds}"
    host = first("--online", "--players=2", "--who=3", count, *relay)
    two_players.STARTED.append(host)
    guest = second(f"--code={code_of(host)}", count, *relay)
    two_players.STARTED.append(guest)
    failures, jumps = judge(host, guest, rounds, 0)
    for line in jumps:
        print("SALTO:", line)
    return failures


def drops(relay):
    """Quem observa é sempre o Mac, que lê a saída na hora."""
    failures = []
    for attempt in range(1, 4):
        for role, first, second, sign in (
            ("convidado", local, Remote, "E2E crew 1"),
            ("anfitrião", Remote, local, "E2E notice Quem hospedava saiu"),
        ):
            host = first("--online", "--players=2", "--e2e-idle", *relay)
            two_players.STARTED.append(host)
            guest = second(f"--code={code_of(host)}", "--e2e-idle", *relay)
            two_players.STARTED.append(guest)
            seen, dead = (host, guest) if role == "convidado" else (guest, host)
            expect(seen, "E2E crew 2", 60.0)
            start = time.monotonic()
            dead.kill()
            expect(seen, sign, 30.0)
            took = time.monotonic() - start
            print(f"{attempt}: {role} caiu, o outro soube em {took:.1f} s")
            if took > NOTICE_LIMIT:
                failures.append(f"{role}: aviso em {took:.1f} s")
            if role == "convidado" and seen.poll() is not None:
                failures.append("a fase não seguiu depois da queda do convidado")
            seen.kill()
            seen.wait()
            dead.wait(15.0)
    return failures


def rooms():
    failures = []
    for name, first, second in (("Mac cria", local, Remote), ("Windows cria", Remote, local)):
        host = first("--role=epic_host")
        two_players.STARTED.append(host)
        guest = second("--role=epic_guest", f"--room={code_of(host)}")
        two_players.STARTED.append(guest)
        for side in (host, guest):
            if side.wait(120.0) != 0:
                steps = [line.strip() for line in side.log if line.startswith("SALA")]
                failures.append(f"{name}: {steps or 'saiu sem dizer onde'}")
        print(f"{name}: conferido")
    return failures


def main():
    global target
    arguments = [argument for argument in sys.argv[1:] if argument != "relay"]
    relay = ["--relay"] if "relay" in sys.argv else []
    if len(arguments) < 2 or arguments[1] not in ("cross", "swap", "drops", "rooms"):
        raise SystemExit(__doc__)
    target, mode = arguments[:2]
    rounds = int(arguments[2]) if len(arguments) > 2 else 5
    ssh(f"if not exist {FOLDER} mkdir {FOLDER}", True)
    files = [os.path.join(WINDOWS, name) for name in os.listdir(WINDOWS)]
    subprocess.run(["scp", "-qC", "-o", f"ControlPath={SOCKET}", *files, f"{target}:{FOLDER.replace(chr(92), '/')}/"], check=True)
    script = f"%USERPROFILE%\\{FOLDER}\\run.cmd"
    ssh(f'schtasks /create /f /tn {TASK} /sc once /st 00:00 /it /tr "{script}"', True)
    try:
        if mode == "drops":
            failures = drops(relay)
        elif mode == "rooms":
            failures = rooms()
        else:
            sides = (local, Remote) if mode == "cross" else (Remote, local)
            failures = cross(*sides, rounds, relay)
    finally:
        for process in two_players.STARTED:
            process.kill()
        ssh(f"schtasks /delete /f /tn {TASK}")
    for failure in failures:
        print("FALHOU:", failure)
    print("FALHOU" if failures else "ok")
    sys.exit(1 if failures else 0)


if __name__ == "__main__":
    main()

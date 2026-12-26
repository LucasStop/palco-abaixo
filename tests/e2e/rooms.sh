#!/usr/bin/env bash
# A sala inteira pelos botões, com três processos sem janela, por ENet: criar, entrar com
# código errado e certo, chegar no meio da fase, personagem ocupado, apontar, fim de fase,
# sair, quem criou sair e outra sala em seguida. Uso: tests/e2e/rooms.sh [PASTA DOS REGISTROS]
# Sai com 1 se algum passo não acontecer. Só encerra processos que ele mesmo criou.
set -uo pipefail
cd "$(dirname "$0")/../.."
out="${1:-$(mktemp -d)}"
mkdir -p "$out"
port=$((20000 + RANDOM % 20000))
pids=()
trap 'kill "${pids[@]}" 2>/dev/null || true' EXIT
play() {
	timeout 120 godot --headless --path . res://tests/e2e/room_driver.tscn -- \
		--enet --port="$port" --role="$1" >"$out/$1.log" 2>&1 </dev/null &
	pids+=($!)
}
# Espera a linha `$1` de quem cria a sala.
wait_for() {
	for _ in $(seq 150); do
		grep -q "$1" "$out/host.log" 2>/dev/null && return
		kill -0 "${pids[0]}" 2>/dev/null || break
		sleep 0.2
	done
	grep -h "^SALA" "$out"/*.log
	echo "sem '$1'"
	exit 1
}
play host
wait_for "SALA aberta"
play guest
wait_for "SALA fase 1"
play late
status=0
for pid in "${pids[@]}"; do wait "$pid" || status=1; done
grep -h "^SALA" "$out"/{host,guest,late}.log
# Quem hospeda ainda manda um passo a quem acabou de sair.
if grep -hE "SCRIPT ERROR|previously freed|ERROR:|\[ERR\]" "$out"/*.log | grep -v "Unable to send packet on channel 0, max channels: 0"; then
	status=1
fi
exit "$status"

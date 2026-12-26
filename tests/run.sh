#!/usr/bin/env bash
# Roda a suíte do gdUnit4. Sem argumento, roda tudo em partes ao mesmo tempo e mostra
# só as falhas e o total; com uma pasta ou um arquivo, roda só ele, com a saída inteira.
# Entrada fechada: sem isso, um erro de compilação abre o depurador da Godot e o comando
# espera uma tecla para sempre.
# As partes dividem a pasta `user://`: teste que grava arquivo usa pasta com o número do
# processo, nunca `create_temp_dir`, que o gdUnit4 apaga ao fim de cada arquivo de teste.
set -euo pipefail
cd "$(dirname "$0")/.."
godot --headless --path . --import >/dev/null 2>&1 </dev/null
suite=(godot --headless --path . -s "res://addons/gdUnit4/bin/GdUnitCmdTool.gd" --ignoreHeadlessMode -c)
if [ $# -gt 0 ]; then
	exec "${suite[@]}" -a "$1" </dev/null
fi

parts=4
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
files=()
while IFS= read -r file; do files+=("$file"); done < <(grep -rl --include='*_test.gd' '^extends GdUnitTestSuite' tests | sort)
running=()
for part in $(seq 0 $((parts - 1))); do
	chosen=()
	for index in "${!files[@]}"; do
		if [ $((index % parts)) -eq "$part" ]; then chosen+=(-a "res://${files[$index]}"); fi
	done
	"${suite[@]}" -rd "reports/part_$part" "${chosen[@]}" \
		>"$work/$part.log" 2>&1 </dev/null &
	running+=($!)
done
status=0
ran=0
for part in "${!running[@]}"; do
	code=0
	wait "${running[$part]}" || code=$?
	log="$(sed $'s/\x1b\\[[0-9;]*m//g' "$work/$part.log")"
	total="$(grep 'Overall Summary' <<<"$log" || true)"
	suites="$(sed -nE 's/^Executed test suites: \(([0-9]+)\/.*/\1/p' <<<"$log")"
	ran=$((ran + ${suites:-0}))
	if [ "$code" -ne 0 ] || [ -z "$total" ]; then
		status=1
		grep -v 'netfox::' <<<"$log"
	fi
	echo "parte $((part + 1)): ${total:-não terminou} (saída $code)"
done
if [ "$ran" -ne "${#files[@]}" ]; then
	echo "rodaram $ran de ${#files[@]} arquivos de teste" >&2
	status=1
fi
exit $status

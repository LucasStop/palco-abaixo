#!/usr/bin/env bash
# Fotografa as telas em 16:9, 4:3 e 16:10, com texto a 100% e a 150%, e falha se algo
# sair da tela ou cortar. Uso: tests/visual/capturas.sh PASTA [PARTE DO NOME]
set -uo pipefail
cd "$(dirname "$0")/../.."
out="$(mkdir -p "$1" && cd "$1" && pwd)"
failed=0
pids=()
for size in 1920x1080 1440x1080 1280x800; do
	for text in 100 150; do
		mkdir -p "$out/$size-$text"
		# Um erro de script deixaria a janela aberta para sempre.
		timeout 120 godot --path . res://tests/visual/capturas.tscn -- --out="$out/$size-$text" \
			--size="$size" --text="$text" --only="${2:-}" >"$out/$size-$text/log.txt" 2>&1 </dev/null &
		pids+=($!)
	done
done
for pid in "${pids[@]}"; do wait "$pid" || failed=1; done
grep -HE "FALHOU|SCRIPT ERROR|ERROR:" "$out"/*/log.txt | sed "s|$out/||" && failed=1
echo "capturas: $(find "$out" -name '*.png' | wc -l | tr -d ' ') em $out"
exit "$failed"

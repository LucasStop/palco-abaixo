#!/usr/bin/env bash
# Capturas do teste de arte em três janelas; a última não é múltipla de 360 linhas.
set -euo pipefail
cd "$(dirname "$0")/../.."
for size in 1920x1080 1440x1080 1366x768; do
	out="$PWD/design/screenshots/teste-de-arte/$size"
	mkdir -p "$out"
	godot --path . --quit-after 600 --resolution "$size" res://tests/visual/art_test.tscn -- "$out" </dev/null
done

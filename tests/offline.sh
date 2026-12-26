#!/usr/bin/env bash
# Prova a US-07 com a rede negada pelo sistema: o teste do robô sozinho e a cena
# principal aberta por alguns segundos. Só no Mac, porque usa `sandbox-exec`.
set -euo pipefail
cd "$(dirname "$0")/.."
deny=(sandbox-exec -p '(version 1)(allow default)(deny network*)')

if "${deny[@]}" curl -s -m 5 https://example.com >/dev/null 2>&1; then
  echo "FALHOU: a rede não foi negada" >&2
  exit 1
fi
"${deny[@]}" tests/run.sh res://tests/game/solo_test.gd
log="$("${deny[@]}" godot --headless --path . --quit-after 300 2>&1 </dev/null)"
if ! grep -q "Palco Abaixo" <<<"$log" || grep -qE "SCRIPT ERROR|ERROR:" <<<"$log"; then
  echo "$log" >&2
  echo "FALHOU: a cena principal não abriu limpa sem rede" >&2
  exit 1
fi
echo "ok: sem rede, a fase abre e é vencida pelos quatro"

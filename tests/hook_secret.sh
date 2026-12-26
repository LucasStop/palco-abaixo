#!/usr/bin/env bash
# Prova que o hook de commit barra segredo. Usa um clone descartável e um token
# falso sorteado na hora, então nada parecido com segredo entra neste repositório.
set -euo pipefail
cd "$(dirname "$0")/.."
root="$PWD"
trial="$(mktemp -d)"
trap 'rm -rf "$trial"' EXIT
git clone -q "$root" "$trial/repo"
cp lefthook.yml "$trial/repo/"
cd "$trial/repo"
git config user.name teste
git config user.email teste@example.invalid
lefthook install >/dev/null
echo "sem segredo" >ok.txt
git add ok.txt
git commit -q -m "test: commit limpo" >/dev/null 2>&1 || { echo "FALHOU: o hook barrou um commit limpo" >&2; exit 1; }
printf 'github_token = "ghp_%s"\n' "$(openssl rand -hex 18)" >falso.txt
git add falso.txt
if git commit -q -m "test: commit com segredo" >"$trial/log" 2>&1; then
	echo "FALHOU: o segredo passou pelo hook" >&2
	exit 1
fi
grep -q "leaks found" "$trial/log" || { cat "$trial/log" >&2; echo "FALHOU: barrado por outro motivo" >&2; exit 1; }
echo "ok: commit limpo passa e segredo é barrado"

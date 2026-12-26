#!/usr/bin/env bash
# Junta os avisos de terceiros que acompanham cada pacote, em build/AVISOS-DE-TERCEIROS.txt.
# O acordo da Epic só deixa distribuir com eles. O texto da Epic vem do SDK baixado do
# portal dela e fica em .export/, fora do git.
set -euo pipefail
cd "$(dirname "$0")/.."
epic=.export/eos-notices-1.20.1.2/ThirdPartySoftwareNotice.txt
echo "e615048c03a53e625ff6879ebdb58fd8e77c3c76d78b7f710f10e224dc8f03e2  $epic" |
	shasum -a 256 -c - >/dev/null 2>&1 || { echo "falta ou não confere: $epic" >&2; exit 1; }
out=build/AVISOS-DE-TERCEIROS.txt
mkdir -p build
{
	printf 'PALCO ABAIXO: AVISOS DE TERCEIROS\n'
	for part in addons/netfox/LICENSE addons/epic-online-services-godot/LICENSE.md \
		design/brand/fonte/OFL.txt assets/fonts/OFL-Nunito.txt; do
		printf '\n===== %s =====\n\n' "$part"
		cat "$part"
	done
	printf '\n===== Godot Engine =====\n\n'
	godot --headless --path . -s tests/notices.gd </dev/null 2>/dev/null |
		sed -n '/^BEGIN NOTICES$/,/^END NOTICES$/p' | sed '1d;$d'
	printf '\n===== Epic Online Services SDK 1.20.1.2 =====\n\n'
	iconv -f WINDOWS-1252 -t UTF-8 "$epic" | tr -d '\r'
} >"$out"
for text in "GODOT ENGINE" "Mozilla Public License" "Delano Lourenco" "CityHash" "Bowlby" "Nunito" "Tamás"; do
	grep -qF "$text" "$out" || { echo "avisos sem $text" >&2; exit 1; }
done
# O jogo mostra o mesmo texto em Opções, Sobre.
cp "$out" ui/legal/notices.txt
echo "pronto: $out"

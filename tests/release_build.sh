#!/usr/bin/env bash
# Pacotes de lançamento para Windows, Mac e Linux, em build/release/, com as chaves da
# Epic, a licença, as instruções e os avisos de terceiros. Só monta: não publica nada.
# Quem tem o arquivo consegue extrair as chaves: só as de um cliente sem permissão de gestão.
# Antes, uma vez: tests/epic_keys.sh
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
keys="$root/.export/eos_credentials.gd"
[ -f "$keys" ] || { echo "faltam as chaves: rode tests/epic_keys.sh" >&2; exit 1; }
[ -f "$root/addons/epic-online-services-godot/eosg.gdextension" ] || {
	echo "falta a biblioteca: addons/epic-online-services-godot/download.sh" >&2; exit 1
}
cd "$root"
before="$(shasum ui/legal/notices.txt)"
tests/notices.sh >/dev/null
[ "$before" = "$(shasum ui/legal/notices.txt)" ] || {
	echo "ui/legal/notices.txt estava velho e foi refeito: confira, faça o commit e rode de novo" >&2; exit 1
}
version="$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)"
grep -qF "PALCO ABAIXO $version" docs/LEIA-ME.txt || { echo "LEIA-ME.txt não é da $version" >&2; exit 1; }
[ "$(grep -c "version=\"$version\"" export_presets.cfg)" = 2 ] || {
	echo "export_presets.cfg não é da $version" >&2; exit 1
}
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
rsync -a --exclude .git --exclude .export --exclude build --exclude reports --exclude '.env*' "$root/" "$work/game/"
cp "$keys" "$work/game/net/eos_credentials.gd"
cd "$work/game"
for system in Windows macOS Linux; do
	WITH_EPIC_KEYS=1 tests/export.sh "$system" >"$work/log" 2>&1 || {
		echo "a exportação para $system falhou; rode tests/export.sh $system para ver o motivo" >&2; exit 1
	}
done
mkdir build/mac
unzip -q build/palco-abaixo-macos.zip -d build/mac
# A Godot reassina o framework da Epic e deixa o selo inválido; num app baixado, o Mac pode
# chamar isso de "danificado" e não oferecer "Abrir Mesmo Assim". Assinatura avulsa: a de
# desenvolvimento poria o nome do autor em cada cópia sem evitar o aviso.
app="build/mac/Palco Abaixo.app"
codesign --force --options runtime --sign - \
	"$app/Contents/Frameworks/libeosg.macos.template_release.framework" 2>/dev/null
codesign --force --preserve-metadata=entitlements,flags --sign - "$app" 2>/dev/null
codesign --verify --deep --strict "$app"
mkdir "$work/kit" "$work/out"
cp docs/LEIA-ME.txt "$work/kit/"
cp ui/legal/license_pt.txt "$work/kit/LICENCA.txt"
cp ui/legal/notices.txt "$work/kit/AVISOS-DE-TERCEIROS.txt"
cp "$work"/kit/*.txt build/mac/
cp "$work"/kit/*.txt build/linux/
# O Bloco de Notas antigo só quebra linha com CRLF.
for text in "$work"/kit/*.txt; do
	awk '{ printf "%s\r\n", $0 }' "$text" >"build/windows/$(basename "$text")"
done
for system in windows mac linux; do
	(cd "build/$system" && zip -qry "$work/out/palco-abaixo-$version-$system.zip" .)
done
check() {
	# Lista inteira antes: com pipefail, o grep -q que acha cedo derruba o unzip.
	local packed file
	packed="$(unzip -l "$work/out/palco-abaixo-$version-$1.zip")"
	for file in "${@:2}" LEIA-ME.txt LICENCA.txt AVISOS-DE-TERCEIROS.txt; do
		grep -qF "$file" <<<"$packed" || { echo "faltou $file em $1" >&2; exit 1; }
	done
}
check windows palco-abaixo.exe palco-abaixo.pck EOSSDK-Win64-Shipping.dll libeosg.windows
check mac "Palco Abaixo.app/Contents/MacOS/Palco Abaixo" libEOSSDK-Mac libeosg.macos
check linux palco-abaixo.x86_64 palco-abaixo.pck libEOSSDK-Linux libeosg.linux
rm -rf "$root/build/release"
mv "$work/out" "$root/build/release"
ls -l "$root/build/release"

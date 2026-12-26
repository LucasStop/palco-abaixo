#!/usr/bin/env bash
# Pacotes de TESTE para Mac e Windows, com as chaves da Epic e o robô do E2E dentro.
# Não distribuir: quem tem o arquivo extrai as chaves, e faltam a licença e os avisos
# que a Epic exige. Monta tudo numa cópia, em build/online/.
# Antes, uma vez: tests/epic_keys.sh
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
keys="${EPIC_KEYS:-$root/.export/eos_credentials.gd}"
[ -f "$keys" ] || { echo "faltam as chaves: rode tests/epic_keys.sh" >&2; exit 1; }
[ -f "$root/addons/epic-online-services-godot/eosg.gdextension" ] || {
	echo "falta a biblioteca: addons/epic-online-services-godot/download.sh" >&2; exit 1
}
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
rsync -a --exclude .git --exclude .export --exclude build --exclude reports --exclude '.env*' "$root/" "$work/game/"
cp "$keys" "$work/game/net/eos_credentials.gd"
cd "$work/game"
# O pacote comum deixa tests/ de fora; este leva o robô.
sed -i.bak 's#addons/gdUnit4/\*,tests/\*#addons/gdUnit4/*,tests/core/*,tests/game/*,tests/net/*#' export_presets.cfg
rm export_presets.cfg.bak
# A Godot exportada não aceita cena por argumento: aqui o robô é a cena principal.
# Sem o flush, o registro no Windows só apareceria no fim.
sed -i.bak 's#^run/main_scene=.*#run/main_scene="res://tests/e2e/driver.tscn"\
run/flush_stdout_on_print=true#' project.godot
rm project.godot.bak
for system in macOS Windows; do
	WITH_EPIC_KEYS=1 tests/export.sh "$system" >"$work/log" 2>&1 || {
		echo "a exportação para $system falhou; rode tests/export.sh $system para ver o motivo" >&2; exit 1
	}
done
unzip -q build/palco-abaixo-macos.zip -d build/mac
# A Godot reassina o framework da Epic e deixa o selo inválido.
app="build/mac/Palco Abaixo.app"
# Com o certificado de desenvolvimento, as Chaves do Mac pedem permissão uma vez só;
# com assinatura avulsa ("-"), pedem a cada pacote novo.
who="$(security find-identity -v -p codesigning | awk '/Apple Development/ {print $2; exit}')"
who="${who:--}"
codesign --force --options runtime --sign "$who" "$app/Contents/Frameworks/libeosg.macos.template_release.framework" 2>/dev/null
codesign --force --preserve-metadata=entitlements,flags --sign "$who" "$app" 2>/dev/null
codesign --verify --deep --strict "$app"
rm -rf "$root/build/online"
mkdir -p "$root/build/online"
mv build/mac "$root/build/online/mac"
mv build/windows "$root/build/online/windows"
echo "pronto: build/online/mac e build/online/windows (só para teste)"

#!/usr/bin/env bash
# Abre o pacote de Linux numa janela de verdade (Xvfb, sem placa de vídeo), anda e
# pula pelo teclado e confere que a imagem mudou. As duas capturas ficam em build/janela/.
# A máquina do CI não tem placa de som, daí o driver Dummy: som não é testado aqui.
# Precisa de xvfb, xdotool, imagemagick e mesa-vulkan-drivers.
set -euo pipefail
cd "$(dirname "$0")/.."
if [ -z "${IN_XVFB:-}" ]; then
	IN_XVFB=1 exec xvfb-run -a -s "-screen 0 1280x720x24" "$0"
fi
out=build/janela
mkdir -p "$out"
build/linux/palco-abaixo.x86_64 --audio-driver Dummy --windowed --position 0,0 --resolution 1280x720 >"$out/jogo.log" 2>&1 </dev/null &
game=$!
trap 'kill "$game" 2>/dev/null || true' EXIT
# Sem placa, compilar os shaders demora: espera a tela deixar de ser uma cor só.
for _ in $(seq 60); do
	sleep 1
	kill -0 "$game" || { cat "$out/jogo.log"; exit 1; }
	import -window root "$out/antes.png"
	[ "$(identify -format %k "$out/antes.png")" -gt 50 ] && break
done
sleep 5
import -window root "$out/antes.png"
window="$(xdotool search --onlyvisible --name 'Palco Abaixo' | head -1)"
xdotool windowfocus "$window" || true
xdotool keydown d
sleep 1
xdotool keydown space
sleep 1
xdotool keyup space keyup d
sleep 1
import -window root "$out/depois.png"
kill -0 "$game"
cat "$out/jogo.log"
if grep -qE "SCRIPT ERROR|ERROR:|Can't open" "$out/jogo.log"; then exit 1; fi
# A câmera segue quem joga: se andou, boa parte da tela muda.
changed="$(compare -metric AE -fuzz 5% "$out/antes.png" "$out/depois.png" null: 2>&1 || true)"
echo "pixels que mudaram: $changed"
awk -v n="$changed" 'BEGIN { exit !(n + 0 > 20000) }'

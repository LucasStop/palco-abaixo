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
# Sem placa, compilar os shaders demora. O canto da tela sai do preto do servidor, passa
# pelo cinza da abertura da Godot (#242424) e só então fica na cor de fundo da licença.
corner=""
for _ in $(seq 90); do
	sleep 1
	kill -0 "$game" || { cat "$out/jogo.log"; exit 1; }
	import -window root "$out/antes.png"
	corner="$(convert "$out/antes.png" -format '%[hex:p{1270,710}]' info:)"
	case "$corner" in 000000* | 242424*) ;; *) break ;; esac
done
case "$corner" in 000000* | 242424*) echo "o jogo não apareceu"; exit 1 ;; esac
sleep 3
window="$(xdotool search --onlyvisible --name 'Palco Abaixo' | head -1)"
xdotool windowfocus "$window" || true
# Enter no botão em foco leva até a fase: no mapa, a cidade e depois o botão de jogar.
for screen in licenca menu mapa mapa-jogar escolha cena-1 cena-2 cena-3; do
	import -window root "$out/$screen.png"
	xdotool key Return
	sleep 2
done
import -window root "$out/antes.png"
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

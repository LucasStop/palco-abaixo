#!/usr/bin/env bash
# Lê o .env e guarda as chaves da Epic no formato que o jogo carrega, em
# .export/eos_credentials.gd: fora do git e legível só pelo dono. Não imprime valor.
# Quem usa é tests/online_build.sh. Rodar uma vez, e de novo se a chave mudar.
#   tests/epic_keys.sh [caminho do .env]
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
env_file="${1:-$root/.env}"
[ -f "$env_file" ] || { echo "sem $env_file" >&2; exit 1; }
env_file="$(cd "$(dirname "$env_file")" && pwd)/$(basename "$env_file")"
keys="${EPIC_KEYS:-$root/.export/eos_credentials.gd}"
umask 077
mkdir -p "$(dirname "$keys")"
names=(EOS_PRODUCT_ID EOS_SANDBOX_ID EOS_DEPLOYMENT_ID EOS_CLIENT_ID EOS_CLIENT_SECRET EOS_ENCRYPTION_KEY)
unset "${names[@]}"
set -a
# shellcheck disable=SC1090
. "$env_file"
for name in "${names[@]:0:5}"; do
	[ -n "${!name:-}" ] || { echo "falta $name" >&2; exit 1; }
done
rm -f "$keys"
# JSON é um dicionário válido em GDScript.
printf 'extends RefCounted\nconst VALUES := %s\n' \
	"$(jq -n '$ARGS.positional as $names | env | with_entries(select(.key | IN($names[])))' --args "${names[@]}")" >"$keys"
echo "ok: chaves guardadas em .export/, fora do git"

#!/usr/bin/env bash
# App no seu computador, busca de produtos num servidor virtual do Cloudflare.
#   ./rodar.sh                                  servidor simulado aqui mesmo (sem conta)
#   ./rodar.sh https://helplocal.NOME.workers.dev   servidor já publicado
set -Eeuo pipefail
cd "$(dirname "$0")"

if command -v flutter >/dev/null; then FLUTTER=(flutter); DART=(dart)
elif command -v fvm >/dev/null; then FLUTTER=(fvm flutter); DART=(fvm dart)
else echo "ERRO: não encontrei o Flutter."; exit 1; fi
command -v node >/dev/null || { echo "ERRO: instale o Node 22 ou mais novo."; exit 1; }
[ "$(node -p 'process.versions.node.split(".")[0]')" -ge 22 ] || { echo "ERRO: o Cloudflare precisa do Node 22 ou mais novo."; exit 1; }

API="${1:-}"
API="${API%/}"
if [ -z "$API" ]; then
  API="http://127.0.0.1:8787"
  if curl -s -o /dev/null "$API"; then echo "ERRO: a porta 8787 já está em uso."; exit 1; fi
  LOG="$(mktemp)"
  set -m
  npx --yes wrangler@4 dev --config cloudflare/local.jsonc --ip 127.0.0.1 --port 8787 >"$LOG" 2>&1 </dev/null &
  SERVER=$!
  set +m
  trap 'kill -- -"$SERVER" 2>/dev/null || true' EXIT
  trap 'exit 130' INT TERM
  echo "Ligando o servidor virtual (a primeira vez demora um pouco)..."
  for _ in $(seq 1 120); do
    curl -s -o /dev/null "$API" && break
    kill -0 "$SERVER" 2>/dev/null || { cat "$LOG"; exit 1; }
    sleep 1
  done
  curl -s -o /dev/null "$API" || { echo "ERRO: o servidor não respondeu."; cat "$LOG"; exit 1; }
fi
echo "Servidor: $API"

"${FLUTTER[@]}" pub get
"${DART[@]}" run llamadart:web_setup || echo "AVISO: IA do aparelho indisponível; a busca segue por palavras."

ARGS=()
[ -f firebase_config.json ] && ARGS=(--dart-define-from-file=firebase_config.json)
echo "Quando aparecer 'is being served', abra http://127.0.0.1:8080"
"${FLUTTER[@]}" run -d web-server --web-hostname 127.0.0.1 --web-port 8080 \
  ${ARGS[@]+"${ARGS[@]}"} --dart-define=ZAFFARI_PROXY_URL="$API"

#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

if ! command -v flutter >/dev/null 2>&1; then
  echo "ERRO: Flutter SDK não encontrado. Instale o Flutter e tente novamente."
  exit 1
fi
if ! command -v node >/dev/null 2>&1; then
  echo "ERRO: Node.js 18 ou superior é obrigatório para o proxy do catálogo oficial."
  exit 1
fi
NODE_MAJOR="$(node -p 'Number(process.versions.node.split(".")[0])')"
if [ "$NODE_MAJOR" -lt 18 ]; then
  echo "ERRO: Node.js 18 ou superior é necessário. Versão atual: $(node --version)"
  exit 1
fi

# Seleciona portas livres sem encerrar serviços que já estejam em execução.
PROXY_PORT="${HELPLOCAL_PROXY_PORT:-8765}"
while command -v lsof >/dev/null 2>&1 && lsof -nP -iTCP:"$PROXY_PORT" -sTCP:LISTEN >/dev/null 2>&1; do
  PROXY_PORT=$((PROXY_PORT + 1))
done
WEB_PORT="${HELPLOCAL_WEB_PORT:-8080}"
while command -v lsof >/dev/null 2>&1 && lsof -nP -iTCP:"$WEB_PORT" -sTCP:LISTEN >/dev/null 2>&1; do
  WEB_PORT=$((WEB_PORT + 1))
done

PROXY_LOG="${TMPDIR:-/tmp}/helplocal-market-proxy-$$.log"
HELPLOCAL_PROXY_PORT="$PROXY_PORT" node "$ROOT/tool/zaffari_proxy.js" >"$PROXY_LOG" 2>&1 &
PROXY_PID=$!
cleanup() {
  kill "$PROXY_PID" >/dev/null 2>&1 || true
  wait "$PROXY_PID" 2>/dev/null || true
}
trap cleanup EXIT INT TERM

# Não abre a interface até confirmar que o proxy está realmente respondendo.
READY=0
for _ in $(seq 1 40); do
  if ! kill -0 "$PROXY_PID" >/dev/null 2>&1; then
    echo "ERRO: o proxy do catálogo não iniciou. Log: $PROXY_LOG"
    cat "$PROXY_LOG"
    exit 1
  fi
  if node -e "fetch('http://127.0.0.1:${PROXY_PORT}/health').then(r=>{if(!r.ok)process.exit(1);return r.json()}).then(j=>{if(j.ok!==true)process.exit(1)}).catch(()=>process.exit(1))" >/dev/null 2>&1; then
    READY=1
    break
  fi
  sleep 0.25
done
if [ "$READY" -ne 1 ]; then
  echo "ERRO: o proxy não respondeu ao teste de disponibilidade. Log: $PROXY_LOG"
  cat "$PROXY_LOG"
  exit 1
fi

echo "Proxy multi-mercados ativo e testado em http://127.0.0.1:${PROXY_PORT}"
flutter config --enable-web >/dev/null
flutter pub get
# O runtime local da IA é auxiliar. Falha ao preparar WebAssembly não deve
# impedir a pesquisa de produtos, que consulta diretamente o catálogo oficial.
if ! dart run llamadart:web_setup; then
  echo "AVISO: não foi possível preparar o runtime local da IA. A pesquisa oficial continua disponível sem interpretação por IA."
fi

echo "Abrindo HelpLocal em http://127.0.0.1:${WEB_PORT}"
FIREBASE_ARGS=()
[ -f firebase_config.json ] && FIREBASE_ARGS=(--dart-define-from-file=firebase_config.json)
[ -n "${FUEL_API_URL:-}" ] && FIREBASE_ARGS+=("--dart-define=FUEL_API_URL=$FUEL_API_URL")
flutter run ${FIREBASE_ARGS[@]+"${FIREBASE_ARGS[@]}"} -d web-server --web-hostname 127.0.0.1 --web-port "$WEB_PORT" \
  --dart-define=ZAFFARI_PROXY_URL="http://127.0.0.1:${PROXY_PORT}"

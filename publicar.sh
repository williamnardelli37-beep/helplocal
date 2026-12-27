#!/usr/bin/env bash
# Faz tudo no terminal: instala a ferramenta, entra na conta, cria as senhas e publica.
set -Eeuo pipefail
cd "$(dirname "$0")"
command -v npm >/dev/null || { echo "ERRO: instale o Node.js (https://nodejs.org)."; exit 1; }
[ -f firebase_config.json ] || { echo "ERRO: falta firebase_config.json (python3 run_app.py, opção 4)."; exit 1; }
PROJECT="$(node -p 'require("./firebase_config.json").FIREBASE_PROJECT_ID')"
command -v firebase >/dev/null || npm install -g firebase-tools
firebase login

# Cria só o segredo que ainda não existe.
secret() {
  firebase functions:secrets:access "$1" --project "$PROJECT" >/dev/null 2>&1 && return 0
  printf '%s' "$2" | firebase functions:secrets:set "$1" --project "$PROJECT" --data-file -
}
secret GEMINI_API_KEY pendente
secret AI_PC_TOKEN "$(openssl rand -hex 24)"
secret ADMIN_TOKEN "$(openssl rand -hex 24)"
./deploy.sh
echo "Senha de administrador: firebase functions:secrets:access ADMIN_TOKEN --project $PROJECT"

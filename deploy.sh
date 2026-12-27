#!/usr/bin/env bash
# Publica tudo no Firebase: ./deploy.sh
set -Eeuo pipefail
cd "$(dirname "$0")"
for c in flutter node npm firebase; do
  command -v "$c" >/dev/null || { echo "ERRO: falta instalar '$c' (veja FIREBASE.md)."; exit 1; }
done
[ -f firebase_config.json ] || { echo "ERRO: falta firebase_config.json (python3 run_app.py, opção 4)."; exit 1; }
PROJECT="$(node -p 'require("./firebase_config.json").FIREBASE_PROJECT_ID')"
[ -n "$PROJECT" ] || { echo "ERRO: firebase_config.json sem FIREBASE_PROJECT_ID."; exit 1; }
API="https://southamerica-east1-$PROJECT.cloudfunctions.net/api"

cp tool/zaffari_proxy.js functions/proxy.js
node -e 'const d=require("./assets/mock/db.json");require("fs").writeFileSync("functions/seed.json",JSON.stringify({fuelTypes:d.fuelTypes,fuelStations:d.fuelStations},null,2)+"\n")'
npm --prefix functions install
npm --prefix functions test
firebase deploy --project "$PROJECT" --only functions,firestore:rules

flutter pub get
dart run llamadart:web_setup || echo "AVISO: IA do aparelho indisponível na web; a busca segue por palavras."
flutter build web --release --dart-define-from-file=firebase_config.json \
  --dart-define=HELPLOCAL_API_URL="$API" \
  --dart-define=ZAFFARI_PROXY_URL="$API" \
  --dart-define=FUEL_API_URL="$API"
firebase deploy --project "$PROJECT" --only hosting

echo "Publicado: https://$PROJECT.web.app  |  API: $API"

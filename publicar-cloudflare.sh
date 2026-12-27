#!/usr/bin/env bash
# Publica o site e a busca de produtos no Cloudflare: ./publicar-cloudflare.sh
set -Eeuo pipefail
cd "$(dirname "$0")"
for c in flutter node npx python3; do
  command -v "$c" >/dev/null || { echo "ERRO: falta instalar '$c'."; exit 1; }
done
[ -f firebase_config.json ] || { echo "ERRO: falta firebase_config.json."; exit 1; }

node --test cloudflare/worker.test.mjs

# O db.json vai junto no site: publica com dados fictícios e devolve o original.
BACKUP="$(mktemp)"
cp assets/mock/db.json "$BACKUP"
trap 'cp "$BACKUP" assets/mock/db.json; rm -f "$BACKUP"' EXIT
python3 cloudflare/dados_publicos.py assets/mock/db.json

flutter pub get
dart run llamadart:web_setup || echo "AVISO: IA do aparelho indisponível; a busca segue por palavras."
flutter build web --release --dart-define-from-file=firebase_config.json \
  --dart-define=ZAFFARI_PROXY_URL=/ \
  --dart-define=HELPLOCAL_API_URL= \
  --dart-define=FUEL_API_URL=
cp web/_headers web/privacidade.html build/web/

npx --yes wrangler@4 login
npx --yes wrangler@4 deploy

echo
echo "Falta um passo para o login funcionar:"
echo "copie o endereço acima (sem https://) em Firebase > Authentication > Configurações > Domínios autorizados."

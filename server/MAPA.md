# Mapa: app → rota → tabela

| Área | Rotas do app | Tabelas | Hoje |
|---|---|---|---|
| Combustíveis | GET /fuels, /fuels/types | fuel_types, fuel_prices, markets | **banco local** |
| Mercados | /markets, /markets/nearby, /markets/{id}[/prices, /fuel-prices] | markets, product_prices | modo demo |
| Catálogo | /catalog/categories, /products/{id}, /compare | products, product_prices | modo demo |
| Carrinho | /cart, /cart/items/{id}, /cart/totals | cart_items | modo demo |
| Conta | /auth/*, /me/devices | users, devices | demo / Firebase |
| Conteúdo | /banners, /notifications | banners, notifications | modo demo |

`search_history` está só mapeada. Contratos das rotas: `docs/`.

## Antes de ir para a nuvem
HTTPS, PostgreSQL, validar o token do Firebase no servidor, limitar CORS e requisições, backup.

## Cadastrar um preço
    curl -X POST http://127.0.0.1:8000/fuels/price -H "Authorization: Bearer $ADMIN_TOKEN" -d '{"market_id":101,"type":"gasolina_comum","price":5.99}'

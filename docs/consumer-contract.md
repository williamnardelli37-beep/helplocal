# Contrato de API — Consumidor (v1.8, lei para ambos)

> Cópia do contrato do plano "Fim do mock" (16-09-2026). A cópia canónica vive no backend em `docs/api/consumer.md`. **Qualquer alteração passa por PR nos dois repositórios no mesmo dia.**
>
> **Histórico:** v1.0 (16-09) contrato inicial · **v1.1** (16-09) booleanos em query `1`/`0` e notas de implementação · **v1.2** (16-09) mercados não activos não existem para a API · **v1.3** (17-09) campo aditivo `logo_url` no `market` e no market resumido · **v1.4** reservada (caixa de 60 km + cap de 300 em `/markets/nearby`; ainda por publicar) · **v1.5** (20-09, Fase 2 Push) `POST/DELETE /me/devices` · **v1.6** (23-09-2026, Fase 2b): tipos de notificação personalizáveis (`type_info`), imagem e mercado nas notificações; push Android só `data` · **v1.7** reservada (localidades) · **v1.8** (06-10-2026) campo aditivo `cover_url` no `market` (capa do perfil).

Base `/api/v2/*`, `Accept: application/json`, **Bearer com ability `consumer`** em tudo (o router da app já obriga login). Rotas de leitura ficam num grupo próprio `consumer.read` para poderem tornar-se públicas com uma linha, mais tarde.

## Regras gerais
- Paginação por cursor: `{data:[…], links:{next,prev}, meta:{per_page}}`. `per_page` default **20**, máx **50**; `/markets` e `/markets/{id}/prices` default **50**.
- Dinheiro `"4.89"` (string, 2 casas, BRL). `distance_km` é **float** com 1 decimal (não é dinheiro). `lat/lng` floats.
- `lat`/`lng` de query são **opcionais**: sem eles não há `distance_km` (vem `null`) nem ordenação por distância.
- IDs inteiros em tudo. O seed converte `m001`→1, `p012`→12, `f003`→103 (postos = 100 + n) para os dois lados mostrarem os mesmos números.
- Erros: como no PLANO_AUTH (`message`, `code?`, `errors?`). Novos `code`: `email_unverified` (403 nas escritas: avaliação, carrinho).

## Recursos

**`category`** `{id, name}` · **`brand`** `{id, name}` · **`fuel_type`** `{id, slug, name}` (slugs: `gasolina_comum`, `gasolina_aditivada`, `etanol`, `diesel`, `gnv`)

**`product`**
```json
{ "id": 12, "name": "Arroz parboilizado Tio João 5kg", "ean": "7893500020158", "unit": "5kg",
  "image_url": null, "brand": {"id": 3, "name": "Tio João"}, "category": {"id": 1, "name": "Mercearia"},
  "min_price": "24.74", "offers_count": 6 }
```
`min_price` = menor preço entre **todos** os mercados que têm o produto (`null` se nenhum). É o "desde R$ X" da pesquisa.

**`market`** (mercados **e** postos — `type` distingue)
```json
{ "id": 1, "name": "Companhia Zaffari & Bourbon", "trade_name": "Zaffari", "logo_url": "http://localhost/storage/seed/markets/zaffari.png", "type": "market",
  "cover_url": "http://localhost/storage/markets/covers/01JABCDEFGHJKMNPQRSTVWXYZ0.jpg",
  "phone": "5554322090000",
  "address": { "street": "Rua Os Dezoito do Forte", "number": "2440", "district": "São Pelegrino",
               "city": "Caxias do Sul", "state": "RS", "cep": null,
               "formatted": "Rua Os Dezoito do Forte, 2440 - São Pelegrino, Caxias do Sul - RS" },
  "location": { "lat": -29.1601, "lng": -51.1685 }, "distance_km": 1.2,
  "rating": 4.7, "rating_count": 322, "prices_updated_at": "2026-09-16T08:00:00-03:00",
  "is_open": true,
  "hours": [ { "day": 1, "opens_at": "08:00", "closes_at": "22:00" }, … { "day": 0, "opens_at": "08:30", "closes_at": "20:00" } ] }
```
`type`: `market` | `fuel_station`. `hours.day`: 0=domingo…6=sábado; dia ausente = fechado; `closes_at` ≤ `opens_at` = fecha no dia seguinte (`"00:00"` = meia-noite). `is_open` calculado no servidor com `markets.timezone` (default `America/Sao_Paulo`, não exposto). `GET /markets/{id}` acrescenta `"my_evaluation": {"rating": 4} | null`.

**`offer`** `{ market: {…market resumido…}, price: "4.89", updated_at }` · **`fuel_offer`** `{ market, fuel_type, price, updated_at }`

**`banner`** `{id, title, tag, image_url, link_url, position}` · **`notification`** `{id, type, type_info, title, body|null, image_url|null, image_still_url|null, market|null, created_at}` — ver § Push com imagem e tipos (v1.6); `type` é a key do tipo e **deixou de ser um conjunto fechado**

**`cart`**
```json
{ "items": [ { "product": {…product…}, "quantity": 2, "updated_at": "…" } ], "items_count": 8, "updated_at": "…" }
```
A flag "incluído na comparação" (`selected`) **fica no telemóvel** (estado de UI); o servidor guarda só produto + quantidade.

**`comparison`** (forma do `ROADMAP.md` §`/cart/totals`)
```json
{ "items_count": 8,
  "totals": [ { "market": {…}, "total": "82.15", "available_items": 7, "missing_items": [ {"id": 61, "name": "Azeite 500ml"} ] } ],
  "cheapest_market_id": 9 }
```
Ordenação de `totals`: `available_items` desc, depois `total` asc. `cheapest_market_id` = primeiro da lista. A app calcula "você economiza" localmente (último − primeiro entre os que têm todos os itens).

## Endpoints

| Método/rota | Query/body | Devolve | Notas |
|---|---|---|---|
| `GET /catalog/categories` | — | `[category]` (não paginado) | chips da pesquisa |
| `GET /products` | `q?`, `category_id?`, `ean?`, `cursor?`, `per_page?` | pág. `[product]` | `q` procura em nome+marca+EAN, sem acentos, substring (pg_trgm). `ean` é filtro exacto (scanner usa o 1.º resultado; 0 resultados = não encontrado). Sem `q`/`ean`: ordem por nome |
| `GET /products/{id}` | — | `product` | |
| `GET /products/{id}/compare` | `lat?`, `lng?` | `{ product, offers:[offer], cheapest_market_id }` | `offers` ordenadas por preço; cache Redis (ver B5) |
| `POST /compare` | `{ items:[{product_id, quantity}], lat?, lng? }` | `comparison` | stateless — serve o carrinho ainda-local e a comparação; máx 100 itens; throttle 30/min por utilizador |
| `GET /markets` | `lat?`, `lng?`, `type?`, `q?`, `cursor?`, `per_page?` | pág. `[market]` | com `lat/lng`: ordem por distância (tiebreak `id`); `q` em `trade_name`/`name` |
| `GET /markets/nearby` | `lat`, `lng`, `radius_km?=15`, `type?` | `[market]` **não paginado, sem `hours`**, máx 300 | pins do mapa e "mercados próximos" da home |
| `GET /markets/{id}` | `lat?`, `lng?` | `market` + `my_evaluation` | perfil |
| `GET /markets/{id}/prices` | `q?`, `sort?=name\|price`, `only_cheapest?`, `cursor?`, `per_page?` | pág. `[{ product, price, is_cheapest, updated_at }]` | lista de preços do estabelecimento; `is_cheapest` = este mercado tem o `min_price` do produto |
| `GET /markets/{id}/fuel-prices` | — | `[{ fuel_type, price, is_cheapest, updated_at }]` | perfil de posto (`404` se `type=market`) |
| `PUT /markets/{id}/evaluation` | `{ rating: 1..5 }` | `200 { data: { rating, market: { rating, rating_count } } }` | idempotente (1 por utilizador/mercado); requer email verificado (`403 email_unverified`) |
| `GET /fuels/types` | — | `[fuel_type]` | |
| `GET /fuels` | `type` (slug), `lat?`, `lng?` | `[fuel_offer]` não paginado | postos ordenados por preço/L asc |
| `GET /cart` | — | `cart` | |
| `PUT /cart` | `{ items:[{product_id, quantity}] }` | `cart` | substitui tudo — migração do carrinho local no 1.º login e reconciliação |
| `PUT /cart/items/{product_id}` | `{ quantity: 1..99 }` | `cart` | cria ou actualiza; idempotente (repetições seguras) |
| `DELETE /cart/items/{product_id}` | — | `204` | |
| `DELETE /cart` | — | `204` | |
| `GET /cart/totals` | `lat?`, `lng?` | `comparison` | alias de `POST /compare` sobre o carrinho do servidor |
| `GET /banners` | — | `[banner]` activos, por `position` | |
| `GET /notifications` | `cursor?` | pág. `[notification]` | broadcast (`user_id` nulo) + dirigidas; exclui apagadas pelo utilizador; ordem `created_at` desc |
| `DELETE /notifications/{id}` | — | `204` | marca `notification_dismissals` (não apaga o registo) |
| `DELETE /notifications` | — | `204` | "limpar tudo" |
| `GET /me/notification-preferences` | — | `{ new_features, newsletter, offers, rewards, sounds }` (bools) | devolve defaults `true` se ainda não houver linha |
| `PUT /me/notification-preferences` | os 5 bools (parciais aceites) | idem | |
| `POST /me/devices` (v1.5) | `token` (FCM, 20–512 chars `[A-Za-z0-9:_-]`), `platform` (`android`\|`ios`), `app_version?` | `204` | **upsert por token** — se o token estava noutra conta, passa para a actual. Bearer, email verificado **não** exigido. `422` · `401` · `403 account_suspended` · `429` (30/min por utilizador) |
| `DELETE /me/devices` (v1.5) | `token` | `204` | **idempotente** (token desconhecido ou de outra conta → `204` na mesma). `422` · `401` · `403` |

Escritas (`PUT /markets/{id}/evaluation`, `/cart*`) passam por `verified` (D1 do PLANO_AUTH). Leitura nunca.

## Notas de implementação (v1.1, 16-09-2026)

Clarificações fechadas pelo backend e adoptadas pelos dois lados:

- **Booleanos em query** vão como `1`/`0` (ex.: `only_cheapest=1`); a regra `boolean` do Laravel rejeita `"true"`.
- **`market` "resumido"** — em `offer.market`, `fuel_offer.market`, `comparison.totals[].market` e `GET /markets/nearby` **não** vêm `cover_url` (v1.8), `phone`, `hours`, `is_open` nem `my_evaluation`. O mobile trata-os como opcionais.
- **`comparison.items_count`** = número de **linhas** (produtos distintos), não a soma de quantidades.
- **`comparison.totals`** só inclui mercados com pelo menos um dos produtos pedidos; postos nunca entram; tiebreak por `id` depois de `available_items desc, total asc`.
- **`DELETE /notifications/{id}`** de outro utilizador → `404`; repetido para a mesma → `204` (idempotente).
- Tipos de notificação do seed `tip`/`alert` são importados como `system`.

## Estado dos mercados (v1.2, 16-09-2026)

`markets.status` (`pending` | `active` | `suspended` | `rejected`) é gerido nos dashboards admin/merchant e **não é exposto**: para a API do consumidor, **mercados não activos não existem** — ausentes em `/markets`, `/markets/nearby`, `/products` (`min_price`/`offers_count` só de activos), `/products/{id}/compare`, `/compare`, `/cart/totals` e `/fuels`; e `404` em `/markets/{id}`, `/markets/{id}/prices`, `/markets/{id}/fuel-prices` e `PUT /markets/{id}/evaluation`. Um mercado suspenso entretanto desaparece da home/mapa na próxima leitura: o mobile refaz o pedido ao entrar em Início/Locais, ao voltar do segundo plano e com pull-to-refresh. O mobile mostra "estabelecimento indisponível" num `404` de perfil (sem "tentar novamente"). `image_url` continua a ser o campo exposto (o armazenamento passou a `image_path` + disco configurável, sem alteração no fio).

## Logótipo do estabelecimento (v1.3, 17-09-2026)

Campo **aditivo** `logo_url` (`string|null`) no `market` **e** no market resumido (`offer`, `comparison.totals[].market`, `/markets/nearby`): URL absoluto do logótipo; `null` quando não há. O mobile lê-o em `Market.logoUrl` e mostra-o nos pins, nas listas e no perfil; sem logótipo fica a inicial. **Previsto para a v1.9 (Onda A, B-11; ainda não existe):** o servidor passará a devolver o logótipo e a capa só de mercados que aderiram.

## Push (v1.5, 20-09-2026)

O push é **derivado** das notificações criadas no painel (broadcast ou dirigida) e filtrado pelas `notification-preferences`: `offer`→`offers`, `reward`→`rewards`, `news`→`new_features`, `system` sempre; `sounds=false` → push silencioso. `newsletter` é canal de email e não filtra push.

- A API **nunca** devolve tokens; um token vale para um só utilizador de cada vez.
- A mensagem FCM traz o bloco `notification {title, body}` **e** `data {notification_id, type, channel: default|silent}`. No Android, `channel` corresponde aos canais `helplocal_default` (com som) e `helplocal_silent`.
- `GET /notifications` continua a ser a fonte de verdade: o push é só o aviso. O toque abre sempre a lista.
- O mobile regista o token **só depois** de a permissão do SO estar concedida (nunca a pede no arranque), volta a registar em `onTokenRefresh`, e chama `DELETE /me/devices` ao desligar o push e **antes** do `POST /auth/logout`.

## Push com imagem e tipos (v1.6, 23-09-2026)

Os tipos de notificação passam a ser **geridos no painel** (nome, ícone, cor e categoria de preferência). `news` | `offer` | `reward` | `system` continuam a existir com as mesmas keys, mas são só os 4 primeiros.

**`notification`** ganha, **aditivos**:
- `type_info` `{key, name, icon, color, category}` — `key` = o valor de `type`; `name` é o que se mostra na lista.
- `image_url` `string|null` — URL absoluto, HTTPS em produção, proporção 2:1 (recomendado 1024×512); JPG/PNG/WebP até 1 MB ou **GIF animado** até 2 MB. É o que a lista in-app mostra (o GIF anima).
- `image_still_url` `string|null` — sempre uma imagem **parada** ≤ 1 MB: o próprio ficheiro, ou o 1.º fotograma em JPEG (≤ 1024×512) quando `image_url` é GIF.
- `market` `{id, name, logo_url|null}|null` — o estabelecimento da notificação; `name` é o **nome comercial** (`trade_name`), não a razão social.

```json
{ "id": 42, "type": "flash_sale",
  "type_info": { "key": "flash_sale", "name": "Promoção relâmpago", "icon": "clock", "color": "orange", "category": "offers" },
  "title": "Arroz 5 kg a R$ 19,90", "body": "Só hoje.", "image_url": "https://…/storage/notifications/abc.gif",
  "image_still_url": "https://…/storage/notifications/still/abc.jpg",
  "market": { "id": 5, "name": "Zaffari", "logo_url": "https://…/storage/markets/zaffari.png" },
  "created_at": "2026-09-23T10:00:00-03:00" }
```

- **`type` já não é um conjunto fechado.** Os clientes usam `type_info` e tratam `icon`/`color` desconhecidos com um valor por omissão (ícone da marca; `teal`) — uma app antiga nunca pode rebentar com um tipo novo.
- Catálogos **fechados** (mudam só com nova versão do contrato): `icon` ∈ `megaphone|tag|gift|shield|cart|store|star|clock|fuel|trending_down|info|bell`; `color` ∈ `teal|orange|success|warning|danger|info|ink`; `category` ∈ `offers|rewards|new_features|system`.
- **Consentimento por categoria, não por tipo:** o push filtra pela `category` do tipo (`offers`→`offers`, `rewards`→`rewards`, `new_features`→`new_features`, `system` sempre). O ecrã de preferências não muda. Mudar a categoria de um tipo só afecta envios futuros.

**Push (Android): mensagem só `data`**, prioridade alta — **sem** bloco `notification` (substitui o 2.º ponto da v1.5 no Android). A app desenha a notificação. Todos os valores são strings:
- sempre: `notification_id`, `type` (key), `icon`, `color`, `channel` (`default|silent` → `helplocal_default`/`helplocal_silent`), `title`, `body` (truncado a **900 bytes** UTF-8, sem partir caracteres — nunca mais de 1000 caracteres; a lista in-app tem o texto inteiro);
- opcionais, **ausentes** quando não há: `image_url` (**sempre a versão parada** — `image_still_url`; a notificação do Android não anima GIF), `market_name`, `market_logo_url`.

**Push (iOS):** o alerta do sistema vai em `apns.payload.aps.alert {title, body}` (o mesmo `body` truncado), com `mutable-content: 1`, `sound` só quando `channel=default`, e a imagem **original** (GIF incluído) em `apns.fcm_options.image` (pronto para uma Notification Service Extension, onde o iOS anima). O `data` é o mesmo do Android.

Todos os URLs de media que a API e o push servem à app (`image_url`, `image_still_url`, `logo_url`, banners, produtos) têm a raiz `PUBLIC_ASSET_URL` do backend (vazio = `APP_URL`); com túnel, é o URL do túnel.

## Capa do estabelecimento (v1.8, 06-10-2026)

Campo **aditivo** `cover_url` (`string|null`) no **`market` completo** (`GET /markets`, `GET /markets/{id}`) — **não** no market resumido (`offer`, `comparison.totals[].market`, `/markets/nearby`). URL absoluto (raiz `PUBLIC_ASSET_URL` do backend), JPG/PNG/WebP até 1 MB e no máximo 4096 px de lado; `null` quando o estabelecimento não tem capa. A proporção **3:1 é recomendada, não garantida** (1200×400): o painel oferece o recorte mas não o impõe — **a app recorta** a imagem para preencher o topo do perfil.

- Carregada pelo dono do estabelecimento (painel do mercado) ou pelo admin, sem aprovação prévia — como o logótipo.
- O mobile mostra-a no topo do perfil, com o `logo_url` por cima. Sem capa: decisão de produto em aberto (o backend devolve `null`).

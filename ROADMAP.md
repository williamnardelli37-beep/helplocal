# Roadmap — HelpLocal v2

Plano de reconstrução do app HelpLocal sobre a stack nova (Flutter 3.44 / Riverpod 3 / go_router 17). As fases são sequenciais; cada uma termina com `flutter analyze` limpo, testes a passar e PR revisto.

**Domínio do produto:** comparação de preços em mercados locais — o utilizador pesquisa produtos, compara preços entre mercados, monta carrinho por mercado, consulta preços de combustível e localiza mercados no mapa.

---

## ✅ Fase 0 — Bootstrap (concluída)

- [x] Projecto Flutter 3.44.4 criado (`helplocal_app`, org `br.com.helplocal`)
- [x] Dependências actualizadas para as versões mais recentes
- [x] README com guia de ambiente para colaboradores
- [x] Repositório `HelpLocal-com-br/mobile` com `main` publicado

## 🏗️ Fase 1 — Fundações da arquitectura

Objectivo: esqueleto sólido antes de qualquer ecrã.

- [x] Estrutura de pastas *feature-first*:
  ```
  lib/
    core/        # tema, router, http, env, extensões, widgets partilhados
    features/
      auth/  home/  products/  markets/  compare/  cart/  fuel/  map/  profile/
        (cada uma com: data/  domain/  presentation/)
  ```
- [x] Design system definido e implementado — ver `DESIGN_SYSTEM.md` (tokens em `lib/core/theme/`, widgets base em `lib/core/widgets/`, galeria em `DsGalleryScreen`)
- [x] `go_router`: rotas centralizadas (`AppRoutes`), redirect de auth com `refreshListenable`, atalho `/ds` sempre acessível (shell route com bottom nav entra na Fase 3)
- [x] **Internacionalização**: `flutter_localizations` + ARB (`lib/l10n/app_pt.arb`, `app_en.arb`), `gen-l10n` com output em `lib/l10n/generated/` — novos textos entram sempre nos dois ARB, nunca hardcoded
- [x] **Base fictícia de Caxias do Sul** — `test/fixtures/db.json` (gerada por `tool/generate_mock_db.py`, nunca editar à mão). Já **não** é empacotada na app: serve os `Mock*Repository` injectados só em `flutter test` e o seed do backend (`make sync-seed`). Contrato de consumidor: [`docs/consumer-contract.md`](docs/consumer-contract.md)
- [x] Cliente HTTP `dio` (`lib/core/network/`): base URL de `AppConfig`, `AuthInterceptor` (Bearer + refresh único com lock num 401 + logout se o refresh falhar), erros → `ApiException{statusCode, message, code, fieldErrors}` / `NetworkException`. Contrato: [`docs/auth-contract.md`](docs/auth-contract.md)
- [x] **Variáveis de ambiente** via `--dart-define` (`API_BASE_URL` em `lib/core/config/app_config.dart`; vazio ⇒ modo mock). `MAPBOX_TOKEN` fica para quando houver fornecedor de tiles pago — ⚠️ corrige o token MapBox que estava hardcoded na v1
- [ ] Copiar assets da v1 (logo, banners) e gerar splash + ícones — ícone da app **provisório** (Fase 2b); falta o logótipo definitivo do PO e o splash
- [ ] CI GitHub Actions: `analyze` + `test` em cada PR

## 🔐 Fase 2 — Autenticação

Endpoints v1: `/login`, `/user` (registo), `/logout`.

- [x] `AuthRepository` (contrato) + `MockAuthRepository` + sessão persistente em `shared_preferences` (`SessionStorage`)
- [x] `AuthController` (Riverpod 3 `AsyncNotifier`) — restauro de sessão, login, registo, logout
- [x] Ecrãs: Login, Criar Conta (máscaras BR + dropdowns UF/gênero), Recuperar Acesso, **OTP** (6 dígitos) e Nova Senha — todos i18n
- [x] Redirect no router: sem sessão → login; com sessão → home; splash durante restauro
- [x] Testes de arranque (sem sessão → login; com sessão → home)
- [x] `ApiAuthRepository` (Dio) sobre o contrato [`docs/auth-contract.md`](docs/auth-contract.md): login por **email ou telefone** (D2), registo com valores canónicos, refresh rotativo, `/me` no arranque (cache imediata + revalidação em segundo plano), recuperação por OTP com `challenge_id`/`reset_token`, reenvio de verificação de email. `authRepositoryProvider` escolhe API vs mock pelo `API_BASE_URL`. Tokens em `flutter_secure_storage`; banner de email por confirmar na home (D1)
- [x] Testes: fluxo de login (email/telefone/erros), `ApiAuthRepository` com `http_mock_adapter` (body canónico do registo, 422 → `fieldErrors`, 401 → `InvalidCredentialsException`), `AuthInterceptor` (refresh + retry, refresh falhado → sessão expirada → `/login`, 401 em `/auth/login` não faz logout)

## 🛒 Fase 3 — Catálogo e mercados

Endpoints v1: `/products`, `/markets`, `/evaluat_market/`.

- [x] Shell autenticada: `StatefulShellRoute` com bottom nav de 5 separadores (estado preservado por separador); ecrãs futuros com placeholder "Em construção"
- [x] Home: saudação + endereço do utilizador, carousel de banners (`GET /banners`), atalhos Produtos/Combustível e mercados próximos (`GET /markets/nearby`, distância local enquanto o GPS se move)
- [x] Pesquisar real: histórico local, chips de `GET /catalog/categories`, `GET /products` com debounce de 300 ms e "desde R$ X" (`min_price`), scanner simulado por EAN (`?ean=`), badge na tab Compras
- [x] Perfil do mercado/posto (`/mercado/:id`, acessível da home e da comparação): resumo com foto/horários/frescura de preços, Ligar e Como chegar reais (url_launcher), avaliação do utilizador 1–5 persistida, lista de preços do estabelecimento com destaque dos mais baratos
- [x] Estados de loading/erro/vazio: `provider.when` em todos os ecrãs, erro de rede com "Tentar novamente" (`AsyncErrorView`). Skeletons ficam para a Fase 7

## ⚖️ Fase 4 — Comparação e carrinho (core do produto)

Endpoints v1: `/comparemany`, `/add_cart`, `/show_cart`, `/rem_cart`, `/delete_cart`, `/single_cart_state`, `/all_cart_state`.

- [x] Comparador: mercados ordenados pelo total do cabaz seleccionado, destaque do mais barato + "você economiza R$ X" (diferença para o pior)
- [x] Carrinho persistido: checkbox de inclusão na comparação, quantidade, swipe-to-delete (`flutter_slidable` 4), seleccionar tudo, total de itens
- [x] Histórico de comparações persistido (mockup v1) — bottom sheet com as últimas 20
- [x] Carrinho no servidor (`/cart`, E2) com estado optimista: cache local de arranque, reconciliação `GET /cart` (servidor ganha), migração `PUT /cart` no 1.º login, debounce de 300 ms no stepper, rollback + aviso em falha; `selected` fica local. Comparação via `POST /compare` com "você economiza" em centavos
- [x] **Localidades, 1.ª fatia** (`PLANO_LOCALIDADES.md`, antecipado pelo PO a 29-09-2026): "Perto de" na comparação — comparar a partir da origem actual, da morada ou de um ponto escolhido no mapa (pino fixo, `/localizacao`), sem mexer no perfil nem no GPS; o mesmo mapa escolhe a localização em Meus dados. Localidades guardadas, pesquisa por nome, pílula na Início/Locais e endpoints `/places` ficam para as fases seguintes do plano (contrato v1.7)
- [x] Testes dos fluxos de comparação e carrinho (5 testes, incluindo persistência entre "sessões")

## 🗺️ Fase 5 — Mapa e combustível

Endpoints v1: `/fuels`.

- [x] Mapa `flutter_map` 8 no separador Locais: pins de mercados e postos com filtros, atribuição OSM, cartão do estabelecimento seleccionado com Rota e Ver perfil
- [x] Localização do utilizador: endereço registado por omissão + GPS opcional (`geolocator` 14, permissões nos manifests iOS/Android, fallback gracioso se negada). **GPS em tempo real**: stream contínuo com filtro de 10 m, marcador desliza entre leituras (800 ms, easeInOutCubic), câmara segue o utilizador até ele arrastar o mapa, rota OSRM refeita quando se afasta 100 m da origem; toggle no FAB volta ao endereço registado. Sem localização em segundo plano (não é requisito)
- [x] Rota/distância por estrada via **OSRM** (servidor público, grátis, sem chave) — polyline desenhada no mapa + "X km · Y min de carro". Sem trânsito em tempo real (só TomTom/HERE têm tiers grátis com chave — decisão em aberto); navegação com trânsito delega no Google Maps via "Como chegar"
- [x] Menu de ferramentas do mapa (botão que expande com animação escalonada, GPS sempre visível): zoom in/out e recentrar com voo de câmara, pesquisa de mercado/posto por nome, tiles de satélite (Esri World Imagery, grátis, sem chave); trânsito fica "em breve" até haver chave TomTom/HERE
- [x] Ecrã de combustível: chips dos 5 tipos + 7 postos ordenados por preço/L com o mais barato destacado → perfil do posto

## 👤 Fase 6 — Perfil e extras

- [x] Perfil do utilizador (`/perfil`, avatar na home): meus dados **editáveis** (`PATCH /auth/me`, morada com lat/lng pelo GPS) e **alterar senha** (`PUT /auth/password`) — contrato auth v1.1, **idioma pt/en/sistema persistido**, Sobre com versão, sair com confirmação; restantes itens do menu v1 como "em breve"
- [x] Notificações: lista semeada do `db.json` com ícones por tipo, "há X", swipe-to-delete persistido, limpar tudo, badge na bottom nav e ecrã de **permissões** com toggles persistidos
- [x] Banners e notificações na API (E3): lista paginada, apagar/limpar optimistas, preferências no servidor (`/me/notification-preferences`)
- [x] Push (FCM) — Fase 2 do plano Perfil · Push · LGPD: notificações criadas no painel chegam ao Android de quem ligou "Notificações neste dispositivo" (permissão pedida só no toggle; token em `POST/DELETE /me/devices`, contrato v1.5); em primeiro plano mostra notificação local e refresca a lista, o toque abre a lista. iOS compila e mostra "Indisponível" até haver APNs. "Preço baixou" fica adiado (precisa de favoritos)
- [x] Push com imagem e tipos (Fase 2b, contrato v1.6): tipos criados no painel com ícone de um catálogo de 12, cor do DS e categoria de preferência; no Android a app desenha a notificação (push só `data`) com imagem grande, logótipo do mercado e ícone/cor do tipo; a lista mostra o nome do tipo, o logótipo e a imagem. App passa a chamar-se "HelpLocal", com ícone provisório até chegar o definitivo
- [ ] Deep links via go_router (rotas já existem; falta configuração nativa de intent filters/universal links)

## 📐 Layout adaptativo (`PLANO_DS_ADAPTATIVO.md`, antecipado pelo PO a 06-10-2026)

- [x] **M0 — Fundações:** tokens (`app_layout.dart`), primitivas (`lib/core/layout/`: classes de largura, postura, `TwoPane`, `ContentWidth`, largura do painel), texto do sistema limitado a 0,85×–1,3× (A7), Sora/Manrope empacotadas, alchemist + matriz de 15 aparelhos (inclui iPhone 18 Pro/Pro Max e iPhone Duo dobrado e aberto)
- [x] **M1 — Ecrãs estreitos (checkpoint AD1):** nenhum ecrã transborda em nenhum dos 15 aparelhos com texto a 1,3×; botões, cartões de resultado e de produto, OTP, carrinho, filtros e atribuição do mapa corrigidos; goldens dos componentes a 280/350
- [x] **M2 — Rail + reflow:** barra em baixo nos telefones; rail em `medium`/`expanded` (só ícones com tooltip, rótulos ≥ 1200 — A5) com o avatar do perfil no fim; conteúdo centrado (720, grelhas até 1120) medido sem a rail; grelhas de 1/2/3 colunas na Início, Pesquisa e Combustível (cartões nunca < 340); banner com cartão e meio em ecrãs largos. Detalhes continuam em ecrã inteiro (mestre-detalhe no M3/M4)
- [x] **M3 — Mestre-detalhe em Locais (checkpoint AD2):** telefone com o mapa e o cartão do seleccionado; ecrãs largos com lista à esquerda (alinhada à dobra no Fold aberto) e mapa à direita, selecção sincronizada lista↔pin, perfil (`/locais/mercado/:id`) no lugar da lista com o mapa vivo; Flip meio aberto com mapa em cima e lista em baixo (A6); abrir/fechar o dobrável com um perfil aberto não perde a câmara; controlos do mapa empilhados sem constantes de pixel; `context.openMarket`/`openPlacesMarket` para abrir detalhes
- [x] **M4 — Mestre-detalhe nos restantes pares:** Compras→Comparar (a comparação acompanha a selecção do carrinho), Alertas→Permissões e Perfil→Meus dados/Alterar senha, com `MasterDetail` comum (aviso no painel vazio; um só SnackBar com mestre e detalhe à vista); Locais por link selecciona e centra o mercado; scanner no Flex mode do Flip (A6). Pesquisar→Mercado fica para quando a pesquisa mostrar ofertas por mercado
- [x] **M5 — Posturas nos modais:** folhas e diálogos ancorados no painel de onde são abertos (`anchorOf`) e no navegador de topo, para nunca ficarem por cima da dobra; ecrãs de uma coluna (entrada, formulários) à esquerda da dobra num Fold meio aberto (`hingeInsetOf`); meio dobrado, a divisão aceita painéis de 240; lista de Locais leva-se até ao seleccionado mesmo quando está longe (ainda não construído)
- [ ] **M6 — QA em aparelhos e capturas das lojas:** checklist manual em `docs/qa-aparelhos.md` (Fold5, Flip, telefone pequeno, iPhone, iPad) — **por correr nos aparelhos**; capturas das lojas geradas por `tool/store_screenshots_test.dart` em `store/screenshots/` (App Store 6,9" e iPad 13"; Play telefone, tablet 7" e 10"), a refazer com o logótipo e os dados finais; cartão do seleccionado em Locais com os dois botões legíveis em listas estreitas

## 🚀 Fase 7 — Qualidade e lançamento

- [ ] Cobertura de testes nos fluxos críticos (auth, comparação, carrinho)
- [ ] Revisão de acessibilidade e performance (imagens, listas)
- [ ] Ícones/splash finais, versão `2.0.0`, signing Android (keystore) e iOS
- [ ] Publicação interna (Play Console internal track / TestFlight) → produção

---

## Melhorias vs. v1 (decididas)

| Tema | v1 | v2 |
|---|---|---|
| Navegação | `Navigator` imperativo | `go_router` declarativo com guards |
| Estado | Riverpod 2 (`StateNotifier`) | Riverpod 3 (`Notifier`/`AsyncNotifier`) |
| Segredos | Token MapBox no código | `--dart-define` / ficheiro env fora do git |
| Arquitectura | `views/viewModels/services` misto | *Feature-first* com camadas data/domain/presentation |
| CI | inexistente | GitHub Actions (analyze + test) em cada PR |

## Questões em aberto (decidir com a equipa)

- O backend `helpapp.ngstoreapps.com` mantém-se na v2 ou haverá API nova?
- Tiles de mapa em produção: OSM público serve para dev, mas não para volume — escolher fornecedor com tier grátis (MapTiler/Stadia) antes do lançamento (decidido: não usar MapBox pago por agora)
- Trânsito/congestionamento em rotas: OSRM grátis não tem; se for requisito, TomTom ou HERE (tiers grátis com chave, disponíveis no Brasil)
- ~~Push notifications reais (Firebase) entram no âmbito da v2?~~ Sim — Android feito; iOS à espera da conta Apple (APNs)
- O TODO da v1 sobre bloquear sessões em 2 dispositivos é requisito?

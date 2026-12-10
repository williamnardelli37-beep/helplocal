# Design System — HelpLocal v2

Sistema de design do app, sintetizado a partir das referências premium aprovadas (cards suaves, pills, tipografia forte, fundo neutro) e da identidade HelpLocal (teal + laranja, semântica de preços verde/vermelho). Todos os tokens estão implementados em `lib/core/theme/` e os componentes base em `lib/core/widgets/`. O ecrã `DsGalleryScreen` mostra tudo ao vivo (`flutter run`).

## Princípios

1. **O preço é o herói.** Tudo no ecrã existe para o utilizador comparar valores — o preço tem sempre o maior contraste. O mais barato é decidido **pelo valor e não pela posição na lista**: pastilha verde sólida (em empate, todos os empatados). Os restantes ficam em tinta sobre fundo neutro, com a diferença para o mais barato por baixo, a vermelho (`+R$ 0,42`). Não há estado "mais caro": o vermelho diz quanto a mais, não pinta a lista.
2. **Fundo calmo, marca com intenção.** Ao contrário da v1 (teal como fundo dominante), o teal aparece apenas em navegação, selecção e links. O fundo é greige neutro; as superfícies são brancas.
3. **Pills e cantos generosos.** Botões e chips são sempre pill; cartões usam raio 20. Nada de cantos vivos.
4. **Um CTA por ecrã.** O botão de tinta escura (ink) é único por ecrã (ENTRAR, COMPARAR). Acções secundárias usam teal, tonal ou contorno.
5. **Respiro.** Zebra-lists da v1 dão lugar a cartões com 12px de intervalo e margem lateral fixa de 20px.

## Cores (`app_colors.dart`)

| Token | Hex | Uso |
|---|---|---|
| `teal` | `#0B9CA1` | **Só gráficos:** "Help" do logótipo, switch ON, foco de campo, alguns indicadores de espera (os restantes usam o primário). Nunca texto nem fundo de texto branco |
| `tealStrong` | `#0E7C8E` | Fundo do botão de marca (ADICIONAR) com texto branco; `colorScheme.primary` |
| `tealDark` | `#0B6B7D` | Texto e ícones teal: links, texto sobre `tealSoft`, navegação activa, borda do chip seleccionado |
| `tealDeep` | `#084F5D` | Fim dos gradientes teal |
| `tealSoft` | `#DFF3F3` | Indicador da navegação, botões tonais, fundos de destaque |
| `orange` | `#F0965B` | **Só gráficos:** carrinho do logótipo, ilustrações. Nunca texto |
| `orangeStrong` / `orangeDeep` | `#B65A16` / `#7F3A0E` | Fundo laranja com texto branco; gradiente de recompensas |
| `orangeDark` | `#A34F0A` | Texto e ícones sobre `orangeSoft` |
| `orangeSoft` | `#FDEBDD` | Fundos suaves de destaque secundário |
| `ink` | `#15191C` | CTA principal, títulos, chips seleccionados |
| `inkSoft` | `#454E54` | Texto secundário |
| `grey` | `#646C73` | Captions, títulos de secção, placeholders, ícones inactivos, switch desligado |
| `greyLight` | `#A2A9AE` | **Só decorativo** ou desactivado (pontos do carrossel). Nunca texto informativo |
| `outline` | `#E4E4E0` | Bordas subtis de campos e cartões |
| `background` | `#F4F4F1` | Fundo de todos os ecrãs (greige quente) |
| `surface` | `#FFFFFF` | Cartões, campos, bottom nav |
| `priceBest` / `priceBestSoft` | `#0E7A43` / `#E3F4EA` | O mais barato: fundo da pastilha sólida (texto branco), "desde R$", MAIS BARATO; o suave na faixa de poupança |
| `priceHigh` / `priceHighSoft` | `#C42B2F` / `#FCE9E9` | `priceHigh`: a diferença para o mais barato (`+R$ 0,42`), por baixo do preço. `priceHighSoft`: fundo do ícone do tipo de notificação "danger" |
| `warning` / `warningSoft` | `#FFC93C` / `#FFF6DC` | Avisos, estrelas |
| `warningDark` | `#8F5E00` | Texto e ícones sobre `warningSoft` |
| `error` | `#C42B2F` | Erros de formulário e estados destrutivos |

**Cor com intenção.** O laranja é da promoção e da poupança (banner de
ofertas, selo de desconto). Quem não tem cor própria recebe um tom de
`AppTints` (par texto/fundo, ≥ 4,5:1). Há dois tons **de categoria**, com
significado fixo, e quatro **sem significado**, sorteados pelo nome para as
iniciais dos mercados sem logótipo (`AppTints.forName` — nunca devolve uma
cor de categoria nem vizinha de uma: o `indigo` saiu do sorteio por se
confundir com o azul do Combustível). Nunca numa linha de comparação ou de preço — aí a cor
pertence ao preço.

| Tom | Texto / fundo | Uso |
|---|---|---|
| `grocery` | `#0B6B7D` / `#DFF3F3` | Atalho Produtos, mercados em Locais |
| `fuel` | `#3566B2` / `#E3F0FE` | Atalho Combustível, postos em Locais (azul: não é o âmbar dos avisos nem o laranja da promoção) |
| `rose` | `#A3446C` / `#FDE8F0` | Iniciais de mercados |
| `olive` | `#6C6B00` / `#F2F3D9` | Iniciais de mercados |
| `purple` | `#7D54A6` / `#F4ECFE` | Iniciais de mercados |
| `magenta` | `#944D8F` / `#FCE9FA` | Iniciais de mercados |

Gradientes dos banners (`AppGradients`, título branco ≥ 3:1): `promo`
`#E0763A → #C75B1F` · `teal` `#0E7C8E → #084F5D` · `ink` `#15191C → #3D464C`
· `rewards` `#B65A16 → #7F3A0E`.

> **Por decidir pelo PO (revisão de 07-10):** a paleta mais escura do #32
> (e se os teais escuros ficam iguais aos do DS web ou passam a
> equivalentes próprios do mobile) e a Início com atalhos de cor do #35.

**Excepções de contraste registadas** (decisão de 07-10; estão em
`_exceptions` no `test/contrast_test.dart`, que falha se aparecer outra ou
se uma destas piorar):

| Par | Contraste | Porque fica |
|---|---|---|
| Estrelas `warning` sobre branco (cartões e perfil) | 1,54:1 | Decorativas: nos cartões e no perfil a nota vem em texto ao lado (`4,6`), e é ela que o leitor de ecrã lê |
| Estrelas `warning` sobre o fundo, ao avaliar | 1,39:1 | Sem número ao lado: o estado lê-se pela forma (cheia / em contorno; a vazia é `grey`) e cada estrela tem nome ("3 estrelas") |
| Borda de campo `outline` sobre branco | 1,27:1 | O campo identifica-se pelo rótulo e pelo fundo branco sobre o greige; o foco (teal, 3,3:1) e o erro (vermelho) têm contraste próprio |
| Borda de cartão `outline` sobre o fundo | 1,16:1 | Só separa superfícies; nenhuma informação depende dela |

**Contraste (WCAG AA).** Cada cor tem um papel: texto (4,5:1) ou gráfico e
texto grande (3:1). Os pares usados na app estão listados em
`test/contrast_test.dart`, que falha se algum descer do mínimo — ao usar
um par novo, junta-o lá. Os gradientes dos banners vivem em `AppGradients`
(título branco, grande e em negrito).

> O vermelho vivo da v1 deixa de ser cor de CTA — fica reservado à semântica (preço alto, erro, apagar). O swipe-to-delete usa `error`.

## Tipografia (`app_typography.dart`)

**Sora** (display/títulos/preços — geométrica, numerais fortes) + **Manrope** (corpo/labels), via `google_fonts` com os ficheiros **empacotados** em `assets/google_fonts/` (sem download em runtime: `AppFonts.configure()` em `main.dart`). Só os pesos da tabela abaixo estão no bundle — um peso novo exige juntar o `.ttf`.

| Estilo | Fonte | Tamanho/Peso | Uso |
|---|---|---|---|
| `display` | Sora | 30 / 700 | Saudação da home ("Olá, Alisson!") |
| `headline` | Sora | 22 / 700 | Títulos de ecrã (Notificações, Carrinho) |
| `title` | Sora | 17 / 600 | Nome de mercado no perfil, secções |
| `price` / `priceSmall` | Sora | 20 / 800 · 15 / 700 | Valores — sempre numerais tabulares |
| `body` / `bodyStrong` | Manrope | 15 / 500 · 700 | Texto corrente, nomes em listas |
| `caption` | Manrope | 13 / 500 | Distâncias, horários, timestamps |
| `label` | Manrope | 12 / 700 | Secções, chips pequenos, bottom nav |
| `button` | Manrope | 15 / 800 | Texto de botões |

> A fonte "grafiti" dos botões da v1 (ENTRAR, ADICIONAR) é descontinuada — a força passa a vir do peso 800 e da pastilha, não de uma fonte decorativa.

## Espaçamento, raios e sombras (`app_spacing.dart`)

- **Grelha 4pt:** `xs 4 · sm 8 · md 12 · lg 16 · xl 20 · xxl 24 · xxxl 32`; margem de ecrã `20`.
- **Raios:** `sm 12` (badges) · `md 16` (campos, logos) · `lg 20` (cartões) · `xl 28` (hero cards, bottom sheets) · `pill` (botões, chips, pastilhas).
- **Sombras:** `card` (subtil, blur 20) e `floating` (FABs, overlays de mapa). Nunca usar `elevation` do Material.
- **Motion:** 150ms (micro) / 250ms (padrão), `easeOutCubic`.

## Componentes (`lib/core/widgets/`)

| Componente | Ficheiro | Ecrãs do PDF onde se aplica |
|---|---|---|
| `AppButton` (primary/brand/tonal/outline) | `app_button.dart` | ENTRAR, CRIAR CONTA, COMPARAR, ADICIONAR, Gerar checklist |
| `AppTextField` | `app_text_field.dart` | Login, Cadastro, Recuperar acesso |
| `AppSearchBar` (c/ scanner) | `app_text_field.dart` | Pesquisa de produtos, pesquisa de município |
| `PriceTag` / `DiscountBadge` | `price_tag.dart` | Listas de postos/mercados, comparação |
| `QuantityStepper` | `quantity_stepper.dart` | Resultados de produtos, carrinho |
| `ResultCard` | `result_card.dart` | Resultados de comparação (mercados e postos) |
| `ProductTile` / `ProductThumb` | `product_tile.dart` | Resultados de pesquisa de produtos (stepper + ADICIONAR) |
| `CartItemTile` (swipe-to-delete) | `product_tile.dart` | Carrinho — checkbox de comparação, quantidade, apagar |
| `MarketSummaryCard` / `RatingStars` | `market_summary_card.dart` | Perfil do mercado/posto: foto, horários, avaliação, frescura dos preços, Ligar/Como chegar/Partilhar |
| `ScannerFrame` | `scanner_frame.dart` | Leitor de código de barras (moldura + linha de varrimento; câmara real na Fase 3) |
| `MarketMap` / `MarketPin` / `PulsingLocationDot` | `map_preview.dart` | Ecrã Locais — mapa OSM com pins de mercados (verde = mais barato) e localização pulsante |
| Máscaras BR (CPF, telefone, data) | `brasil_fields` + `AppTextField` | Cadastro e login |
| Bottom nav (M3 `NavigationBar` tematizada) | `app_theme.dart` | Início · Locais · Pesquisar · Compras (badge) · Notificações |
| Chips de categoria (`ChoiceChip` tematizado) | `app_theme.dart` | Combustíveis, filtros de produtos |
| Switch tematizado | `app_theme.dart` | Permissões de notificações, "usar localização" |

### Padrões por ecrã (guia rápido)

- **Auth:** fundo `background`, logo no topo, campos `AppTextField`, CTA `primary`; links "Esqueci a senha"/"Criar conta" em `TextButton` no teal de texto (`tealDark`).
- **Home:** saudação em `display`, carousel de banners raio 20 + dots, atalhos Produtos/Combustível em cartões tingidos por inteiro (`AppTints.grocery` teal, `AppTints.fuel` azul) com o ícone num quadrado branco; mercados sem logótipo com a inicial num tom de `AppTints.avatars`.
- **Listas de comparação:** `ResultCard` com `rank: PriceRank.best` no mais barato **pelo valor** (`rankPrices` / `Comparison.ranks`), não no primeiro da lista: borda verde + selo "MAIS BARATO". Os outros levam `priceDelta`.
- **Carrinho:** cartões com checkbox, `QuantityStepper`, swipe-to-delete vermelho (`flutter_slidable`); rodapé fixo com total + `COMPARAR`.
- **Mapa:** controlos flutuantes com sombra `floating`; chips de categoria sobre o mapa; bottom sheet raio `xl` para resultados.
- **Estados vazios:** ícone 64 em `grey`, mensagem `body`, acção `tonal`.

## Layout adaptativo (`app_layout.dart`, `lib/core/layout/`)

Plano completo em `PLANO_DS_ADAPTATIVO.md`. A app decide **só pela largura, orientação e dobradiça** — nunca pelo modelo do aparelho. Espaçamento, tipografia e cores **não** mudam com o ecrã: muda a margem, o número de colunas, a largura máxima e os painéis.

| Classe | Largura | Aparelhos de referência |
|---|---|---|
| `compact` | < 600 | telefones (iPhone 18 Pro 402, 18 Pro Max 440), iPhone Duo dobrado (≈466), Galaxy Z Fold5 por fora (344), Flip aberto |
| `medium` | 600–839 | iPhone Duo aberto (≈626), Galaxy Z Fold5 aberto (690), tablets pequenos em retrato |
| `expanded` | ≥ 840 | iPad, tablets em paisagem, iPhone Duo aberto em paisagem (≈890) |
| flag `narrow` | < 340 | Fold por fora nos modelos estreitos, Split View 1/3 do iPad |

**Tokens:** `AppBreakpoints` (600 · 840 · narrow 340 · rail com rótulos ≥ 1200), `AppLayout` (conteúdo máx. 720, auth máx. 480, painel mín. 360, detalhe 58 %, rail 80/220, margem 20/24/32 por classe, 1/2/3 colunas).

**Decisões do PO (06-10-2026):**
- **A5:** rail só com ícones e tooltip; com rótulos a partir de 1200 dp.
- **A6:** Flex mode do Flip (dobra horizontal) só em Locais e Scanner; nos outros ecrãs só se garante que nada fica em cima da dobra.
- **A7:** tamanho de texto do sistema limitado a **0,85×–1,3×** (`clampTextScale` no `MaterialApp.builder`).

**Primitivas:**
- `widthClassFor` / `context.widthClass` / `context.isNarrow` — tamanho da **janela**.
- `paneWidthOf(context)` — largura do **painel** onde o widget está (o `TwoPane` publica-a; sem painéis é a janela). Usar em componentes que mudam de forma (avatar do `ResultCard` sai abaixo de 360; ADICIONAR desce para baixo do stepper abaixo de 380). Funciona dentro de medições intrínsecas, ao contrário do `LayoutBuilder`.
- `postureOf(context)` — plano, Fold meio aberto (dobra vertical) ou Flip meio aberto (dobra horizontal), a partir de `displayFeatures`.
- `TwoPane` / `TwoPane.vertical` — divide exactamente na dobra (deixa a dobradiça vazia) ou a 42/58; abaixo de 360 por painel mostra só um.
- `contentPadding(context)` / `ContentWidth` — margem da classe e conteúdo centrado até 720.
- `FieldPair` — dois campos em proporção; empilha abaixo de 300.
- `cardWidthOf(context)` — largura de um cartão: a da célula da grelha (`GridRow` publica-a) ou a do painel menos as margens. É o que o `ResultCard` (avatar só ≥ 320) e o `ProductTile` (ADICIONAR por baixo < 340) consultam.
- `GridRow` + `gridColumnsFor` + `gridRowCount` — grelhas dentro de `ListView.builder` (continua preguiçoso: um item é uma linha); colunas da classe (1/2/3) sem nunca deixar um cartão abaixo de 340.
- **Mestre-detalhe (M3, Locais):** o `PlacesScreen` vive num `ShellRoute` (é sempre o mesmo, o mapa tem `GlobalKey`) e recebe o perfil da rota `/locais/mercado/:id`: por cima do mapa num telefone, no lugar da lista em ecrãs largos, por baixo do mapa no Flex mode. O `TwoPane` mede a sua posição real no ecrã para alinhar a divisão com a dobra.
- **`MasterDetail` (M4):** Compras→Comparar, Alertas→Permissões e Perfil→sub-páginas usam o mesmo componente num `ShellRoute`: telefone com o detalhe por cima do mestre; ecrã largo com `TwoPane` e `DetailPlaceholder` quando não há detalhe. Tem um `Scaffold` anfitrião para os SnackBars aparecerem uma só vez.
- **Dobra (M5):** `showModalBottomSheet`/`showDialog` levam sempre `anchorPoint: anchorOf(context)` (o painel de onde se abre) e, nas folhas, `useRootNavigator: true` — o Flutter calcula as metades na janela inteira. `contentPadding`/`ContentWidth`/`AuthScaffold` deixam a coluna à esquerda da dobra quando o aparelho está meio aberto (`hingeInsetOf`); aberto e plano, o ecrã é contínuo e a coluna pode passar por cima. Meio dobrado, o `TwoPane` aceita painéis de 240.
- **Abrir detalhes:** sempre por `context.openMarket(id)` / `context.openPlacesMarket(id)` (`navigation_ext.dart`), nunca `context.push('/…')` espalhado.
- **Navegação (M2):** `compact` → `NavigationBar` em baixo; `medium`/`expanded` → `NavigationRail` à esquerda, só ícones com tooltip até 1200 dp e com rótulos a partir daí (A5); o avatar do perfil passa para o fim da rail (e sai do cabeçalho da Início). O conteúdo à direita da rail mede-se sem ela (`PaneWidth`).
- **Abrir detalhes:** sempre por `context.openDetail(path)` (`navigation_ext.dart`), nunca por `push` directo: há um só detalhe por mestre — o mesmo caminho não faz nada e outro detalhe substitui o aberto. Os detalhes são rotas filhas do seu mestre, para um link directo ter o mestre por baixo.

**Regras:**
1. Nada de `SizedBox(width: N)` em `Row` com texto: `Expanded`/`Flexible`, `Wrap` para metadados (distância, avaliação, selos) e `FieldPair` em formulários.
2. Texto que pode crescer tem `maxLines` + `ellipsis` (nomes de mercado: 2 linhas).
3. Botões: o rótulo encolhe (`FittedBox`) em vez de transbordar; dentro de cartões usar `AppButton(dense: true)`.
4. A marca (`BrandLogo`) não segue o tamanho de texto do sistema e encolhe se não couber.
5. Overlays do mapa relativos ao painel, nunca por constantes de pixel.
6. Todo o ecrã novo passa no `test/no_overflow_test.dart`.

**Testes:** `test/devices.dart` (15 ecrãs: telefone de referência, iPhone 18 Pro e Pro Max, iPhone Duo dobrado, aberto e aberto em paisagem, Galaxy Z Fold5 por fora e por dentro, Fold estreito, Fold aberto, Flip, telefone em paisagem, iPad 11" retrato e paisagem, Split View 1/3). `test/no_overflow_test.dart` percorre todos os ecrãs em cada um, com texto a 1,3×. `test/ds_narrow_goldens_test.dart` guarda os componentes a 280 e 350 de largura (alchemist).

## O que NÃO fazer

- ❌ Teal como fundo de ecrã inteiro (v1) — só `background` greige.
- ❌ Vermelho em CTAs — vermelho é semântico.
- ❌ Fontes decorativas em botões.
- ❌ Listas zebradas cinzentas — usar cartões espaçados.
- ❌ Cores hardcoded em widgets — importar sempre `AppColors`/`AppTypography`.

## Pendente (fases seguintes)

- Dark mode (tokens já isolados; definir paleta escura na Fase 6/7).
- Layout adaptativo M6: QA em aparelhos e capturas das lojas (`PLANO_DS_ADAPTATIVO.md`).
- Novo tratamento do logo sobre fundo claro (o actual `sem_fundo.png` foi desenhado para fundo teal).
- Ilustrações/empty states próprios.

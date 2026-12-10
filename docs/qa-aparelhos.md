# QA em aparelhos — layout adaptativo (M6)

Os testes automáticos cobrem 15 tamanhos de ecrã (`test/devices.dart`), mas
não cobrem o que só um aparelho real mostra: a dobra física, a rotação, o
teclado, o desempenho do mapa e o texto do sistema. Esta lista é para correr
à mão antes de cada lançamento que mexa no layout.

Marcar cada linha com ✅ / ❌ e, em caso de falha, anexar captura e o passo.

## Aparelhos

| Aparelho | Onde | Cobre |
|---|---|---|
| Galaxy Z Fold5 (SM-F946B) | aparelho do PO | ecrã de fora estreito, aberto, meio dobrado |
| Galaxy Z Flip | Samsung Remote Test Lab | Flex mode (dobra horizontal) |
| Telefone Android pequeno (≤ 360 dp) | Remote Test Lab ou emulador | ecrãs estreitos |
| iPhone recente (Pro e Pro Max) | simulador | telefones grandes, Dynamic Island |
| iPad 11" e 13" | simulador | rail, mestre-detalhe, Split View |

Instalar: `flutter run --release --dart-define=API_BASE_URL=<url da API>`.

## 1. Em todos os aparelhos

- [ ] Entrar, registar e recuperar senha: nada cortado, o teclado não tapa o campo activo nem o botão.
- [ ] Início, Locais, Pesquisar, Compras, Notificações e Perfil abrem sem faixas amarelas/pretas de transbordo.
- [ ] Rodar o aparelho em cada separador: o conteúdo reorganiza-se e não se perde o que estava escrito ou seleccionado.
- [ ] Tamanho do texto do sistema no máximo: o texto cresce até 1,3× e nada transborda; no mínimo, continua legível.
- [ ] Modo escuro do sistema: a app mantém o tema claro sem texto ilegível.
- [ ] Notificação push com a app aberta, em segundo plano e fechada; tocar abre o ecrã certo.

## 2. Telefones (largura < 600 dp)

- [ ] Barra de navegação em baixo, com os contadores de Compras e Notificações.
- [ ] Locais: mapa em ecrã inteiro; tocar num pin mostra o cartão com **Rota** e **Ver perfil**.
- [ ] Locais: aproximar e afastar até ao limite — o mapa pára, não fica em branco nem dá erro.
- [ ] Ver perfil abre por cima do mapa; voltar devolve o mapa na mesma posição.
- [ ] Comparação: mudar "Perto de" (localização actual, morada, escolher no mapa) refaz a lista.

## 3. Galaxy Z Fold5

**Fechado (ecrã de fora, 344 dp):**
- [ ] Cartões de produto e de resultado legíveis: nome em duas linhas, preço inteiro.
- [ ] Botões com o rótulo completo (sem reticências).

**Aberto e plano:**
- [ ] Rail à esquerda em vez da barra em baixo.
- [ ] Locais: lista à esquerda da dobra, mapa à direita; nada importante em cima da dobra.
- [ ] Tocar num item da lista leva o mapa ao pin; tocar num pin leva a lista até ao item.
- [ ] Ver perfil abre no lugar da lista e o mapa continua vivo ao lado.
- [ ] Compras → Comparar, Notificações → Permissões e Perfil → Meus dados lado a lado.
- [ ] Folhas e diálogos (pesquisa do mapa, "Perto de", avaliar) abrem numa das metades, nunca em cima da dobra.

**Abrir e fechar a meio de uma tarefa:**
- [ ] Com um perfil de mercado aberto: abrir e fechar não perde o perfil nem a posição do mapa.
- [ ] A meio de um formulário (Meus dados): o texto escrito mantém-se.
- [ ] Com uma rota desenhada: a rota mantém-se.

**Meio dobrado (em L):**
- [ ] O conteúdo divide-se na dobra; ecrãs de uma coluna ficam numa das metades.

## 4. Galaxy Z Flip (Flex mode)

- [ ] Locais meio aberto: mapa em cima, lista em baixo.
- [ ] Scanner meio aberto: câmara em cima, controlos em baixo.
- [ ] Os restantes ecrãs não ficam com conteúdo em cima da dobra.

## 5. iPad

- [ ] Retrato e paisagem: rail; rótulos na rail só em ecrãs muito largos (≥ 1200 dp).
- [ ] Início, Pesquisa e Combustível em grelha de 2 ou 3 colunas, centrada.
- [ ] Split View 1/2 e 1/3: a app passa para o layout de telefone sem transbordo.
- [ ] Slide Over: igual ao telefone estreito.
- [ ] Teclado físico: Tab percorre os campos pela ordem certa.

## 6. Desempenho

- [ ] Arrastar e fazer zoom no mapa com todos os pins: fluido (sem saltos visíveis).
- [ ] Listas longas (pesquisa, preços de um mercado) rolam sem engasgar.
- [ ] Abrir e fechar o Fold várias vezes seguidas: sem bloqueios nem ecrã em branco.

## Capturas para as lojas

Geradas a partir do app com os dados de teste e o mapa real:

```
flutter test tool/store_screenshots_test.dart --update-goldens
```

Saem em `store/screenshots/<loja>/` (App Store: iPhone 6,9" e iPad 13";
Google Play: telefone, tablet de 7" e de 10"), seis ecrãs por loja. Precisa
de rede.

> **NÃO CARREGAR ESTAS IMAGENS NAS LOJAS.** São um ensaio de layout: usam
> os dados de teste, que têm **marcas reais** (Zaffari, Carrefour, Shell,
> Coca-Cola…) com **preços, telefones e selos de "mais barato"
> inventados**. Publicá-las seria uma comparação falsa de preços entre
> retalhistas reais. As capturas definitivas fazem-se com marcas fictícias
> ou com dados e autorização reais, e passam por revisão antes de subir.

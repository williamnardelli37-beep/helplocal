# HelpLocal — busca de produtos em múltiplos supermercados

## Alterações
- A busca deixou de chamar exclusivamente o endpoint Zaffari.
- Adicionados adaptadores VTEX isolados e habilitados no proxy para Zaffari, e-commerce Andreazza e storefront Carrefour.
- Os resultados são reunidos em uma lista, mantendo loja de origem, preço, imagem e link de produto quando fornecidos pelo catálogo.
- Uma falha de um supermercado não interrompe a busca nas outras redes.
- O perfil da conta continua sendo a origem da cidade usada para habilitar a busca desta versão (Caxias do Sul).
- Stok Center foi incluído no cadastro de provedores, mas fica explicitamente indisponível para produtos até que se valide uma fonte oficial pública de catálogo. Nenhum produto ou preço é inventado.
- Imagens e links são aceitos apenas em hosts permitidos por supermercado; links de produto precisam apontar para o host oficial correspondente.

## Testes executados
- `node --test tool/zaffari_proxy.test.js`: 8 testes aprovados.
- `node --check tool/zaffari_proxy.js`: aprovado.
- `node --check tool/zaffari_proxy.test.js`: aprovado.
- `bash -n run_app.sh`: aprovado.
- Teste de integridade do ZIP: executado após empacotamento.

## Limitações de validação
- Os testes do proxy usam respostas simuladas para testar roteamento, allowlist de domínio, CORS, validação e isolamento de falhas. Não representam confirmação de preço/estoque em tempo real nos servidores dos supermercados.
- Este ambiente não tem Flutter nem Dart instalados; portanto `flutter analyze`, `flutter test` e builds Android/iOS/Web não puderam ser executados aqui.
- O acesso de rede externo está indisponível neste ambiente; a disponibilidade atual dos endpoints de catálogo não pôde ser testada ao vivo.
- O catálogo do Stok Center não foi ativado porque não foi possível validar uma API/feed público oficial de produtos e preços.
- Carrefour e Andreazza podem exigir CEP, seleção de loja ou região de entrega no próprio e-commerce. O app apresenta apenas os dados efetivamente retornados pelos endpoints; preço e disponibilidade devem ser confirmados para o CEP do usuário.

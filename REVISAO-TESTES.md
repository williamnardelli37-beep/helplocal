# Revisão técnica — HelpLocal multi-mercados

## Alterações
- Proxy agora consulta em paralelo os catálogos VTEX públicos configurados para Zaffari, Andreazza e Carrefour.
- Andreazza aponta para `ecommerce.superandreazza.com.br`; Carrefour aponta para `newsitefood.cloud.carrefour.com.br`; cada upstream permanece limitado a HTTPS e ao host allowlisted.
- Stok Center permanece desabilitado: o app público encontrado documenta ofertas, lista e localização, mas não foi localizada API pública de busca geral de produtos/preços.
- O cliente Flutter pesquisa os três provedores habilitados e isola falhas individuais.
- Endpoint `/health` informa provedores habilitados e indisponíveis.
- README atualizado para remover instruções contraditórias.

## Verificações executadas nesta revisão
- `node --check tool/zaffari_proxy.js` — aprovado.
- `node --check tool/zaffari_proxy.test.js` — aprovado.
- `node --test tool/zaffari_proxy.test.js` — 8 testes aprovados.
- `bash -n run_app.sh` — aprovado.
- ZIP validado com `unzip -t` — aprovado.

## Limitações não ocultadas
- O ambiente não tem Flutter nem Dart instalados; não foi possível executar `flutter analyze`, `flutter test` ou `flutter build web`.
- A rede do ambiente de revisão não permite resolver os domínios externos, portanto não foi possível fazer teste HTTP real contra os catálogos. Os testes automatizados simulam os upstreams e validam o proxy, não a disponibilidade dos sites.
- O site Andreazza informa que é necessário informar CEP para determinar região/loja e que preços do e-commerce podem diferir da loja física. A comparação deve identificar esses valores como preços online, não como preço garantido em loja física.
- Carrefour está configurado pelo domínio do storefront encontrado na pesquisa; ainda precisa de teste de execução no Mac/rede do usuário.

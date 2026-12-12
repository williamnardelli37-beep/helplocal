# HelpLocal — correção da lista e localização

## O que foi alterado

- Produtos encontrados em catálogos externos agora entram na lista local com IDs determinísticos; esses IDs não são enviados como se fossem IDs do catálogo HelpLocal.
- A lista mantém itens externos ao reiniciar e durante a sincronização com a API.
- Produtos de mercados cadastrados no HelpLocal são pesquisados também nos preços das unidades próximas (raio de 15 km), usando a localização do aparelho e os IDs reais do catálogo.
- A busca mostra a origem/mercado e o preço na lista.
- O botão de adicionar não abre mais o site da loja; os cartões de produto não têm ação de abrir oferta.
- Produtos sem preço confirmado também podem ser guardados na lista.
- A remoção tem botão visível e gesto de deslizar. Itens externos são removidos apenas do armazenamento local; itens da API usam tombstones para impedir que uma falha de rede ou resposta antiga os faça reaparecer.
- Se a API falhar ao adicionar um produto válido, ele continua salvo localmente e fica fora da comparação até sincronizar por uma origem válida.
- A busca de lojas tenta primeiro o diretório de mercados do HelpLocal e usa OpenStreetMap como alternativa.
- A tela de pesquisa solicita permissão de localização ao entrar, oferece um botão para tentar novamente e usa GPS para buscar mercados próximos. A permissão ainda depende da confirmação do usuário no Android/iOS/navegador.
- O serviço de GPS trata `unableToDetermine` como acesso negado, em vez de assumir permissão concedida.

## Testes e verificações

- `bash -n run_app.sh`: aprovado.
- `node --check tool/zaffari_proxy.js`: aprovado.
- `node --test tool/zaffari_proxy.test.js`: 8 testes aprovados.
- Balanceamento de delimitadores dos arquivos Dart alterados: aprovado.
- `flutter analyze` e `flutter test`: não executados porque o ambiente de edição não tem Flutter/Dart instalados.

## Observação sobre disponibilidade

Mercados e preços físicos só aparecem se estiverem cadastrados no backend HelpLocal. Quando não houver cadastro, o app mostra os mercados mapeados no OpenStreetMap, mas não inventa preço nem disponibilidade de produto nessa unidade.

# IA local leve — HelpLocal

- Removido o servidor de pesquisa em Python e a inicialização via Ollama.
- A interpretação da consulta agora roda em Dart/Flutter com `llamadart` e `llama.cpp`.
- Modelo: SmolLM2-135M-Instruct Q4_K_M em GGUF (aprox. 105 MB), baixado sob demanda do Hugging Face e mantido no cache do runtime.
- Execução conservadora: CPU, 1 thread, contexto de 512 tokens, uma sequência; descarregamento após 90 segundos sem uso.
- O modelo classifica a intenção (produto/local) e normaliza o texto. Ele não cria dados comerciais.
- Pesquisa de produtos: somente catálogos oficiais de redes com lojas na cidade cadastrada no perfil. Nesta versão, a busca possui adaptadores para os catálogos online Zaffari, Andreazza e Carrefour em Caxias do Sul. O Stok Center está listado como provedor, mas não retorna produtos enquanto não houver fonte oficial pública de catálogo validada. Não consulta Mercado Livre, Open Food Facts ou marketplaces. O preço é identificado como preço online, pois pode divergir da loja física.
- O runtime Web do `llamadart` é experimental; `run_app.sh` executa `dart run llamadart:web_setup` para instalar os assets WASM/WebGPU locais.
- O primeiro uso exige internet para baixar o GGUF. A inferência subsequente é local; as pesquisas de produtos e lojas continuam exigindo internet.
- O contexto reduzido e o modelo quantizado diminuem a memória, mas RAM inferior a 1 GB não foi medida nem garantida neste ambiente.

## Iniciar no macOS

```bash
./run_app.sh
```

## Política de fontes locais (dezembro/2026)

- A cidade usada na busca vem do endereço cadastrado no perfil da conta.
- A pesquisa de produtos não consulta marketplaces, agregadores desconhecidos nem catálogos globais sem vínculo com lojas locais.
- O código reconhece os provedores Zaffari, Andreazza, Carrefour e Stok Center, mas nesta versão o proxy habilita somente o catálogo do Zaffari. Andreazza, Carrefour e Stok Center permanecem indisponíveis até validação dos endpoints oficiais. O app não deve inventar produtos, imagens ou preços; disponibilidade de entrega/estoque depende da região/CEP e deve ser confirmada no varejista.
- Imagens e links são aceitos apenas dos domínios correspondentes ao varejista/VTEX; links de produto precisam permanecer no host oficial da loja.
- Os preços são os publicados nos catálogos online e podem divergir da loja física; a disponibilidade depende de CEP, loja e estoque e deve ser confirmada no varejista.
- Para outras cidades e redes, a busca retorna sem resultados até que exista uma integração oficial validada. Não há fallback para Mercado Livre ou Open Food Facts.

## Política de fontes locais (dezembro/2026)

- A cidade usada na busca vem do endereço cadastrado no perfil da conta.
- A pesquisa de produtos não consulta marketplaces, agregadores desconhecidos nem catálogos globais sem vínculo com lojas locais.
- Catálogos consultados para Caxias do Sul: Zaffari, Andreazza e Carrefour, via endpoints públicos de catálogo configurados e isolados por provedor. Stok Center está cadastrado como provedor indisponível até validação de catálogo oficial. A pesquisa não usa marketplaces nem fontes genéricas.
- Imagens e links são aceitos apenas dos domínios correspondentes ao varejista/VTEX; links de produto precisam permanecer no host oficial da loja.
- Os preços são os publicados nos catálogos online e podem divergir da loja física; a disponibilidade depende de CEP, loja e estoque e deve ser confirmada no varejista.
- Para outras cidades e redes, a busca retorna sem resultados até que exista uma integração oficial validada. Não há fallback para Mercado Livre ou Open Food Facts.


### Flutter Web / Chrome

Ao executar com `./run_app.sh`, o script inicia `tool/zaffari_proxy.js` em uma porta local e passa `ZAFFARI_PROXY_URL` ao Flutter. O proxy encaminha cada consulta ao catálogo do provedor selecionado e adiciona os cabeçalhos CORS necessários para o Chrome. É necessário ter Node.js 18+ instalado. Não abra o app com `flutter run` diretamente se quiser testar a busca web, pois nesse caso o proxy não será iniciado.

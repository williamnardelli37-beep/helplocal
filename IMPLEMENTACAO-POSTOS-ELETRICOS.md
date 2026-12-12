# HelpLocal — postos e carregadores elétricos

## O que foi implementado

- A tela Combustível agora tem dois modos: **Preços de combustíveis** e **Postos e elétricos próximos**.
- O modo de proximidade reutiliza o classificador local leve `LocalSearchAi` e o cliente de busca geográfica já existente.
- A descoberta de postos usa OpenStreetMap/Overpass (`amenity=fuel`).
- A descoberta de recarga usa OpenStreetMap/Overpass (`amenity=charging_station`).
- Os resultados são consultados em um raio de 5 km da localização/endereço selecionado, com ordenação por distância.
- O cartão abre um perfil resumido com endereço, telefone e horário quando esses dados estão cadastrados na fonte. O perfil oferece ligação e rota no Google Maps.
- A aba de preços mantém a API existente `/fuels/types` e `/fuels`, incluindo gasolina comum, gasolina aditivada, diesel e GNV (além de etanol se a API o fornecer).

## Integridade dos dados

OpenStreetMap fornece localização e metadados de estabelecimentos, não preços confiáveis de combustível nem disponibilidade em tempo real de carregadores. Por isso:

- Nenhum preço é inventado a partir do mapa.
- Os preços continuam vindo exclusivamente da API HelpLocal `/fuels`.
- Um posto encontrado no mapa pode não possuir preço cadastrado na API; nesse caso, o perfil informa para consultar a lista de preços verificados.
- Conectores, potência, tarifa e disponibilidade de carregadores só podem ser exibidos quando a fonte geográfica os tiver cadastrado; não são presumidos.

## Testes

Foi adicionado `test/fuel_discovery_test.dart` cobrindo a classificação de consultas para postos e carregadores, os filtros OSM e o mapeamento dos dados de perfil (coordenadas, telefone e horário).

Neste ambiente não há Flutter/Dart instalado, portanto os testes Flutter e a compilação não puderam ser executados aqui. Os 8 testes existentes do proxy Node foram executados e passaram. A integridade do ZIP também foi verificada.

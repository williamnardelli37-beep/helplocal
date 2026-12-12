# Assistente de compras HelpLocal

A aba Compras/Carrinho e a tela Comparação usam o mesmo painel visual e o
mesmo serviço `ShoppingAdvisor`.

## Critérios da recomendação

1. Só entram na disputa mercados com todos os produtos selecionados.
2. O menor total da cesta completa é o critério principal.
3. A distância da origem escolhida é usada como desempate quando os totais
   são iguais.
4. Mercados com itens faltando são exibidos na comparação, mas não são
   recomendados como se tivessem uma cesta equivalente.
5. Se nenhuma cesta estiver completa, a IA não inventa um vencedor e orienta
   o usuário a revisar os itens faltantes.

O botão da recomendação abre o perfil do estabelecimento dentro do HelpLocal.
O perfil permite consultar os produtos e adicioná-los ao carrinho do app. A
versão atual não processa pagamento nem cria pedido; isso exige um contrato de
checkout/pedidos no backend.

## Testes

`test/shopping_advisor_test.dart` cobre menor preço, desempate por distância e
situação sem cesta completa.

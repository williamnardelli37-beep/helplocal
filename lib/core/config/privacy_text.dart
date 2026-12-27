/// Mesmo conteúdo de `web/privacidade.html`. Rascunho: revisar com um advogado.
const privacyText = '''
Quem é responsável: Loop Web, Caxias do Sul (RS).
Contato: williamnardelli37@gmail.com

Que dados usamos:
• Conta: nome e e-mail (Firebase Authentication, do Google). A senha é tratada pelo Google; o HelpLocal não a recebe no banco de dados.
• Notas de compras: ficam no aparelho e no Firestore (São Paulo), ligadas à sua conta.
• Localização: usada, se você permitir, para achar locais próximos. É enviada a serviços de mapas (OpenStreetMap, Overpass, OSRM e Esri) e, ao pedir uma rota, ao Google Maps.
• Buscas de produtos: o texto pesquisado é enviado aos sites dos mercados consultados.
• Site: com o seu consentimento, usamos o Google Tag Manager para medir o uso. Sem consentimento, ele não é carregado.

Para que usamos: fazer o app funcionar, proteger as contas e, com consentimento, medir o uso. Não vendemos seus dados.

Seus direitos (LGPD): acessar, corrigir e excluir seus dados, e retirar o consentimento. Em Perfil > Excluir minha conta, a conta e as notas são apagadas. Para outros pedidos, escreva para o contato acima.
''';

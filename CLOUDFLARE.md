# Publicar no Cloudflare (gratuito, sem cartão)

1. Crie a conta em https://dash.cloudflare.com/sign-up e confirme o e-mail.
2. No terminal, na pasta do projeto: `./publicar-cloudflare.sh`
   (precisa de Flutter e Node 22). Autorize no navegador quando abrir.
3. No fim aparece o link, como `https://helplocal.SEU-NOME.workers.dev`.
4. No Firebase: Authentication > Configurações > Domínios autorizados,
   adicione esse endereço. Sem isso o login não funciona.

O site e a busca de produtos ficam no Cloudflare; login e notas continuam no Firebase.
A IA do Gemini e os combustíveis em tempo real continuam dependendo do Firebase (Blaze).

## Rodar no seu computador com o servidor virtual

- `./rodar.sh`: o app abre em http://127.0.0.1:8080 e o servidor do Cloudflare é
  simulado no seu computador. Não precisa de conta.
- `./rodar.sh https://helplocal.SEU-NOME.workers.dev`: usa o servidor já publicado.
  Publique de novo antes, se a publicação for anterior a este script.

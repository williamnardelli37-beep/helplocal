# HelpLocal no Firebase

| Parte | Onde fica |
|---|---|
| Login (Google e e-mail) | Firebase Auth |
| Notas (direto do app, plano gratuito) e preços de combustível (pela função) | Firestore |
| API, catálogos dos mercados e IA | Cloud Function `api` (São Paulo) |
| App web | Firebase Hosting |
| Chave da IA | Segredo no servidor, nunca no app |

Mercados, produtos, carrinho e notificações ainda usam dados de demonstração.

## Qual IA responde
- Agora: a nossa (SmolLM2, no aparelho). Sem custo.
- Para o Gemini assumir: `"AI_PROVIDER": "gemini"` no `firebase_config.json`,
  grave a chave em `GEMINI_API_KEY` e rode `./deploy.sh`.
- Enquanto não usar Gemini nem o PC, grave a palavra `pendente` nos segredos
  `GEMINI_API_KEY` e `AI_PC_TOKEN` (o deploy exige que existam).

O login funciona no plano gratuito. O plano Blaze só é preciso para publicar a função.

## Uma vez só, no console (console.firebase.google.com, projeto help-local-947c9)
1. Mude para o plano **Blaze** (pago por uso, pede cartão). Funções só rodam nele.
   Em seguida crie um **alerta de orçamento** no Google Cloud (Faturamento > Orçamentos).
2. Authentication > Método de login: ative **Google** e **E-mail/senha**.
3. Firestore Database > Criar banco: modo produção, região **southamerica-east1**.
4. Crie uma chave do Gemini em https://aistudio.google.com/apikey no mesmo projeto.

## No Mac
    npm install -g firebase-tools
    firebase login
    python3 run_app.py            # opção 4: cole o firebaseConfig
    firebase functions:secrets:set GEMINI_API_KEY     # cole a chave quando pedir
    firebase functions:secrets:set ADMIN_TOKEN        # invente uma senha longa
    firebase functions:secrets:set AI_PC_TOKEN       # senha do PC (veja abaixo)
    ./deploy.sh

Ao final o terminal mostra o endereço do site e da API.

## Testar
    curl https://southamerica-east1-help-local-947c9.cloudfunctions.net/api/health

## Cadastrar um preço
    curl -X POST https://southamerica-east1-help-local-947c9.cloudfunctions.net/api/fuels/price \
      -H "Authorization: Bearer SUA_SENHA" -H "Content-Type: application/json" \
      -d '{"market_id":101,"type":"gasolina_comum","price":5.99}'

## Rodar no computador
`python3 run_app.py` continua usando o banco local. Para usar a IA e as notas da
nuvem nesse modo, coloque o endereço da API em `HELPLOCAL_API_URL` no
`firebase_config.json` e entre com sua conta.

## IA no seu PC
No PC (precisa de Python e do Ollama):

    python3 pc/ai_server.py

Em outro terminal do mesmo PC, com o cloudflared instalado:

    cloudflared tunnel --url http://127.0.0.1:8790

No Mac, grave a senha (conteúdo de `pc/token.txt` do PC) e o endereço do túnel:

    firebase functions:secrets:set AI_PC_TOKEN
    echo "AI_PC_URL=https://ENDERECO.trycloudflare.com" >> functions/.env
    ./deploy.sh

- O endereço `trycloudflare.com` muda a cada reinício e serve só para testes.
  Para uso fixo, crie um túnel nomeado com um domínio seu.
- Sem PC ainda? Grave qualquer senha longa em `AI_PC_TOKEN` e não defina `AI_PC_URL`.
- O PC responde a classificação da busca. A opinião sobre onde comprar continua no
  Gemini; `AI_PC_ADVICE=sim` em `functions/.env` manda para o PC (use só com um modelo maior).
- Trocar de modelo: `AI_MODEL=gemma3:1b python3 pc/ai_server.py`.

## Limites
- IA: só para quem está logado, 100 pedidos por dia por usuário, até 3 instâncias.
- A rota dos catálogos é pública. Algum mercado pode recusar acessos vindos da nuvem.

Segurança e privacidade: veja [SEGURANCA.md](SEGURANCA.md).

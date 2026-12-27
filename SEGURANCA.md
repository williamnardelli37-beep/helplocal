# Segurança do HelpLocal

## Já no código
- Cadastro só com nome, e-mail e senha; e-mail de confirmação.
- Perfil > Excluir minha conta (apaga notas e conta).
- Google Tag Manager só depois do consentimento; `web/privacidade.html`.
- Firestore: cada usuário só acessa as próprias notas.

## App Check (falta a chave, feito por você)
1. No Google Cloud (mesmo projeto), crie uma chave **reCAPTCHA Enterprise** do tipo site,
   com os domínios `help-local-947c9.web.app`, `localhost` e `127.0.0.1`.
2. Console do Firebase > App Check > HelpLocal Web > reCAPTCHA Enterprise: registre a chave.
3. Coloque a chave em `RECAPTCHA_SITE_KEY` no `firebase_config.json`.
4. Só ative **Aplicar** (enforce) depois que as métricas mostrarem pedidos verificados.
   Para Android e iPhone, registre cada app antes de aplicar.

## Antes de lançar
- Revisar a política de privacidade com um advogado.
- Verificação em duas etapas na conta Google do projeto.
- Tirar `localhost` e `127.0.0.1` dos domínios autorizados.
- O contador de uso da IA (`users/{id}/data/ai`, só data e número) não é apagado junto com a conta.

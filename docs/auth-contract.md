# Contrato de API — Auth (v1.1)

> **Lei para o backend e para o mobile.** Esta é a cópia do mobile; a canónica vive no backend em `docs/api/auth.md`. **Qualquer alteração passa por PR nos dois repositórios no mesmo dia.**

> **Nota (16-09-2026, decisão F1):** os logins de merchant e admin **não** existem na API. Merchants e admins entram pelos painéis Filament (`/merchant`, `/admin`) com sessão web; `POST /auth/login` continua a devolver `403 wrong_audience` a essas roles. Os endpoints `/auth/merchant/login` e `/auth/admin/login` ficam adiados até haver um cliente externo aos painéis.

Base: `/api/v2/auth/*`, `Accept: application/json`. Envelope e regras gerais do `ROADMAP.md` do backend (sucesso em `data`; erro `{message, errors?}` — aqui acrescido de `code?`).

> **v1.1 (20-09-2026, Fase 1 do plano Perfil · Push · LGPD):** o consumidor edita o próprio perfil (`PATCH /auth/me`) e troca a password (`PUT /auth/password`). Ambos no grupo autenticado de `/auth`, **sem** exigir email verificado — gerir a própria conta não pode depender da confirmação. `email` e `cpf` continuam imutáveis (a troca de email com re-verificação fica para depois).

## Formatos canónicos (o mobile normaliza antes de enviar; o backend valida e também normaliza defensivamente)

| Campo | Formato no fio | Notas |
|---|---|---|
| `cpf` | 11 dígitos `"03516947063"` | Backend: strip não-dígitos, valida dígitos verificadores, rejeita sequências repetidas, único. |
| `phone` | dígitos com DDI `"5554999110001"` (12–13) | Mobile envia DDD+número (10–11 dígitos) **ou** já com 55; backend normaliza para `55…` e guarda assim. Único. |
| `birth_date` | `"1994-03-12"` (Y-m-d) | Mobile converte de `dd/MM/yyyy`. Backend: `before:today`, idade ≥ 16 (ajustável pelo PO). Resource devolve `Y-m-d` (não datetime). |
| `state` | UF maiúscula `"RS"` | `size:2|in:<27 UFs>` |
| `gender` | `female` \| `male` \| `other` \| `unspecified` \| `null` | **Nunca** a label localizada. |
| `email` | minúsculas, `email:rfc` | único |
| `password` | mín. **8** (mobile sobe de 6 → 8), `password_confirmation` obrigatório | `Password::defaults()` = `min(8)->uncompromised()` só em produção (offline em testes) |
| `device_name` | opcional, ex. `"iPhone 15 · iOS 18"` | rotula os tokens |

## Recurso `user`

```json
{
  "id": 42,
  "name": "Alisson Agostinetto",
  "email": "alisson@helplocal.com.br",
  "email_verified_at": null,
  "phone": "5554999110001",
  "cpf": "03516947063",
  "birth_date": "1994-03-12",
  "gender": "male",
  "role": "consumer",
  "status": "active",
  "address": { "street": null, "number": null, "district": null, "city": "Caxias do Sul", "state": "RS", "cep": null, "lat": null, "lng": null },
  "created_at": "2026-09-16T10:30:00-03:00"
}
```
`address` existe sempre (campos nulos quando desconhecidos). `lat/lng` preenchem-se por `PATCH /auth/me` (v1.1) — a home ordena mercados por eles.

**Campos editáveis pelo próprio (`PATCH /auth/me`):** `name`, `phone`, `gender`, `birth_date` e `address{street,number,district,city,state,cep,lat,lng}`. **Não editáveis** — e recusados com `422` se vierem no payload: `email` (é o login e a âncora da verificação), `cpf` (identidade), `role`, `status`, `password` (tem endpoint próprio) e `email_verified_at`. Recusar em vez de ignorar: um payload forjado com `role` tem de ser visível.

## Payload de tokens (devolvido por register, login e refresh)

```json
{
  "data": {
    "token_type": "Bearer",
    "access_token": "cmpk_1|…",
    "access_expires_at": "2026-09-16T11:30:00-03:00",
    "refresh_token": "cmpkr_…",
    "refresh_expires_at": "2026-10-16T10:30:00-03:00",
    "user": { …recurso user… }
  }
}
```
Acesso: PAT Sanctum, ability `consumer`, **60 min**. Refresh: token opaco de 64 chars, **30 dias**, single-use, rotativo.

## Endpoints

| Método/rota | Auth | Body | Sucesso | Erros | Throttle |
|---|---|---|---|---|---|
| `POST /auth/register` | — | `name(3–100), email, phone, cpf, birth_date, state, city(2–80), gender?, password, password_confirmation, device_name?` | `201` payload de tokens; dispara email de verificação (fila) | `422` | 5/min por IP |
| `POST /auth/login` | — | `login` (email **ou** telefone), `password`, `device_name?` | `200` payload de tokens; só utilizadores com role `consumer` (merchant/admin → `403 code=wrong_audience`) | `401 code=invalid_credentials` · `403 code=account_suspended` · `429` | 5/min por `login`+IP · 20/h por `login` · 30/min por IP |
| `POST /auth/refresh` | — | `refresh_token` | `200` payload novo (o refresh usado é revogado) | `401 code=refresh_invalid` (expirado/inexistente) · `401 code=refresh_reused` (**revoga todos os tokens do utilizador**) | 10/min por IP |
| `POST /auth/logout` | Bearer | — | `204`; revoga o par actual (access + refresh da mesma família) | `401` | — |
| `GET /auth/me` | Bearer | — | `200 {data: user}` (fresco, incl. `email_verified_at`) | `401` · `403 code=account_suspended` | — |
| `PATCH /auth/me` (v1.1) | Bearer (email verificado **não** exigido) | parcial — só o que vier muda: `name(3–100)?, phone?, gender?, birth_date(Y-m-d, ≥16 anos)?, address{street?,number?,district?,city(2–80)?,state(UF)?,cep(8 dígitos)?,lat(-90..90)?,lng(-180..180)?}?` | `200 {data: user}` (fresco); auditado | `422` por campo · `422` em `email/cpf/role/status/password/email_verified_at` se enviados (não editáveis) · `401` · `403 code=account_suspended` | — |
| `PUT /auth/password` (v1.1) | Bearer (email verificado **não** exigido) | `current_password`, `password`, `password_confirmation` (política de password; diferente da actual) | `204`; revoga **todas as outras** sessões (access + refresh) — a que fez o pedido mantém-se; auditado (`password_changed`) | `422 errors.current_password=[…]` (senha actual errada) · `422 errors.password=[…]` · `401` · `403` · `429` | 5/min por utilizador |
| `POST /auth/email/resend` | Bearer | — | `202 {message}` | `429` | 3 por 10 min por utilizador |
| `GET /auth/email/verify/{id}/{hash}` | link assinado (`signed`, público) | — | página HTML mínima "Email confirmado" | `403` link inválido/expirado | — |
| `POST /auth/password/forgot` | — | `identifier` (email, telefone **ou** CPF — D2) | `202 {data:{challenge_id, channel:"email"}}` **sempre**, mesmo para identificador desconhecido (challenge_id aleatório não persistido — sem enumeração) | `422` só se `identifier` vazio | 3/min por identifier · 10/min por IP |
| `POST /auth/password/verify-otp` | — | `challenge_id`, `code` (6 dígitos) | `200 {data:{reset_token, expires_at}}` (single-use, 15 min) | `422 errors.code=["Código inválido ou expirado."]` — mesma resposta para challenge desconhecido, código errado, expirado ou 5ª tentativa (o challenge é apagado) | 5/min por challenge_id |
| `POST /auth/password/reset` | — | `reset_token`, `password`, `password_confirmation` | `204`; revoga **todos** os tokens; marca `email_verified_at` se nulo (posse do email provada) | `422 errors.reset_token=[…]` | 5/min por IP |

OTP: 6 dígitos, TTL **10 min**, hash `hash_hmac('sha256', code, APP_KEY)`, comparação `hash_equals`, `attempts` incrementado com `lockForUpdate()` **antes** da comparação. Reenviar código = chamar `forgot` de novo (o mobile recebe **novo** `challenge_id`; o anterior é invalidado).

## Erros — `code` (novo campo opcional, máquina)

```json
{ "message": "Email ou senha incorretos.", "code": "invalid_credentials" }
```
Códigos: `invalid_credentials`, `account_suspended`, `wrong_audience`, `token_invalid` (401 genérico do Sanctum), `refresh_invalid`, `refresh_reused`, `email_unverified` (403 em escritas futuras), `forbidden`. `429` mantém o formato do ROADMAP (`Retry-After` + mensagem PT com segundos). Mensagens de utilizador em **pt_BR** (`lang/pt_BR/auth.php`).

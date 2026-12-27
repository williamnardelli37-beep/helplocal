# HelpLocal

## Iniciar no Terminal (Mac)

Precisa de Flutter 3.44 (ou fvm) e Node 22.

```bash
git clone https://github.com/williamnardelli37-beep/helplocal.git
cd helplocal
./rodar.sh
```

Quando aparecer "is being served", abra http://127.0.0.1:8080.

Para o login e as notas na nuvem, copie `firebase_config.exemplo.json` para
`firebase_config.json` e preencha com os dados do Console do Firebase. Sem esse
arquivo o app abre no modo de demonstração.

Mais detalhes: [CLOUDFLARE.md](CLOUDFLARE.md), [FIREBASE.md](FIREBASE.md) e
[SEGURANCA.md](SEGURANCA.md).

---

# HelpLocal Mobile — v2

Nova versão do app **HelpLocal**, reconstruída de raiz com as versões mais recentes de todas as tecnologias da stack. Substitui a [v1](https://github.com/HelpLocal-com-br/helplocal_mobile) (Flutter 3.13 / Riverpod 2).

> **Documento para colaboradores:** este README explica como configurar o ambiente de desenvolvimento e quais as versões-alvo de cada dependência. Leia antes de escrever qualquer linha de código.

---

## 📋 Stack e versões

| Tecnologia | v1 (antiga) | v2 (este projecto) |
|---|---|---|
| **Flutter** | 3.13.9 | **3.44.4** (stable) |
| **Dart SDK** | ≥ 3.0.3 | **^3.12.2** |
| flutter_lints | ^2.0.0 | **^6.0.0** |

### Dependências (já configuradas no `pubspec.yaml`)

| Pacote | v1 | v2 | Atenção ao portar código |
|---|---|---|---|
| `flutter_riverpod` | ^2.3.6 | **^3.3.2** | ⚠️ Riverpod 3: `StateProvider`/`StateNotifierProvider` → `Notifier`/`AsyncNotifier` |
| `go_router` | — | **^17.3.0** | 🆕 Navegação declarativa (substitui `Navigator` imperativo da v1) |
| `dio` | ^5.1.1 | **^5.10.0** | Compatível |
| `flutter_map` | ^5.0.0 | **^8.3.1** | ⚠️ Nova API `MapCamera`/`CameraFit`; construtores das camadas mudaram |
| `geolocator` | ^9.0.2 | **^14.0.3** | ⚠️ `desiredAccuracy` → `LocationSettings` |
| `permission_handler` | ^10.2.0 | **^12.0.3** | ⚠️ Permissões granulares de media no Android 13+ |
| `google_fonts` | ^4.0.3 | **^8.1.0** | Compatível na maioria dos usos |
| `flutter_slidable` | ^2.0.0 | **^4.0.3** | ⚠️ `ActionPane`/`SlidableAction` substituem a API antiga |
| `carousel_slider` | ^4.2.1 | **^5.1.2** | ⚠️ Importar com prefixo (colisão com `CarouselController` do Material 3) |
| `routing_client_dart` | ^0.3.1 | **^1.0.8** | ⚠️ Breaking — atingiu 1.0 |
| `shared_preferences` | ^2.1.1 | **^2.5.5** | Compatível |
| `brasil_fields` | ^1.13.1 | **^1.19.0** | Compatível |
| `url_launcher` | 6.1.9 | **^6.3.2** | Compatível |
| `dots_indicator` | ^2.1.0 | **^4.0.1** | Verificar construtores |
| `cupertino_icons` | ^1.0.2 | **^1.0.9** | Compatível |
| `flutter_native_splash` | ^2.3.1 | **^2.4.8** (dev) | Compatível |
| `flutter_launcher_icons` | ^0.13.1 | **^0.14.4** (dev) | Compatível |

---

## 🛠️ Configuração do ambiente

### 1. Pré-requisitos

- **macOS** (para builds iOS) ou **Linux/Windows** (apenas Android)
- **Git**
- **Xcode 16+** com CocoaPods (`sudo gem install cocoapods`) — apenas macOS/iOS
- **Android Studio** com Android SDK e **JDK 17+**
- **Flutter 3.44.4 stable** — recomendado gerir via [FVM](https://fvm.app/) para toda a equipa usar a mesma versão:

```bash
# Instalar FVM (macOS)
brew tap leoafarias/fvm && brew install fvm

# ou instalar o Flutter directamente
# https://docs.flutter.dev/get-started/install
```

### 2. Clonar e configurar

```bash
git clone https://github.com/HelpLocal-com-br/mobile.git
cd helplocal_mobile

# Com FVM (recomendado):
fvm use 3.44.4
fvm flutter pub get

# Ou com Flutter directo:
flutter pub get

# Verificar o ambiente
flutter doctor -v
```

> Se usarem FVM, configurem o IDE para o SDK em `.fvm/flutter_sdk` e usem sempre `fvm flutter ...`.

### 3. Executar

```bash
flutter devices          # listar dispositivos
flutter run              # modo demo (ver § Modo demo) — já funciona sem backend
flutter build apk --release   # release Android (continua em modo demo sem API_BASE_URL)
flutter build ipa --release   # release iOS
```

### 3.0 Inicialização automática — um comando

Na primeira execução, rode apenas:

```bash
./run_app.sh
```

O script `run_app.sh` prepara as dependências Flutter e abre o HelpLocal no navegador. Para publicar no Firebase, veja `FIREBASE.md`.

O script requer Flutter e Dart já instalados. Ele não instala Python, Ollama ou serviços de IA externos.

### 3.1 Modo demo — a app funciona sem backend nenhum

**Sem `API_BASE_URL`, a app já corre sozinha**: em vez de mostrar o ecrã "Configuração em falta", arranca inteiramente local, com os mesmos `Mock*Repository` usados em `flutter test`, sobre a base fictícia de Caxias do Sul empacotada em `assets/mock/db.json` (ver `lib/core/mock/demo_overrides.dart` e `lib/main.dart`).

Dá para abrir o app, criar conta/fazer login, navegar no catálogo, comparar preços, usar o carrinho, ver mercados e combustíveis, tudo com dados fictícios e sem nenhuma rede real.

Login de teste no modo demo:

- E-mail `alisson@helplocal.com.br` (ou telefone `54999110001`), senha `123456`, OTP `123456`.

O que **não** funciona no modo demo (precisa mesmo do backend ou de serviços externos, ver secções seguintes):

- Push de verdade (fica "Indisponível neste dispositivo" — o Firebase não está configurado por omissão).
- Login social (Facebook/Google) — os botões já existem mas são só visuais ("em breve"), aguardando OAuth no backend v2.
- Persistência entre instalações reais de um servidor (no modo demo o "servidor" é local ao aparelho).

### 4. Backend (API v2) — opcional, para dados reais

Para a app falar com uma API de verdade (em vez do modo demo), define `API_BASE_URL` (`--dart-define`) no arranque.

| Cenário | Comando |
|---|---|
| Simulador iOS contra o Sail local | `flutter run --dart-define=API_BASE_URL=http://localhost/api/v2` |
| Emulador Android contra o Sail local | `flutter run --dart-define=API_BASE_URL=http://10.0.2.2/api/v2` |

As duas configurações existem em `.vscode/launch.json`. Contratos partilhados com o backend (qualquer alteração passa por PR nos dois repositórios no mesmo dia):

- [`docs/auth-contract.md`](docs/auth-contract.md) — autenticação
- [`docs/consumer-contract.md`](docs/consumer-contract.md) — catálogo, mercados, comparação, carrinho, combustível, banners e notificações

**Não há dados locais na app.** `test/fixtures/db.json` (fixture local versionada) é a base fictícia de Caxias do Sul usada (a) pelos `Mock*Repository` injectados **só em `flutter test`** e (b) como seed do backend (`make sync-seed` no repo da API). Os widget tests nunca tocam na rede.

Com a API ligada, a sessão fica em `flutter_secure_storage` (tokens) + `shared_preferences` (utilizador em cache); o `AuthInterceptor` renova o access token sozinho num `401` e faz logout se o refresh falhar. O carrinho vive no servidor com estado optimista local; históricos de pesquisas e de comparações ficam no telemóvel.

Login de teste (seed do backend): `alisson@helplocal.com.br` ou telefone `54999110001`, senha `password`. Nos testes (mock): senha `123456`, OTP `123456`.

### 5. Push (Firebase Cloud Messaging)

O push usa o projecto Firebase `helplocal-285a8`. Os ficheiros de configuração são **por ambiente e estão no `.gitignore`** — pedir à equipa e colocar em:

| Plataforma | Ficheiro |
|---|---|
| Android | `android/app/google-services.json` |
| iOS | `ios/Runner/GoogleService-Info.plist` |

- **Android já funciona sem `google-services.json`**: o plugin `com.google.gms.google-services` só é aplicado se o ficheiro existir (`android/app/build.gradle.kts`), então `flutter build apk` / `flutter run` compilam na mesma — o push só fica indisponível em runtime.
- **iOS** traz um `GoogleService-Info.plist` **placeholder** (valores falsos, ver comentário no topo do ficheiro) só para o Xcode compilar o target Runner, já que o ficheiro está referenciado no projecto. Substituir pelo real quando a equipa o fornecer.
- O CI só corre `flutter analyze` e `flutter test`, que não precisam de nenhum dos dois.
- Em runtime a app **nunca rebenta** por causa do Firebase: se a inicialização falhar, o ecrã de notificações mostra "Indisponível neste dispositivo".
- **Testar push = emulador Android com Google Play** (o simulador iOS não recebe push):

  ```bash
  flutter emulators --launch Medium_Phone_API_36.1
  flutter run --dart-define=API_BASE_URL=http://10.0.2.2/api/v2
  ```

  No emulador Android o host da máquina é `10.0.2.2`, não `localhost`. Depois: Notificações → ⚙ → ligar "Notificações neste dispositivo" → aceitar a permissão. Uma notificação criada no painel `/admin` chega em primeiro plano (notificação local + lista actualizada) e em segundo plano (o toque abre a lista).
- A permissão do SO só é pedida quando o utilizador liga o toggle — nunca no arranque.
- Nos testes o Firebase não existe: `FakePushService` + `MockDeviceRepository` (ver `test/push_flow_test.dart`).

**iOS — checklist para quando houver conta Apple Developer (APNs):**

1. Criar a chave APNs (.p8) e carregá-la no Firebase (Project settings → Cloud Messaging).
2. No Xcode, target Runner → Signing & Capabilities → **Push Notifications** (cria o entitlement `aps-environment`).
3. `UIBackgroundModes: remote-notification` já está no `Info.plist`; o deployment target já é iOS 15.
4. Rever `FirebasePushService.permissionStatus()`: hoje devolve "indisponível" enquanto `getAPNSToken()` for `null`; num iPhone real o token APNs chega de forma assíncrona depois do arranque, por isso o primeiro registo só acontece num `resume` posterior. Com APNs a sério, esperar pelo token (ou reagir a `onTokenRefresh`) antes de decidir.
5. Testar num **dispositivo físico**. Até lá, no iOS o toggle mostra "Indisponível neste dispositivo".

### 6. Logótipo e ícones da app

Os ficheiros vivem em `assets/logo/`. **Hoje são provisórios** (fundo teal `#0FA3A8` + carrinho branco), gerados por `flutter test tool/generate_provisional_logo.dart`. Quando chegarem os definitivos:

| Ficheiro | O que é |
|---|---|
| `assets/logo/app_icon.png` | Ícone da app, 1024×1024, **sem transparência** (o iOS recusa alpha) |
| `assets/logo/app_icon_foreground.png` | Camada da frente do ícone adaptativo Android, 1024×1024 com fundo transparente e a marca centrada (o Android corta as margens) |
| `android/app/src/main/res/drawable/ic_stat_notification.xml` | Silhueta da marca na barra de estado: vector **branco sobre transparente** (o Android pinta-o) |

Substituir os ficheiros e regenerar:

```bash
dart run flutter_launcher_icons
```

Confirmar depois que o `project.pbxproj` não mudou: esta versão do gerador escreve `ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = AppIcon`, o que está errado. Se aparecer, reverter com `git checkout -- ios/Runner.xcodeproj/project.pbxproj`.

Os ícones dos **tipos de notificação** (`res/drawable/ic_stat_<chave>.xml`) seguem o catálogo do contrato v1.6. Um ícone novo no catálogo obriga a uma versão nova da app: o Android só aceita ícones da barra de estado que estejam dentro da app.

---

## ⚠️ Migrações com breaking changes (ao portar código da v1)

1. **Riverpod 2 → 3** — providers de estado mudaram para `Notifier`/`AsyncNotifier`. [Guia de migração](https://riverpod.dev/docs/3.0_migration).
2. **flutter_map 5 → 8** — `MapController` e opções do mapa seguem agora o modelo `MapCamera`/`CameraFit`. [Docs](https://docs.fleaflet.dev/).
3. **geolocator 9 → 14** — usar `LocationSettings` (variantes Android/Apple); permissões de background mudaram.
4. **permission_handler 10 → 12** — Android 13+ exige `READ_MEDIA_IMAGES` etc. no manifest.
5. **flutter_slidable 2 → 4** — nova API `ActionPane`/`SlidableAction`.
6. **carousel_slider 4 → 5** — usar prefixo no import para evitar colisão com o `CarouselController` do Material 3.
7. **Material 3 é o default** — rever temas, cores e componentes ao portar ecrãs da v1.
8. **Navegação** — a v2 adopta `go_router`; não portar chamadas `Navigator.push` directamente, definir rotas declarativas.

---

## 📁 Estrutura do projecto

```
lib/                      # Código Dart (main.dart é o ponto de entrada)
assets/
  logo/                   # Ícone da app (app_icon.png + app_icon_foreground.png)
  publicidade/banners/    # Banners de publicidade
android/ ios/             # Projectos nativos (org: br.com.helplocal)
web/ macos/ linux/ windows/
test/                     # Testes
```

---

## 📐 Ecrãs, dobráveis e tablets

A app adapta-se pela largura (ver `DESIGN_SYSTEM.md` § Layout adaptativo). Antes de abrir um PR com UI nova:

```bash
flutter test test/no_overflow_test.dart          # todos os ecrãs × 15 aparelhos, texto a 1,3×
flutter test test/ds_narrow_goldens_test.dart    # componentes a 280 e 350
```

Goldens (alchemist): cada ambiente compara o seu conjunto — localmente `test/goldens/macos/`, no CI `test/goldens/ci/` (texto em blocos, igual em qualquer sistema). Depois de mudar um componente, regenerar os dois:

```bash
flutter test test/ds_narrow_goldens_test.dart --update-goldens
CI=true flutter test test/ds_narrow_goldens_test.dart --update-goldens
```

As fontes Sora e Manrope estão em `assets/google_fonts/` (licença OFL ao lado) e não são descarregadas em runtime, nem nos testes.

## ✅ Convenções da equipa

- **Nunca** fazer commit sem `flutter analyze` limpo (lints do `flutter_lints` 6).
- Commitar sempre o `pubspec.lock` — as versões da equipa ficam fixas.
- Upgrades de dependências em PR dedicado: `flutter pub outdated` → `flutter pub upgrade --major-versions`.
- Branch principal: `main`. Trabalhar em feature branches + Pull Request.

---

## 🔗 Links úteis

- [Documentação Flutter](https://docs.flutter.dev/)
- [FVM](https://fvm.app/)
- [Riverpod 3](https://riverpod.dev/)
- [go_router](https://pub.dev/packages/go_router)
- [flutter_map](https://docs.fleaflet.dev/)

## Pesquisa ao vivo com IA local leve

A interpretação da busca usa o SmolLM2 no aparelho. O Gemini no servidor pode assumir (ver `FIREBASE.md`).

A pesquisa de produtos não depende da IA generativa nem do OpenStreetMap. A classificação entre produto e local é determinística para impedir que nomes de produtos sejam enviados ao serviço de mapas. A busca usa adaptadores isolados para os catálogos online Zaffari, Andreazza e Carrefour no perfil de Caxias do Sul. O Stok Center está cadastrado, mas não fornece resultados até validarmos uma fonte oficial pública de catálogo. Outras cidades dependem de validação de atendimento e fonte local. Lojas físicas são consultadas separadamente via OpenStreetMap/Overpass.

No macOS, execute `./run_app.sh`. O script configura Flutter Web, baixa dependências Dart e prepara o runtime WebAssembly/WebGPU. O primeiro uso da IA requer internet para baixar o modelo; as consultas de produtos/lojas também precisam de internet. O suporte Web do runtime é experimental.

O consumo de memória depende do navegador, sistema e runtime. O modelo é quantizado e o contexto foi limitado para reduzir o uso, mas o teto total de 1 GB precisa ser medido no Mac real; não é uma garantia.

### Teste automatizado e instalação no emulador Google Play

1. No Android Studio, crie e inicie um emulador cuja imagem indique **Google Play**.
2. Execute `flutter analyze` e `flutter test` na raiz do projeto.
3. Para gerar o APK de depuração, execute `flutter build apk --debug`; para instalar num emulador conectado, use `flutter install`.



## Inicialização do HelpLocal

Na raiz do projeto, execute `python3 run_app.py`. A IA roda no aparelho (ver `FIREBASE.md`).

### Busca de produtos reais

A pesquisa ao vivo consulta em paralelo os catálogos online configurados para Zaffari, Andreazza e Carrefour. Cada resultado conserva a origem, o preço e os links do varejista; falhas de uma rede não bloqueiam as demais. O Stok Center permanece sem resultados de produtos até a validação de um catálogo oficial. Não consulta marketplaces ou bases genéricas. A busca de locais físicos é separada e usa OpenStreetMap/Overpass.

### Conta de demonstração

- Email: `teste@helplocal.com.br`
- Senha: `HelpLocal@123`

No modo demo, novas contas ficam gravadas localmente no armazenamento do dispositivo/navegador (SharedPreferences). Essa base local é para demonstração; para produção, use a API de autenticação e um banco de dados remoto com senhas hasheadas.

## Interface e atualização de preços — revisão visual

A interface recebeu uma identidade azul e laranja, cartões arredondados, superfícies translúcidas com desfoque (liquid glass), navegação flutuante e uma tela de descoberta redesenhada para produtos e lojas próximas.

### Fontes de preços e limites reais

A busca de supermercado desta tela usa somente os catálogos online configurados de Zaffari, Andreazza e Carrefour. Não usa Mercado Livre nem Open Food Facts como substituto de preço de supermercado. O Stok Center permanece cadastrado sem resultados de produto até validação de catálogo oficial. Preços, estoque, entrega e disponibilidade podem depender do CEP e da loja selecionada.

## Pesquisa online de produtos (HelpLocal)

A IA local interpreta a consulta; os dados comerciais vêm diretamente dos catálogos oficiais configurados. Fontes sem preço de varejo não são usadas para simular preços.

## Pesquisa de produtos em múltiplos supermercados (Web)

A pesquisa de ofertas no navegador usa o proxy local para evitar bloqueio CORS. No macOS, execute `./run_app.sh` a partir desta pasta. O script exige Flutter e Node.js 18+, verifica a disponibilidade do proxy antes de abrir o app e encerra o proxy ao sair.

Para testar o proxy sem acessar a internet:

```bash
node --test tool/zaffari_proxy.test.js

Catálogos públicos configurados no proxy: Zaffari, Andreazza e Carrefour.
O Stok Center possui aplicativo de ofertas/listas, mas não foi identificada uma API
pública de busca geral de produtos e preços; por isso permanece indisponível no
comparador até existir integração oficial verificável. Preços online podem variar
por CEP, loja selecionada, estoque e modalidade de compra.
```

O proxy habilita Zaffari, Andreazza e Carrefour usando os domínios de suas lojas online; Stok Center continua desabilitado porque o aplicativo público encontrado oferece ofertas/listas, mas não foi identificada uma API pública de busca geral de catálogo. Os testes automatizados usam upstreams simulados para validar roteamento, allowlist de domínio, CORS e isolamento de falhas; eles não comprovam disponibilidade real dos endpoints externos. O catálogo Andreazza pode depender de CEP/região e os preços de todos os varejistas podem variar por loja, estoque e modalidade de compra.

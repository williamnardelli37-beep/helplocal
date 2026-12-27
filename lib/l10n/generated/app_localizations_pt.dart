// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'HelpLocal';

  @override
  String get loginTitle => 'Bem-vindo de volta';

  @override
  String get loginSubtitle => 'Entre para comparar preços e economizar';

  @override
  String get cpfHint => 'CPF';

  @override
  String get passwordHint => 'Senha';

  @override
  String get enter => 'ENTRAR';

  @override
  String get forgotPassword => 'Esqueci a senha';

  @override
  String get createAccount => 'Criar conta';

  @override
  String get registerTitle => 'Criar conta';

  @override
  String get registerSubtitle => 'Leva menos de um minuto';

  @override
  String get fullNameHint => 'Nome completo';

  @override
  String get emailHint => 'Email';

  @override
  String get birthDateHint => 'Data de nascimento';

  @override
  String get stateHint => 'Estado';

  @override
  String get cityHint => 'Cidade';

  @override
  String get whatsappHint => 'WhatsApp';

  @override
  String get genderHint => 'Gênero';

  @override
  String get genderFemale => 'Feminino';

  @override
  String get genderMale => 'Masculino';

  @override
  String get genderOther => 'Outro';

  @override
  String get genderNotSay => 'Prefiro não dizer';

  @override
  String get createPasswordHint => 'Criar senha';

  @override
  String get confirmPasswordHint => 'Confirmar senha';

  @override
  String get registerButton => 'CRIAR CONTA';

  @override
  String get alreadyHaveAccount => 'Já tenho conta';

  @override
  String get recoverTitle => 'Recuperar acesso';

  @override
  String get recoverSubtitle =>
      'Informe seu email, telefone ou CPF. Se existir uma conta, enviaremos um código para o email associado';

  @override
  String get registeredEmailHint => 'Email, telefone ou CPF';

  @override
  String get recoverButton => 'ENVIAR CÓDIGO';

  @override
  String get backToLogin => 'Voltar ao login';

  @override
  String get otpTitle => 'Código de verificação';

  @override
  String get loginIdentifierHint => 'Email ou telefone';

  @override
  String get invalidIdentifier => 'Email ou telefone inválido';

  @override
  String get otpSubtitleGeneric =>
      'Se existir uma conta, enviamos um código de 6 dígitos para o email associado';

  @override
  String get otpInvalid => 'Código inválido ou expirado';

  @override
  String get emailUnverifiedBanner =>
      'Confirme seu email para avaliar mercados e usar o carrinho.';

  @override
  String get emailUnverifiedResend => 'Reenviar';

  @override
  String get emailVerificationSent =>
      'Email de confirmação reenviado. Verifique sua caixa de entrada.';

  @override
  String get fieldPhone => 'Telefone';

  @override
  String otpResendIn(int seconds) {
    return 'Reenviar em ${seconds}s';
  }

  @override
  String get otpVerify => 'VERIFICAR';

  @override
  String get otpResend => 'Reenviar código';

  @override
  String get otpResent => 'Código reenviado!';

  @override
  String get newPasswordTitle => 'Nova senha';

  @override
  String get newPasswordSubtitle => 'Crie uma senha nova para a sua conta';

  @override
  String get newPasswordHint => 'Nova senha';

  @override
  String get savePassword => 'GUARDAR SENHA';

  @override
  String get passwordChanged =>
      'Senha alterada com sucesso. Entre com a nova senha.';

  @override
  String get requiredField => 'Campo obrigatório';

  @override
  String get invalidCpf => 'CPF inválido';

  @override
  String get invalidEmail => 'Email inválido';

  @override
  String get invalidBirthDate => 'Data inválida';

  @override
  String get invalidPhone => 'Número inválido';

  @override
  String get passwordTooShort => 'Mínimo de 8 caracteres';

  @override
  String get passwordsDontMatch => 'As senhas não coincidem';

  @override
  String get invalidCode => 'Código inválido';

  @override
  String get invalidCredentials => 'Email/telefone ou senha incorretos';

  @override
  String get retry => 'Tentar novamente';

  @override
  String get openNow => 'Aberto agora';

  @override
  String get closedNow => 'Fechado agora';

  @override
  String get daySun => 'Dom';

  @override
  String get dayMon => 'Seg';

  @override
  String get dayTue => 'Ter';

  @override
  String get dayWed => 'Qua';

  @override
  String get dayThu => 'Qui';

  @override
  String get dayFri => 'Sex';

  @override
  String get daySat => 'Sáb';

  @override
  String get emailUnverifiedAction => 'Reenviar email';

  @override
  String get emailUnverifiedWrite => 'Confirme seu email para fazer isso.';

  @override
  String get missingApiConfigTitle => 'Configuração em falta';

  @override
  String get missingApiConfigBody =>
      'Esta build não tem API_BASE_URL. Corra a app com --dart-define=API_BASE_URL=http://localhost/api/v2 (ver README).';

  @override
  String get cartSyncError =>
      'Não foi possível sincronizar o carrinho. Tente novamente.';

  @override
  String get loadError => 'Não foi possível carregar. Verifique a ligação.';

  @override
  String missingItemsCount(int n) {
    return '$n itens em falta';
  }

  @override
  String get loadMore => 'Carregar mais';

  @override
  String get marketUnavailableTitle => 'Estabelecimento indisponível';

  @override
  String get marketUnavailableBody =>
      'Este estabelecimento já não está disponível na HelpLocal.';

  @override
  String get editData => 'Editar dados';

  @override
  String get saveChanges => 'GUARDAR';

  @override
  String get profileSaved => 'Dados actualizados.';

  @override
  String get useCurrentLocation => 'Usar a minha localização actual';

  @override
  String get locationCaptured => 'Localização capturada.';

  @override
  String get pickOnMap => 'Escolher no mapa';

  @override
  String get pickOnMapTitle => 'Escolher localização';

  @override
  String get pickOnMapHint =>
      'Arraste o mapa até o pino ficar sobre o local pretendido.';

  @override
  String get confirmLocation => 'CONFIRMAR LOCALIZAÇÃO';

  @override
  String get compareNear => 'Comparar perto de';

  @override
  String get compareNearShort => 'Perto de';

  @override
  String get compareNearCurrent => 'Localização actual';

  @override
  String get compareNearAddress => 'Minha morada';

  @override
  String get compareNearPicked => 'Ponto no mapa';

  @override
  String get locationStale =>
      'A morada mudou, mas a localização guardada ainda é a da morada anterior. Actualize-a para os mercados serem ordenados pela nova morada.';

  @override
  String get locationUnavailable => 'Não foi possível obter a localização.';

  @override
  String get fieldStreet => 'Rua';

  @override
  String get fieldNumber => 'Número';

  @override
  String get fieldDistrict => 'Bairro';

  @override
  String get fieldCep => 'CEP';

  @override
  String get emailNotEditable => 'O email não pode ser alterado.';

  @override
  String get changePasswordTitle => 'Alterar senha';

  @override
  String get currentPasswordHint => 'Senha actual';

  @override
  String get newPasswordFieldHint => 'Nova senha';

  @override
  String get wrongCurrentPassword => 'Senha actual incorrecta.';

  @override
  String get passwordChangedOk => 'Senha alterada com sucesso.';

  @override
  String get connectionError => 'Sem ligação à internet. Tente novamente.';

  @override
  String get invalidCep => 'CEP inválido';

  @override
  String get genericError => 'Algo correu mal. Tente novamente.';

  @override
  String get orDivider => 'ou';

  @override
  String get socialComingSoon => 'Login social disponível em breve';

  @override
  String get navHome => 'Início';

  @override
  String get navPlaces => 'Locais';

  @override
  String get navSearch => 'Pesquisar';

  @override
  String get navCart => 'Compras';

  @override
  String get navAlerts => 'Notificações';

  @override
  String get shortcutProducts => 'Produtos';

  @override
  String get shortcutFuel => 'Combustível';

  @override
  String get nearbyMarkets => 'Mercados perto de você';

  @override
  String get searchProductsHint => 'Pesquisar produtos';

  @override
  String get lastSearches => 'Últimas pesquisas';

  @override
  String get clearHistory => 'Limpar histórico';

  @override
  String get allCategories => 'Tudo';

  @override
  String get noResultsTitle => 'Nenhum produto encontrado';

  @override
  String get noResultsBody => 'Tente outro termo ou leia o código de barras.';

  @override
  String fromPrice(String price) {
    return 'desde $price';
  }

  @override
  String addedToCart(String product) {
    return '$product adicionado ao carrinho';
  }

  @override
  String agoMinutes(int n) {
    return '$n min';
  }

  @override
  String agoHours(int n) {
    return '$n h';
  }

  @override
  String agoDays(int n) {
    return '$n dias';
  }

  @override
  String pricesFreshness(String ago) {
    return 'Preços atualizados há $ago';
  }

  @override
  String get actionCall => 'Ligar';

  @override
  String get actionDirections => 'Como chegar';

  @override
  String get actionShare => 'Partilhar';

  @override
  String get pricesAtMarket => 'Preços neste mercado';

  @override
  String get searchInMarketHint => 'Pesquisar neste mercado';

  @override
  String get mapMarketsChip => 'Mercados';

  @override
  String get mapStationsChip => 'Postos';

  @override
  String get mapNothingVisible => 'Nenhum estabelecimento com estes filtros.';

  @override
  String get detailPickCompare =>
      'Selecione os itens no carrinho e toque em COMPARAR para ver os mercados aqui.';

  @override
  String get detailPickSetting => 'Escolha uma opção à esquerda.';

  @override
  String get detailNotifSettings =>
      'As preferências de notificações aparecem aqui.';

  @override
  String get useMyLocation => 'Usar minha localização';

  @override
  String get stopMyLocation => 'Parar de seguir minha localização';

  @override
  String get locationDenied =>
      'Sem permissão de localização — usando seu endereço';

  @override
  String get mapTools => 'Ferramentas do mapa';

  @override
  String get mapZoomIn => 'Aproximar';

  @override
  String get mapZoomOut => 'Afastar';

  @override
  String get mapRecenter => 'Recentrar';

  @override
  String get mapSearch => 'Pesquisar no mapa';

  @override
  String get mapSearchHint => 'Nome do mercado ou posto';

  @override
  String get mapSearchEmpty => 'Nenhum estabelecimento encontrado';

  @override
  String get mapSatellite => 'Satélite';

  @override
  String get mapNormal => 'Mapa normal';

  @override
  String get mapTraffic => 'Trânsito (em breve)';

  @override
  String get routeButton => 'Rota';

  @override
  String get viewProfile => 'Ver perfil';

  @override
  String get routeError => 'Não foi possível calcular a rota';

  @override
  String routeSummary(String km, int min) {
    return '$km km · $min min de carro';
  }

  @override
  String get sortByName => 'Nome (A–Z)';

  @override
  String get sortCheapest => 'Menor preço';

  @override
  String get sortExpensive => 'Maior preço';

  @override
  String get onlyBestHere => 'Mais baratos aqui';

  @override
  String get fuelAtStation => 'Combustíveis neste posto';

  @override
  String get rateMarket => 'Avaliar';

  @override
  String rateSheetTitle(String name) {
    return 'Avaliar $name';
  }

  @override
  String get sendRating => 'ENVIAR AVALIAÇÃO';

  @override
  String get thanksRating => 'Obrigado pela sua avaliação!';

  @override
  String yourRating(int n) {
    return 'Sua avaliação: $n de 5';
  }

  @override
  String get featureComingSoon => 'Disponível em breve';

  @override
  String timeAgo(String ago) {
    return 'há $ago';
  }

  @override
  String notifClearAll(int n) {
    return 'Limpar notificações ($n)';
  }

  @override
  String get notifEmpty => 'Não há notificações por aqui!';

  @override
  String get notifDelete => 'Apagar';

  @override
  String get notifSettingsTitle => 'Permissões de notificações';

  @override
  String get notifNewFeatures => 'Avisos sobre novos recursos';

  @override
  String get notifNewsletter => 'Informativo HelpLocal';

  @override
  String get notifOffers => 'Avisos sobre ofertas e promoções';

  @override
  String get notifRewards => 'Recompensas HelpLocal';

  @override
  String get notifSounds => 'Sons de notificação';

  @override
  String get pushDeviceToggle => 'Notificações neste dispositivo';

  @override
  String get pushStatusOn => 'Activas';

  @override
  String get pushStatusOff => 'Desligadas';

  @override
  String get pushStatusDenied => 'Recusadas nas definições do telemóvel';

  @override
  String get pushStatusUnsupported => 'Indisponível neste dispositivo';

  @override
  String get pushOpenSettings => 'Abrir definições';

  @override
  String get pushCategories => 'CATEGORIAS';

  @override
  String get pushCategoriesHint =>
      'Sem push até activar acima. As categorias continuam a valer para a lista de notificações.';

  @override
  String get pushRegisterError =>
      'Não foi possível activar as notificações. Tente novamente.';

  @override
  String get profileTitle => 'Perfil';

  @override
  String get myData => 'Meus dados';

  @override
  String get myAddresses => 'Meus endereços';

  @override
  String get changePassword => 'Alterar senha';

  @override
  String get shareApp => 'Compartilhar app';

  @override
  String get language => 'Idioma';

  @override
  String get languageSystem => 'Sistema';

  @override
  String get languagePt => 'Português';

  @override
  String get languageEn => 'English';

  @override
  String get rateApp => 'Avalie a HelpLocal';

  @override
  String get suggestions => 'Sugestões';

  @override
  String get faq => 'Perguntas e respostas';

  @override
  String get contactUs => 'Fale conosco';

  @override
  String get policies => 'Políticas de uso e privacidade';

  @override
  String get about => 'Sobre';

  @override
  String get aboutBody =>
      'Compare preços em mercados e postos da sua região e economize em cada compra.';

  @override
  String versionLabel(String v) {
    return 'Versão $v';
  }

  @override
  String get signOut => 'Sair do aplicativo';

  @override
  String get signOutConfirm => 'Deseja sair da sua conta?';

  @override
  String get cancel => 'Cancelar';

  @override
  String get fieldName => 'Nome';

  @override
  String get fieldEmail => 'Email';

  @override
  String get fieldBirthDate => 'Data de nascimento';

  @override
  String get fieldLocation => 'Cidade/UF';

  @override
  String get fieldWhatsapp => 'WhatsApp';

  @override
  String get fieldGender => 'Gênero';

  @override
  String get cartEmptyTitle => 'Seu carrinho está vazio';

  @override
  String get cartEmptyBody =>
      'Pesquise produtos e adicione ao carrinho para comparar preços entre os mercados.';

  @override
  String get goSearchProducts => 'PESQUISAR PRODUTOS';

  @override
  String get selectAll => 'Tudo';

  @override
  String totalItemsLabel(int count) {
    return count == 1 ? 'Total: 1 item' : 'Total: $count itens';
  }

  @override
  String get compareButton => 'COMPARAR';

  @override
  String get compareTitle => 'Comparação';

  @override
  String compareSummary(int items, int markets) {
    return '$items itens comparados em $markets mercados';
  }

  @override
  String youSave(String amount) {
    return 'Você economiza $amount escolhendo o mais barato';
  }

  @override
  String get bestLabel => 'MAIS BARATO';

  @override
  String compareHistoryButton(int count) {
    return 'Histórico de comparações ($count)';
  }

  @override
  String get compareHistoryTitle => 'Histórico de comparações';

  @override
  String compareHistoryEntry(int items, String market, String total) {
    return '$items itens · melhor: $market · $total';
  }

  @override
  String get scanTitle => 'Ler código de barras';

  @override
  String get scanHint => 'Aponte para o código de barras do produto';

  @override
  String get underConstructionTitle => 'Em construção';

  @override
  String get underConstructionBody =>
      'Este ecrã chega numa próxima fase do roadmap.';

  @override
  String get homeTitle => 'Início';

  @override
  String homeWelcome(String name) {
    return 'Olá, $name!';
  }

  @override
  String get homePlaceholder =>
      'A home chega na Fase 3 do roadmap. Use o atalho no canto para ver o design system.';

  @override
  String get logout => 'Sair';

  @override
  String get designSystem => 'Design system';

  @override
  String get gpsDenied => 'Sem permissão de localização.';

  @override
  String get gpsDeniedForever =>
      'A localização está bloqueada para o app. Ative nas configurações.';

  @override
  String get gpsOff => 'A localização do aparelho está desligada.';

  @override
  String get openSettings => 'Abrir configurações';

  @override
  String rateStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count estrelas',
      one: '1 estrela',
    );
    return '$_temp0';
  }
}

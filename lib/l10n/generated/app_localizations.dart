import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('pt'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In pt, this message translates to:
  /// **'HelpLocal'**
  String get appTitle;

  /// No description provided for @loginTitle.
  ///
  /// In pt, this message translates to:
  /// **'Bem-vindo de volta'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Entre para comparar preços e economizar'**
  String get loginSubtitle;

  /// No description provided for @cpfHint.
  ///
  /// In pt, this message translates to:
  /// **'CPF'**
  String get cpfHint;

  /// No description provided for @passwordHint.
  ///
  /// In pt, this message translates to:
  /// **'Senha'**
  String get passwordHint;

  /// No description provided for @enter.
  ///
  /// In pt, this message translates to:
  /// **'ENTRAR'**
  String get enter;

  /// No description provided for @forgotPassword.
  ///
  /// In pt, this message translates to:
  /// **'Esqueci a senha'**
  String get forgotPassword;

  /// No description provided for @createAccount.
  ///
  /// In pt, this message translates to:
  /// **'Criar conta'**
  String get createAccount;

  /// No description provided for @registerTitle.
  ///
  /// In pt, this message translates to:
  /// **'Criar conta'**
  String get registerTitle;

  /// No description provided for @registerSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Leva menos de um minuto'**
  String get registerSubtitle;

  /// No description provided for @fullNameHint.
  ///
  /// In pt, this message translates to:
  /// **'Nome completo'**
  String get fullNameHint;

  /// No description provided for @emailHint.
  ///
  /// In pt, this message translates to:
  /// **'Email'**
  String get emailHint;

  /// No description provided for @birthDateHint.
  ///
  /// In pt, this message translates to:
  /// **'Data de nascimento'**
  String get birthDateHint;

  /// No description provided for @stateHint.
  ///
  /// In pt, this message translates to:
  /// **'Estado'**
  String get stateHint;

  /// No description provided for @cityHint.
  ///
  /// In pt, this message translates to:
  /// **'Cidade'**
  String get cityHint;

  /// No description provided for @whatsappHint.
  ///
  /// In pt, this message translates to:
  /// **'WhatsApp'**
  String get whatsappHint;

  /// No description provided for @genderHint.
  ///
  /// In pt, this message translates to:
  /// **'Gênero'**
  String get genderHint;

  /// No description provided for @genderFemale.
  ///
  /// In pt, this message translates to:
  /// **'Feminino'**
  String get genderFemale;

  /// No description provided for @genderMale.
  ///
  /// In pt, this message translates to:
  /// **'Masculino'**
  String get genderMale;

  /// No description provided for @genderOther.
  ///
  /// In pt, this message translates to:
  /// **'Outro'**
  String get genderOther;

  /// No description provided for @genderNotSay.
  ///
  /// In pt, this message translates to:
  /// **'Prefiro não dizer'**
  String get genderNotSay;

  /// No description provided for @createPasswordHint.
  ///
  /// In pt, this message translates to:
  /// **'Criar senha'**
  String get createPasswordHint;

  /// No description provided for @confirmPasswordHint.
  ///
  /// In pt, this message translates to:
  /// **'Confirmar senha'**
  String get confirmPasswordHint;

  /// No description provided for @registerButton.
  ///
  /// In pt, this message translates to:
  /// **'CRIAR CONTA'**
  String get registerButton;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In pt, this message translates to:
  /// **'Já tenho conta'**
  String get alreadyHaveAccount;

  /// No description provided for @recoverTitle.
  ///
  /// In pt, this message translates to:
  /// **'Recuperar acesso'**
  String get recoverTitle;

  /// No description provided for @recoverSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Informe seu email, telefone ou CPF. Se existir uma conta, enviaremos um código para o email associado'**
  String get recoverSubtitle;

  /// No description provided for @registeredEmailHint.
  ///
  /// In pt, this message translates to:
  /// **'Email, telefone ou CPF'**
  String get registeredEmailHint;

  /// No description provided for @recoverButton.
  ///
  /// In pt, this message translates to:
  /// **'ENVIAR CÓDIGO'**
  String get recoverButton;

  /// No description provided for @backToLogin.
  ///
  /// In pt, this message translates to:
  /// **'Voltar ao login'**
  String get backToLogin;

  /// No description provided for @otpTitle.
  ///
  /// In pt, this message translates to:
  /// **'Código de verificação'**
  String get otpTitle;

  /// No description provided for @loginIdentifierHint.
  ///
  /// In pt, this message translates to:
  /// **'Email ou telefone'**
  String get loginIdentifierHint;

  /// No description provided for @invalidIdentifier.
  ///
  /// In pt, this message translates to:
  /// **'Email ou telefone inválido'**
  String get invalidIdentifier;

  /// No description provided for @otpSubtitleGeneric.
  ///
  /// In pt, this message translates to:
  /// **'Se existir uma conta, enviamos um código de 6 dígitos para o email associado'**
  String get otpSubtitleGeneric;

  /// No description provided for @otpInvalid.
  ///
  /// In pt, this message translates to:
  /// **'Código inválido ou expirado'**
  String get otpInvalid;

  /// No description provided for @emailUnverifiedBanner.
  ///
  /// In pt, this message translates to:
  /// **'Confirme seu email para avaliar mercados e usar o carrinho.'**
  String get emailUnverifiedBanner;

  /// No description provided for @emailUnverifiedResend.
  ///
  /// In pt, this message translates to:
  /// **'Reenviar'**
  String get emailUnverifiedResend;

  /// No description provided for @emailVerificationSent.
  ///
  /// In pt, this message translates to:
  /// **'Email de confirmação reenviado. Verifique sua caixa de entrada.'**
  String get emailVerificationSent;

  /// No description provided for @fieldPhone.
  ///
  /// In pt, this message translates to:
  /// **'Telefone'**
  String get fieldPhone;

  /// No description provided for @otpResendIn.
  ///
  /// In pt, this message translates to:
  /// **'Reenviar em {seconds}s'**
  String otpResendIn(int seconds);

  /// No description provided for @otpVerify.
  ///
  /// In pt, this message translates to:
  /// **'VERIFICAR'**
  String get otpVerify;

  /// No description provided for @otpResend.
  ///
  /// In pt, this message translates to:
  /// **'Reenviar código'**
  String get otpResend;

  /// No description provided for @otpResent.
  ///
  /// In pt, this message translates to:
  /// **'Código reenviado!'**
  String get otpResent;

  /// No description provided for @newPasswordTitle.
  ///
  /// In pt, this message translates to:
  /// **'Nova senha'**
  String get newPasswordTitle;

  /// No description provided for @newPasswordSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Crie uma senha nova para a sua conta'**
  String get newPasswordSubtitle;

  /// No description provided for @newPasswordHint.
  ///
  /// In pt, this message translates to:
  /// **'Nova senha'**
  String get newPasswordHint;

  /// No description provided for @savePassword.
  ///
  /// In pt, this message translates to:
  /// **'GUARDAR SENHA'**
  String get savePassword;

  /// No description provided for @passwordChanged.
  ///
  /// In pt, this message translates to:
  /// **'Senha alterada com sucesso. Entre com a nova senha.'**
  String get passwordChanged;

  /// No description provided for @requiredField.
  ///
  /// In pt, this message translates to:
  /// **'Campo obrigatório'**
  String get requiredField;

  /// No description provided for @invalidCpf.
  ///
  /// In pt, this message translates to:
  /// **'CPF inválido'**
  String get invalidCpf;

  /// No description provided for @invalidEmail.
  ///
  /// In pt, this message translates to:
  /// **'Email inválido'**
  String get invalidEmail;

  /// No description provided for @invalidBirthDate.
  ///
  /// In pt, this message translates to:
  /// **'Data inválida'**
  String get invalidBirthDate;

  /// No description provided for @invalidPhone.
  ///
  /// In pt, this message translates to:
  /// **'Número inválido'**
  String get invalidPhone;

  /// No description provided for @passwordTooShort.
  ///
  /// In pt, this message translates to:
  /// **'Mínimo de 8 caracteres'**
  String get passwordTooShort;

  /// No description provided for @passwordsDontMatch.
  ///
  /// In pt, this message translates to:
  /// **'As senhas não coincidem'**
  String get passwordsDontMatch;

  /// No description provided for @invalidCode.
  ///
  /// In pt, this message translates to:
  /// **'Código inválido'**
  String get invalidCode;

  /// No description provided for @invalidCredentials.
  ///
  /// In pt, this message translates to:
  /// **'Email/telefone ou senha incorretos'**
  String get invalidCredentials;

  /// No description provided for @retry.
  ///
  /// In pt, this message translates to:
  /// **'Tentar novamente'**
  String get retry;

  /// No description provided for @openNow.
  ///
  /// In pt, this message translates to:
  /// **'Aberto agora'**
  String get openNow;

  /// No description provided for @closedNow.
  ///
  /// In pt, this message translates to:
  /// **'Fechado agora'**
  String get closedNow;

  /// No description provided for @daySun.
  ///
  /// In pt, this message translates to:
  /// **'Dom'**
  String get daySun;

  /// No description provided for @dayMon.
  ///
  /// In pt, this message translates to:
  /// **'Seg'**
  String get dayMon;

  /// No description provided for @dayTue.
  ///
  /// In pt, this message translates to:
  /// **'Ter'**
  String get dayTue;

  /// No description provided for @dayWed.
  ///
  /// In pt, this message translates to:
  /// **'Qua'**
  String get dayWed;

  /// No description provided for @dayThu.
  ///
  /// In pt, this message translates to:
  /// **'Qui'**
  String get dayThu;

  /// No description provided for @dayFri.
  ///
  /// In pt, this message translates to:
  /// **'Sex'**
  String get dayFri;

  /// No description provided for @daySat.
  ///
  /// In pt, this message translates to:
  /// **'Sáb'**
  String get daySat;

  /// No description provided for @emailUnverifiedAction.
  ///
  /// In pt, this message translates to:
  /// **'Reenviar email'**
  String get emailUnverifiedAction;

  /// No description provided for @emailUnverifiedWrite.
  ///
  /// In pt, this message translates to:
  /// **'Confirme seu email para fazer isso.'**
  String get emailUnverifiedWrite;

  /// No description provided for @missingApiConfigTitle.
  ///
  /// In pt, this message translates to:
  /// **'Configuração em falta'**
  String get missingApiConfigTitle;

  /// No description provided for @missingApiConfigBody.
  ///
  /// In pt, this message translates to:
  /// **'Esta build não tem API_BASE_URL. Corra a app com --dart-define=API_BASE_URL=http://localhost/api/v2 (ver README).'**
  String get missingApiConfigBody;

  /// No description provided for @cartSyncError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível sincronizar o carrinho. Tente novamente.'**
  String get cartSyncError;

  /// No description provided for @loadError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível carregar. Verifique a ligação.'**
  String get loadError;

  /// No description provided for @missingItemsCount.
  ///
  /// In pt, this message translates to:
  /// **'{n} itens em falta'**
  String missingItemsCount(int n);

  /// No description provided for @loadMore.
  ///
  /// In pt, this message translates to:
  /// **'Carregar mais'**
  String get loadMore;

  /// No description provided for @marketUnavailableTitle.
  ///
  /// In pt, this message translates to:
  /// **'Estabelecimento indisponível'**
  String get marketUnavailableTitle;

  /// No description provided for @marketUnavailableBody.
  ///
  /// In pt, this message translates to:
  /// **'Este estabelecimento já não está disponível na HelpLocal.'**
  String get marketUnavailableBody;

  /// No description provided for @editData.
  ///
  /// In pt, this message translates to:
  /// **'Editar dados'**
  String get editData;

  /// No description provided for @saveChanges.
  ///
  /// In pt, this message translates to:
  /// **'GUARDAR'**
  String get saveChanges;

  /// No description provided for @profileSaved.
  ///
  /// In pt, this message translates to:
  /// **'Dados actualizados.'**
  String get profileSaved;

  /// No description provided for @useCurrentLocation.
  ///
  /// In pt, this message translates to:
  /// **'Usar a minha localização actual'**
  String get useCurrentLocation;

  /// No description provided for @locationCaptured.
  ///
  /// In pt, this message translates to:
  /// **'Localização capturada.'**
  String get locationCaptured;

  /// No description provided for @pickOnMap.
  ///
  /// In pt, this message translates to:
  /// **'Escolher no mapa'**
  String get pickOnMap;

  /// No description provided for @pickOnMapTitle.
  ///
  /// In pt, this message translates to:
  /// **'Escolher localização'**
  String get pickOnMapTitle;

  /// No description provided for @pickOnMapHint.
  ///
  /// In pt, this message translates to:
  /// **'Arraste o mapa até o pino ficar sobre o local pretendido.'**
  String get pickOnMapHint;

  /// No description provided for @confirmLocation.
  ///
  /// In pt, this message translates to:
  /// **'CONFIRMAR LOCALIZAÇÃO'**
  String get confirmLocation;

  /// No description provided for @compareNear.
  ///
  /// In pt, this message translates to:
  /// **'Comparar perto de'**
  String get compareNear;

  /// No description provided for @compareNearShort.
  ///
  /// In pt, this message translates to:
  /// **'Perto de'**
  String get compareNearShort;

  /// No description provided for @compareNearCurrent.
  ///
  /// In pt, this message translates to:
  /// **'Localização actual'**
  String get compareNearCurrent;

  /// No description provided for @compareNearAddress.
  ///
  /// In pt, this message translates to:
  /// **'Minha morada'**
  String get compareNearAddress;

  /// No description provided for @compareNearPicked.
  ///
  /// In pt, this message translates to:
  /// **'Ponto no mapa'**
  String get compareNearPicked;

  /// No description provided for @locationStale.
  ///
  /// In pt, this message translates to:
  /// **'A morada mudou, mas a localização guardada ainda é a da morada anterior. Actualize-a para os mercados serem ordenados pela nova morada.'**
  String get locationStale;

  /// No description provided for @locationUnavailable.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível obter a localização.'**
  String get locationUnavailable;

  /// No description provided for @fieldStreet.
  ///
  /// In pt, this message translates to:
  /// **'Rua'**
  String get fieldStreet;

  /// No description provided for @fieldNumber.
  ///
  /// In pt, this message translates to:
  /// **'Número'**
  String get fieldNumber;

  /// No description provided for @fieldDistrict.
  ///
  /// In pt, this message translates to:
  /// **'Bairro'**
  String get fieldDistrict;

  /// No description provided for @fieldCep.
  ///
  /// In pt, this message translates to:
  /// **'CEP'**
  String get fieldCep;

  /// No description provided for @emailNotEditable.
  ///
  /// In pt, this message translates to:
  /// **'O email não pode ser alterado.'**
  String get emailNotEditable;

  /// No description provided for @changePasswordTitle.
  ///
  /// In pt, this message translates to:
  /// **'Alterar senha'**
  String get changePasswordTitle;

  /// No description provided for @currentPasswordHint.
  ///
  /// In pt, this message translates to:
  /// **'Senha actual'**
  String get currentPasswordHint;

  /// No description provided for @newPasswordFieldHint.
  ///
  /// In pt, this message translates to:
  /// **'Nova senha'**
  String get newPasswordFieldHint;

  /// No description provided for @wrongCurrentPassword.
  ///
  /// In pt, this message translates to:
  /// **'Senha actual incorrecta.'**
  String get wrongCurrentPassword;

  /// No description provided for @passwordChangedOk.
  ///
  /// In pt, this message translates to:
  /// **'Senha alterada com sucesso.'**
  String get passwordChangedOk;

  /// No description provided for @connectionError.
  ///
  /// In pt, this message translates to:
  /// **'Sem ligação à internet. Tente novamente.'**
  String get connectionError;

  /// No description provided for @invalidCep.
  ///
  /// In pt, this message translates to:
  /// **'CEP inválido'**
  String get invalidCep;

  /// No description provided for @genericError.
  ///
  /// In pt, this message translates to:
  /// **'Algo correu mal. Tente novamente.'**
  String get genericError;

  /// No description provided for @orDivider.
  ///
  /// In pt, this message translates to:
  /// **'ou'**
  String get orDivider;

  /// No description provided for @socialComingSoon.
  ///
  /// In pt, this message translates to:
  /// **'Login social disponível em breve'**
  String get socialComingSoon;

  /// No description provided for @navHome.
  ///
  /// In pt, this message translates to:
  /// **'Início'**
  String get navHome;

  /// No description provided for @navPlaces.
  ///
  /// In pt, this message translates to:
  /// **'Locais'**
  String get navPlaces;

  /// No description provided for @navSearch.
  ///
  /// In pt, this message translates to:
  /// **'Pesquisar'**
  String get navSearch;

  /// No description provided for @navCart.
  ///
  /// In pt, this message translates to:
  /// **'Compras'**
  String get navCart;

  /// No description provided for @navAlerts.
  ///
  /// In pt, this message translates to:
  /// **'Notificações'**
  String get navAlerts;

  /// No description provided for @shortcutProducts.
  ///
  /// In pt, this message translates to:
  /// **'Produtos'**
  String get shortcutProducts;

  /// No description provided for @shortcutFuel.
  ///
  /// In pt, this message translates to:
  /// **'Combustível'**
  String get shortcutFuel;

  /// No description provided for @nearbyMarkets.
  ///
  /// In pt, this message translates to:
  /// **'Mercados perto de você'**
  String get nearbyMarkets;

  /// No description provided for @searchProductsHint.
  ///
  /// In pt, this message translates to:
  /// **'Pesquisar produtos'**
  String get searchProductsHint;

  /// No description provided for @lastSearches.
  ///
  /// In pt, this message translates to:
  /// **'Últimas pesquisas'**
  String get lastSearches;

  /// No description provided for @clearHistory.
  ///
  /// In pt, this message translates to:
  /// **'Limpar histórico'**
  String get clearHistory;

  /// No description provided for @allCategories.
  ///
  /// In pt, this message translates to:
  /// **'Tudo'**
  String get allCategories;

  /// No description provided for @noResultsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum produto encontrado'**
  String get noResultsTitle;

  /// No description provided for @noResultsBody.
  ///
  /// In pt, this message translates to:
  /// **'Tente outro termo ou leia o código de barras.'**
  String get noResultsBody;

  /// No description provided for @fromPrice.
  ///
  /// In pt, this message translates to:
  /// **'desde {price}'**
  String fromPrice(String price);

  /// No description provided for @addedToCart.
  ///
  /// In pt, this message translates to:
  /// **'{product} adicionado ao carrinho'**
  String addedToCart(String product);

  /// No description provided for @agoMinutes.
  ///
  /// In pt, this message translates to:
  /// **'{n} min'**
  String agoMinutes(int n);

  /// No description provided for @agoHours.
  ///
  /// In pt, this message translates to:
  /// **'{n} h'**
  String agoHours(int n);

  /// No description provided for @agoDays.
  ///
  /// In pt, this message translates to:
  /// **'{n} dias'**
  String agoDays(int n);

  /// No description provided for @pricesFreshness.
  ///
  /// In pt, this message translates to:
  /// **'Preços atualizados há {ago}'**
  String pricesFreshness(String ago);

  /// No description provided for @actionCall.
  ///
  /// In pt, this message translates to:
  /// **'Ligar'**
  String get actionCall;

  /// No description provided for @actionDirections.
  ///
  /// In pt, this message translates to:
  /// **'Como chegar'**
  String get actionDirections;

  /// No description provided for @actionShare.
  ///
  /// In pt, this message translates to:
  /// **'Partilhar'**
  String get actionShare;

  /// No description provided for @pricesAtMarket.
  ///
  /// In pt, this message translates to:
  /// **'Preços neste mercado'**
  String get pricesAtMarket;

  /// No description provided for @searchInMarketHint.
  ///
  /// In pt, this message translates to:
  /// **'Pesquisar neste mercado'**
  String get searchInMarketHint;

  /// No description provided for @mapMarketsChip.
  ///
  /// In pt, this message translates to:
  /// **'Mercados'**
  String get mapMarketsChip;

  /// No description provided for @mapStationsChip.
  ///
  /// In pt, this message translates to:
  /// **'Postos'**
  String get mapStationsChip;

  /// No description provided for @mapNothingVisible.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum estabelecimento com estes filtros.'**
  String get mapNothingVisible;

  /// No description provided for @detailPickCompare.
  ///
  /// In pt, this message translates to:
  /// **'Seleccione os itens no carrinho e toque em COMPARAR para ver os mercados aqui.'**
  String get detailPickCompare;

  /// No description provided for @detailPickSetting.
  ///
  /// In pt, this message translates to:
  /// **'Escolha uma opção à esquerda.'**
  String get detailPickSetting;

  /// No description provided for @detailNotifSettings.
  ///
  /// In pt, this message translates to:
  /// **'As preferências de notificações aparecem aqui.'**
  String get detailNotifSettings;

  /// No description provided for @useMyLocation.
  ///
  /// In pt, this message translates to:
  /// **'Usar minha localização'**
  String get useMyLocation;

  /// No description provided for @stopMyLocation.
  ///
  /// In pt, this message translates to:
  /// **'Parar de seguir minha localização'**
  String get stopMyLocation;

  /// No description provided for @locationDenied.
  ///
  /// In pt, this message translates to:
  /// **'Sem permissão de localização — usando seu endereço'**
  String get locationDenied;

  /// No description provided for @mapTools.
  ///
  /// In pt, this message translates to:
  /// **'Ferramentas do mapa'**
  String get mapTools;

  /// No description provided for @mapZoomIn.
  ///
  /// In pt, this message translates to:
  /// **'Aproximar'**
  String get mapZoomIn;

  /// No description provided for @mapZoomOut.
  ///
  /// In pt, this message translates to:
  /// **'Afastar'**
  String get mapZoomOut;

  /// No description provided for @mapRecenter.
  ///
  /// In pt, this message translates to:
  /// **'Recentrar'**
  String get mapRecenter;

  /// No description provided for @mapSearch.
  ///
  /// In pt, this message translates to:
  /// **'Pesquisar no mapa'**
  String get mapSearch;

  /// No description provided for @mapSearchHint.
  ///
  /// In pt, this message translates to:
  /// **'Nome do mercado ou posto'**
  String get mapSearchHint;

  /// No description provided for @mapSearchEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum estabelecimento encontrado'**
  String get mapSearchEmpty;

  /// No description provided for @mapSatellite.
  ///
  /// In pt, this message translates to:
  /// **'Satélite'**
  String get mapSatellite;

  /// No description provided for @mapNormal.
  ///
  /// In pt, this message translates to:
  /// **'Mapa normal'**
  String get mapNormal;

  /// No description provided for @mapTraffic.
  ///
  /// In pt, this message translates to:
  /// **'Trânsito (em breve)'**
  String get mapTraffic;

  /// No description provided for @routeButton.
  ///
  /// In pt, this message translates to:
  /// **'Rota'**
  String get routeButton;

  /// No description provided for @viewProfile.
  ///
  /// In pt, this message translates to:
  /// **'Ver perfil'**
  String get viewProfile;

  /// No description provided for @routeError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível calcular a rota'**
  String get routeError;

  /// No description provided for @routeSummary.
  ///
  /// In pt, this message translates to:
  /// **'{km} km · {min} min de carro'**
  String routeSummary(String km, int min);

  /// No description provided for @sortByName.
  ///
  /// In pt, this message translates to:
  /// **'Nome (A–Z)'**
  String get sortByName;

  /// No description provided for @sortCheapest.
  ///
  /// In pt, this message translates to:
  /// **'Menor preço'**
  String get sortCheapest;

  /// No description provided for @sortExpensive.
  ///
  /// In pt, this message translates to:
  /// **'Maior preço'**
  String get sortExpensive;

  /// No description provided for @onlyBestHere.
  ///
  /// In pt, this message translates to:
  /// **'Mais baratos aqui'**
  String get onlyBestHere;

  /// No description provided for @fuelAtStation.
  ///
  /// In pt, this message translates to:
  /// **'Combustíveis neste posto'**
  String get fuelAtStation;

  /// No description provided for @rateMarket.
  ///
  /// In pt, this message translates to:
  /// **'Avaliar'**
  String get rateMarket;

  /// No description provided for @rateSheetTitle.
  ///
  /// In pt, this message translates to:
  /// **'Avaliar {name}'**
  String rateSheetTitle(String name);

  /// No description provided for @sendRating.
  ///
  /// In pt, this message translates to:
  /// **'ENVIAR AVALIAÇÃO'**
  String get sendRating;

  /// No description provided for @thanksRating.
  ///
  /// In pt, this message translates to:
  /// **'Obrigado pela sua avaliação!'**
  String get thanksRating;

  /// No description provided for @yourRating.
  ///
  /// In pt, this message translates to:
  /// **'Sua avaliação: {n} de 5'**
  String yourRating(int n);

  /// No description provided for @featureComingSoon.
  ///
  /// In pt, this message translates to:
  /// **'Disponível em breve'**
  String get featureComingSoon;

  /// No description provided for @timeAgo.
  ///
  /// In pt, this message translates to:
  /// **'há {ago}'**
  String timeAgo(String ago);

  /// No description provided for @notifClearAll.
  ///
  /// In pt, this message translates to:
  /// **'Limpar notificações ({n})'**
  String notifClearAll(int n);

  /// No description provided for @notifEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Não há notificações por aqui!'**
  String get notifEmpty;

  /// No description provided for @notifDelete.
  ///
  /// In pt, this message translates to:
  /// **'Apagar'**
  String get notifDelete;

  /// No description provided for @notifSettingsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Permissões de notificações'**
  String get notifSettingsTitle;

  /// No description provided for @notifNewFeatures.
  ///
  /// In pt, this message translates to:
  /// **'Avisos sobre novos recursos'**
  String get notifNewFeatures;

  /// No description provided for @notifNewsletter.
  ///
  /// In pt, this message translates to:
  /// **'Informativo HelpLocal'**
  String get notifNewsletter;

  /// No description provided for @notifOffers.
  ///
  /// In pt, this message translates to:
  /// **'Avisos sobre ofertas e promoções'**
  String get notifOffers;

  /// No description provided for @notifRewards.
  ///
  /// In pt, this message translates to:
  /// **'Recompensas HelpLocal'**
  String get notifRewards;

  /// No description provided for @notifSounds.
  ///
  /// In pt, this message translates to:
  /// **'Sons de notificação'**
  String get notifSounds;

  /// No description provided for @pushDeviceToggle.
  ///
  /// In pt, this message translates to:
  /// **'Notificações neste dispositivo'**
  String get pushDeviceToggle;

  /// No description provided for @pushStatusOn.
  ///
  /// In pt, this message translates to:
  /// **'Activas'**
  String get pushStatusOn;

  /// No description provided for @pushStatusOff.
  ///
  /// In pt, this message translates to:
  /// **'Desligadas'**
  String get pushStatusOff;

  /// No description provided for @pushStatusDenied.
  ///
  /// In pt, this message translates to:
  /// **'Recusadas nas definições do telemóvel'**
  String get pushStatusDenied;

  /// No description provided for @pushStatusUnsupported.
  ///
  /// In pt, this message translates to:
  /// **'Indisponível neste dispositivo'**
  String get pushStatusUnsupported;

  /// No description provided for @pushOpenSettings.
  ///
  /// In pt, this message translates to:
  /// **'Abrir definições'**
  String get pushOpenSettings;

  /// No description provided for @pushCategories.
  ///
  /// In pt, this message translates to:
  /// **'CATEGORIAS'**
  String get pushCategories;

  /// No description provided for @pushCategoriesHint.
  ///
  /// In pt, this message translates to:
  /// **'Sem push até activar acima. As categorias continuam a valer para a lista de notificações.'**
  String get pushCategoriesHint;

  /// No description provided for @pushRegisterError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível activar as notificações. Tente novamente.'**
  String get pushRegisterError;

  /// No description provided for @profileTitle.
  ///
  /// In pt, this message translates to:
  /// **'Perfil'**
  String get profileTitle;

  /// No description provided for @myData.
  ///
  /// In pt, this message translates to:
  /// **'Meus dados'**
  String get myData;

  /// No description provided for @myAddresses.
  ///
  /// In pt, this message translates to:
  /// **'Meus endereços'**
  String get myAddresses;

  /// No description provided for @changePassword.
  ///
  /// In pt, this message translates to:
  /// **'Alterar senha'**
  String get changePassword;

  /// No description provided for @shareApp.
  ///
  /// In pt, this message translates to:
  /// **'Compartilhar app'**
  String get shareApp;

  /// No description provided for @language.
  ///
  /// In pt, this message translates to:
  /// **'Idioma'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In pt, this message translates to:
  /// **'Sistema'**
  String get languageSystem;

  /// No description provided for @languagePt.
  ///
  /// In pt, this message translates to:
  /// **'Português'**
  String get languagePt;

  /// No description provided for @languageEn.
  ///
  /// In pt, this message translates to:
  /// **'English'**
  String get languageEn;

  /// No description provided for @rateApp.
  ///
  /// In pt, this message translates to:
  /// **'Avalie a HelpLocal'**
  String get rateApp;

  /// No description provided for @suggestions.
  ///
  /// In pt, this message translates to:
  /// **'Sugestões'**
  String get suggestions;

  /// No description provided for @faq.
  ///
  /// In pt, this message translates to:
  /// **'Perguntas e respostas'**
  String get faq;

  /// No description provided for @contactUs.
  ///
  /// In pt, this message translates to:
  /// **'Fale conosco'**
  String get contactUs;

  /// No description provided for @policies.
  ///
  /// In pt, this message translates to:
  /// **'Políticas de uso e privacidade'**
  String get policies;

  /// No description provided for @about.
  ///
  /// In pt, this message translates to:
  /// **'Sobre'**
  String get about;

  /// No description provided for @aboutBody.
  ///
  /// In pt, this message translates to:
  /// **'Compare preços em mercados e postos da sua região e economize em cada compra.'**
  String get aboutBody;

  /// No description provided for @versionLabel.
  ///
  /// In pt, this message translates to:
  /// **'Versão {v}'**
  String versionLabel(String v);

  /// No description provided for @signOut.
  ///
  /// In pt, this message translates to:
  /// **'Sair do aplicativo'**
  String get signOut;

  /// No description provided for @signOutConfirm.
  ///
  /// In pt, this message translates to:
  /// **'Deseja sair da sua conta?'**
  String get signOutConfirm;

  /// No description provided for @cancel.
  ///
  /// In pt, this message translates to:
  /// **'Cancelar'**
  String get cancel;

  /// No description provided for @fieldName.
  ///
  /// In pt, this message translates to:
  /// **'Nome'**
  String get fieldName;

  /// No description provided for @fieldEmail.
  ///
  /// In pt, this message translates to:
  /// **'Email'**
  String get fieldEmail;

  /// No description provided for @fieldBirthDate.
  ///
  /// In pt, this message translates to:
  /// **'Data de nascimento'**
  String get fieldBirthDate;

  /// No description provided for @fieldLocation.
  ///
  /// In pt, this message translates to:
  /// **'Cidade/UF'**
  String get fieldLocation;

  /// No description provided for @fieldWhatsapp.
  ///
  /// In pt, this message translates to:
  /// **'WhatsApp'**
  String get fieldWhatsapp;

  /// No description provided for @fieldGender.
  ///
  /// In pt, this message translates to:
  /// **'Gênero'**
  String get fieldGender;

  /// No description provided for @cartEmptyTitle.
  ///
  /// In pt, this message translates to:
  /// **'Seu carrinho está vazio'**
  String get cartEmptyTitle;

  /// No description provided for @cartEmptyBody.
  ///
  /// In pt, this message translates to:
  /// **'Pesquise produtos e adicione ao carrinho para comparar preços entre os mercados.'**
  String get cartEmptyBody;

  /// No description provided for @goSearchProducts.
  ///
  /// In pt, this message translates to:
  /// **'PESQUISAR PRODUTOS'**
  String get goSearchProducts;

  /// No description provided for @selectAll.
  ///
  /// In pt, this message translates to:
  /// **'Tudo'**
  String get selectAll;

  /// No description provided for @totalItemsLabel.
  ///
  /// In pt, this message translates to:
  /// **'Total: {count} itens'**
  String totalItemsLabel(int count);

  /// No description provided for @compareButton.
  ///
  /// In pt, this message translates to:
  /// **'COMPARAR'**
  String get compareButton;

  /// No description provided for @compareTitle.
  ///
  /// In pt, this message translates to:
  /// **'Comparação'**
  String get compareTitle;

  /// No description provided for @compareSummary.
  ///
  /// In pt, this message translates to:
  /// **'{items} itens comparados em {markets} mercados'**
  String compareSummary(int items, int markets);

  /// No description provided for @youSave.
  ///
  /// In pt, this message translates to:
  /// **'Você economiza {amount} escolhendo o mais barato'**
  String youSave(String amount);

  /// No description provided for @bestLabel.
  ///
  /// In pt, this message translates to:
  /// **'MAIS BARATO'**
  String get bestLabel;

  /// No description provided for @compareHistoryButton.
  ///
  /// In pt, this message translates to:
  /// **'Histórico de comparações ({count})'**
  String compareHistoryButton(int count);

  /// No description provided for @compareHistoryTitle.
  ///
  /// In pt, this message translates to:
  /// **'Histórico de comparações'**
  String get compareHistoryTitle;

  /// No description provided for @compareHistoryEntry.
  ///
  /// In pt, this message translates to:
  /// **'{items} itens · melhor: {market} · {total}'**
  String compareHistoryEntry(int items, String market, String total);

  /// No description provided for @scanTitle.
  ///
  /// In pt, this message translates to:
  /// **'Ler código de barras'**
  String get scanTitle;

  /// No description provided for @scanHint.
  ///
  /// In pt, this message translates to:
  /// **'Aponte para o código de barras do produto'**
  String get scanHint;

  /// No description provided for @underConstructionTitle.
  ///
  /// In pt, this message translates to:
  /// **'Em construção'**
  String get underConstructionTitle;

  /// No description provided for @underConstructionBody.
  ///
  /// In pt, this message translates to:
  /// **'Este ecrã chega numa próxima fase do roadmap.'**
  String get underConstructionBody;

  /// No description provided for @homeTitle.
  ///
  /// In pt, this message translates to:
  /// **'Início'**
  String get homeTitle;

  /// No description provided for @homeWelcome.
  ///
  /// In pt, this message translates to:
  /// **'Olá, {name}!'**
  String homeWelcome(String name);

  /// No description provided for @homePlaceholder.
  ///
  /// In pt, this message translates to:
  /// **'A home chega na Fase 3 do roadmap. Use o atalho no canto para ver o design system.'**
  String get homePlaceholder;

  /// No description provided for @logout.
  ///
  /// In pt, this message translates to:
  /// **'Sair'**
  String get logout;

  /// No description provided for @designSystem.
  ///
  /// In pt, this message translates to:
  /// **'Design system'**
  String get designSystem;

  /// No description provided for @gpsDenied.
  ///
  /// In pt, this message translates to:
  /// **'Sem permissão de localização.'**
  String get gpsDenied;

  /// No description provided for @gpsDeniedForever.
  ///
  /// In pt, this message translates to:
  /// **'A localização está bloqueada para o app. Ative nas configurações.'**
  String get gpsDeniedForever;

  /// No description provided for @gpsOff.
  ///
  /// In pt, this message translates to:
  /// **'A localização do aparelho está desligada.'**
  String get gpsOff;

  /// No description provided for @openSettings.
  ///
  /// In pt, this message translates to:
  /// **'Abrir configurações'**
  String get openSettings;

  /// No description provided for @rateStars.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 estrela} other{{count} estrelas}}'**
  String rateStars(int count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

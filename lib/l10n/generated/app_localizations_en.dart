// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'HelpLocal';

  @override
  String get loginTitle => 'Welcome back';

  @override
  String get loginSubtitle => 'Sign in to compare prices and save';

  @override
  String get cpfHint => 'CPF';

  @override
  String get passwordHint => 'Password';

  @override
  String get enter => 'SIGN IN';

  @override
  String get forgotPassword => 'Forgot password';

  @override
  String get createAccount => 'Create account';

  @override
  String get registerTitle => 'Create account';

  @override
  String get registerSubtitle => 'It takes less than a minute';

  @override
  String get fullNameHint => 'Full name';

  @override
  String get emailHint => 'Email';

  @override
  String get birthDateHint => 'Date of birth';

  @override
  String get stateHint => 'State';

  @override
  String get cityHint => 'City';

  @override
  String get whatsappHint => 'WhatsApp';

  @override
  String get genderHint => 'Gender';

  @override
  String get genderFemale => 'Female';

  @override
  String get genderMale => 'Male';

  @override
  String get genderOther => 'Other';

  @override
  String get genderNotSay => 'Prefer not to say';

  @override
  String get createPasswordHint => 'Create password';

  @override
  String get confirmPasswordHint => 'Confirm password';

  @override
  String get registerButton => 'CREATE ACCOUNT';

  @override
  String get alreadyHaveAccount => 'I already have an account';

  @override
  String get recoverTitle => 'Recover access';

  @override
  String get recoverSubtitle =>
      'Enter your email, phone or CPF. If an account exists, we will send a code to the associated email';

  @override
  String get registeredEmailHint => 'Email, phone or CPF';

  @override
  String get recoverButton => 'SEND CODE';

  @override
  String get backToLogin => 'Back to sign in';

  @override
  String get otpTitle => 'Verification code';

  @override
  String get loginIdentifierHint => 'Email or phone';

  @override
  String get invalidIdentifier => 'Invalid email or phone';

  @override
  String get otpSubtitleGeneric =>
      'If an account exists, we sent a 6-digit code to the associated email';

  @override
  String get otpInvalid => 'Invalid or expired code';

  @override
  String get emailUnverifiedBanner =>
      'Confirm your email to rate markets and use the cart.';

  @override
  String get emailUnverifiedResend => 'Resend';

  @override
  String get emailVerificationSent =>
      'Confirmation email sent again. Check your inbox.';

  @override
  String get fieldPhone => 'Phone';

  @override
  String otpResendIn(int seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String get otpVerify => 'VERIFY';

  @override
  String get otpResend => 'Resend code';

  @override
  String get otpResent => 'Code sent again!';

  @override
  String get newPasswordTitle => 'New password';

  @override
  String get newPasswordSubtitle => 'Create a new password for your account';

  @override
  String get newPasswordHint => 'New password';

  @override
  String get savePassword => 'SAVE PASSWORD';

  @override
  String get passwordChanged =>
      'Password changed successfully. Sign in with your new password.';

  @override
  String get requiredField => 'Required field';

  @override
  String get invalidCpf => 'Invalid CPF';

  @override
  String get invalidEmail => 'Invalid email';

  @override
  String get invalidBirthDate => 'Invalid date';

  @override
  String get invalidPhone => 'Invalid number';

  @override
  String get passwordTooShort => 'At least 8 characters';

  @override
  String get passwordsDontMatch => 'Passwords don\'t match';

  @override
  String get invalidCode => 'Invalid code';

  @override
  String get invalidCredentials => 'Incorrect email/phone or password';

  @override
  String get retry => 'Try again';

  @override
  String get openNow => 'Open now';

  @override
  String get closedNow => 'Closed now';

  @override
  String get daySun => 'Sun';

  @override
  String get dayMon => 'Mon';

  @override
  String get dayTue => 'Tue';

  @override
  String get dayWed => 'Wed';

  @override
  String get dayThu => 'Thu';

  @override
  String get dayFri => 'Fri';

  @override
  String get daySat => 'Sat';

  @override
  String get emailUnverifiedAction => 'Resend email';

  @override
  String get emailUnverifiedWrite => 'Confirm your email to do this.';

  @override
  String get missingApiConfigTitle => 'Missing configuration';

  @override
  String get missingApiConfigBody =>
      'This build has no API_BASE_URL. Run the app with --dart-define=API_BASE_URL=http://localhost/api/v2 (see README).';

  @override
  String get cartSyncError => 'Could not sync the cart. Please try again.';

  @override
  String get loadError => 'Could not load. Check your connection.';

  @override
  String missingItemsCount(int n) {
    return '$n missing items';
  }

  @override
  String get loadMore => 'Load more';

  @override
  String get marketUnavailableTitle => 'Place unavailable';

  @override
  String get marketUnavailableBody =>
      'This place is no longer available on HelpLocal.';

  @override
  String get editData => 'Edit details';

  @override
  String get saveChanges => 'SAVE';

  @override
  String get profileSaved => 'Details updated.';

  @override
  String get useCurrentLocation => 'Use my current location';

  @override
  String get locationCaptured => 'Location captured.';

  @override
  String get pickOnMap => 'Pick on the map';

  @override
  String get pickOnMapTitle => 'Choose location';

  @override
  String get pickOnMapHint =>
      'Drag the map until the pin sits on the place you want.';

  @override
  String get confirmLocation => 'CONFIRM LOCATION';

  @override
  String get compareNear => 'Compare near';

  @override
  String get compareNearShort => 'Near';

  @override
  String get compareNearCurrent => 'Current location';

  @override
  String get compareNearAddress => 'My address';

  @override
  String get compareNearPicked => 'Point on map';

  @override
  String get locationStale =>
      'Your address changed, but the saved location is still the old one. Update it so markets are sorted from your new address.';

  @override
  String get locationUnavailable => 'Could not get your location.';

  @override
  String get fieldStreet => 'Street';

  @override
  String get fieldNumber => 'Number';

  @override
  String get fieldDistrict => 'District';

  @override
  String get fieldCep => 'Postal code';

  @override
  String get emailNotEditable => 'Email cannot be changed.';

  @override
  String get changePasswordTitle => 'Change password';

  @override
  String get currentPasswordHint => 'Current password';

  @override
  String get newPasswordFieldHint => 'New password';

  @override
  String get wrongCurrentPassword => 'Current password is incorrect.';

  @override
  String get passwordChangedOk => 'Password changed successfully.';

  @override
  String get connectionError => 'No internet connection. Please try again.';

  @override
  String get invalidCep => 'Invalid postal code';

  @override
  String get genericError => 'Something went wrong. Please try again.';

  @override
  String get orDivider => 'or';

  @override
  String get socialComingSoon => 'Social sign-in coming soon';

  @override
  String get navHome => 'Home';

  @override
  String get navPlaces => 'Places';

  @override
  String get navSearch => 'Search';

  @override
  String get navCart => 'Cart';

  @override
  String get navAlerts => 'Alerts';

  @override
  String get shortcutProducts => 'Products';

  @override
  String get shortcutFuel => 'Fuel';

  @override
  String get nearbyMarkets => 'Markets near you';

  @override
  String get searchProductsHint => 'Search products';

  @override
  String get lastSearches => 'Recent searches';

  @override
  String get clearHistory => 'Clear history';

  @override
  String get allCategories => 'All';

  @override
  String get noResultsTitle => 'No products found';

  @override
  String get noResultsBody => 'Try another term or scan the barcode.';

  @override
  String fromPrice(String price) {
    return 'from $price';
  }

  @override
  String addedToCart(String product) {
    return '$product added to cart';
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
    return '$n days';
  }

  @override
  String pricesFreshness(String ago) {
    return 'Prices updated $ago ago';
  }

  @override
  String get actionCall => 'Call';

  @override
  String get actionDirections => 'Directions';

  @override
  String get actionShare => 'Share';

  @override
  String get pricesAtMarket => 'Prices at this market';

  @override
  String get searchInMarketHint => 'Search this market';

  @override
  String get mapMarketsChip => 'Markets';

  @override
  String get mapStationsChip => 'Stations';

  @override
  String get mapNothingVisible => 'No places match these filters.';

  @override
  String get detailPickCompare =>
      'Select items in the cart and tap COMPARE to see the markets here.';

  @override
  String get detailPickSetting => 'Choose an option on the left.';

  @override
  String get detailNotifSettings => 'Notification preferences show up here.';

  @override
  String get useMyLocation => 'Use my location';

  @override
  String get stopMyLocation => 'Stop following my location';

  @override
  String get locationDenied =>
      'Location permission denied — using your address';

  @override
  String get mapTools => 'Map tools';

  @override
  String get mapZoomIn => 'Zoom in';

  @override
  String get mapZoomOut => 'Zoom out';

  @override
  String get mapRecenter => 'Recenter';

  @override
  String get mapSearch => 'Search the map';

  @override
  String get mapSearchHint => 'Market or station name';

  @override
  String get mapSearchEmpty => 'No place found';

  @override
  String get mapSatellite => 'Satellite';

  @override
  String get mapNormal => 'Standard map';

  @override
  String get mapTraffic => 'Traffic (coming soon)';

  @override
  String get routeButton => 'Route';

  @override
  String get viewProfile => 'View profile';

  @override
  String get routeError => 'Could not calculate the route';

  @override
  String routeSummary(String km, int min) {
    return '$km km · $min min by car';
  }

  @override
  String get sortByName => 'Name (A–Z)';

  @override
  String get sortCheapest => 'Lowest price';

  @override
  String get sortExpensive => 'Highest price';

  @override
  String get onlyBestHere => 'Cheapest here';

  @override
  String get fuelAtStation => 'Fuel at this station';

  @override
  String get rateMarket => 'Rate';

  @override
  String rateSheetTitle(String name) {
    return 'Rate $name';
  }

  @override
  String get sendRating => 'SUBMIT RATING';

  @override
  String get thanksRating => 'Thanks for your rating!';

  @override
  String yourRating(int n) {
    return 'Your rating: $n of 5';
  }

  @override
  String get featureComingSoon => 'Coming soon';

  @override
  String timeAgo(String ago) {
    return '$ago ago';
  }

  @override
  String notifClearAll(int n) {
    return 'Clear notifications ($n)';
  }

  @override
  String get notifEmpty => 'No notifications here!';

  @override
  String get notifDelete => 'Delete';

  @override
  String get notifSettingsTitle => 'Notification permissions';

  @override
  String get notifNewFeatures => 'New feature announcements';

  @override
  String get notifNewsletter => 'HelpLocal newsletter';

  @override
  String get notifOffers => 'Deals and promotions';

  @override
  String get notifRewards => 'HelpLocal rewards';

  @override
  String get notifSounds => 'Notification sounds';

  @override
  String get pushDeviceToggle => 'Notifications on this device';

  @override
  String get pushStatusOn => 'On';

  @override
  String get pushStatusOff => 'Off';

  @override
  String get pushStatusDenied => 'Blocked in your phone settings';

  @override
  String get pushStatusUnsupported => 'Not available on this device';

  @override
  String get pushOpenSettings => 'Open settings';

  @override
  String get pushCategories => 'CATEGORIES';

  @override
  String get pushCategoriesHint =>
      'No push until you turn it on above. Categories still apply to the notifications list.';

  @override
  String get pushRegisterError =>
      'Couldn\'t turn notifications on. Please try again.';

  @override
  String get profileTitle => 'Profile';

  @override
  String get myData => 'My data';

  @override
  String get myAddresses => 'My addresses';

  @override
  String get changePassword => 'Change password';

  @override
  String get shareApp => 'Share app';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System';

  @override
  String get languagePt => 'Português';

  @override
  String get languageEn => 'English';

  @override
  String get rateApp => 'Rate HelpLocal';

  @override
  String get suggestions => 'Suggestions';

  @override
  String get faq => 'FAQ';

  @override
  String get contactUs => 'Contact us';

  @override
  String get policies => 'Terms of use and privacy';

  @override
  String get about => 'About';

  @override
  String get aboutBody =>
      'Compare prices across local markets and fuel stations and save on every purchase.';

  @override
  String versionLabel(String v) {
    return 'Version $v';
  }

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutConfirm => 'Do you want to sign out?';

  @override
  String get cancel => 'Cancel';

  @override
  String get fieldName => 'Name';

  @override
  String get fieldEmail => 'Email';

  @override
  String get fieldBirthDate => 'Date of birth';

  @override
  String get fieldLocation => 'City/State';

  @override
  String get fieldWhatsapp => 'WhatsApp';

  @override
  String get fieldGender => 'Gender';

  @override
  String get cartEmptyTitle => 'Your cart is empty';

  @override
  String get cartEmptyBody =>
      'Search for products and add them to compare prices across markets.';

  @override
  String get goSearchProducts => 'SEARCH PRODUCTS';

  @override
  String get selectAll => 'All';

  @override
  String totalItemsLabel(int count) {
    return 'Total: $count items';
  }

  @override
  String get compareButton => 'COMPARE';

  @override
  String get compareTitle => 'Comparison';

  @override
  String compareSummary(int items, int markets) {
    return '$items items compared across $markets markets';
  }

  @override
  String youSave(String amount) {
    return 'You save $amount by choosing the cheapest';
  }

  @override
  String get bestLabel => 'CHEAPEST';

  @override
  String compareHistoryButton(int count) {
    return 'Comparison history ($count)';
  }

  @override
  String get compareHistoryTitle => 'Comparison history';

  @override
  String compareHistoryEntry(int items, String market, String total) {
    return '$items items · best: $market · $total';
  }

  @override
  String get scanTitle => 'Scan barcode';

  @override
  String get scanHint => 'Point at the product barcode';

  @override
  String get underConstructionTitle => 'Under construction';

  @override
  String get underConstructionBody =>
      'This screen arrives in an upcoming roadmap phase.';

  @override
  String get homeTitle => 'Home';

  @override
  String homeWelcome(String name) {
    return 'Hi, $name!';
  }

  @override
  String get homePlaceholder =>
      'The home screen arrives in Phase 3 of the roadmap. Use the corner shortcut to open the design system.';

  @override
  String get logout => 'Sign out';

  @override
  String get designSystem => 'Design system';

  @override
  String get gpsDenied => 'Location permission denied.';

  @override
  String get gpsDeniedForever =>
      'Location is blocked for this app. Enable it in settings.';

  @override
  String get gpsOff => 'Device location is turned off.';

  @override
  String get openSettings => 'Open settings';

  @override
  String rateStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stars',
      one: '1 star',
    );
    return '$_temp0';
  }
}

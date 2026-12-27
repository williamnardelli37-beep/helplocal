import '../../features/shopping/presentation/list_compare.dart';
import '../../features/ai_search/ai_search_screen.dart';
import '../../features/auth/application/auth_controller.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/otp_screen.dart';

import '../../features/auth/presentation/register_screen.dart';
import '../../features/auth/presentation/reset_password_screen.dart';
import '../../features/auth/presentation/simple_register_screen.dart';
import '../../features/auth/data/google_auth.dart';
import '../config/app_config.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/cart/presentation/cart_screen.dart';
import '../../features/compare/presentation/compare_screen.dart';
import '../../features/fuel/presentation/fuel_screen.dart';
import '../../features/gallery/ds_gallery_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/map/presentation/location_picker_screen.dart';
import '../../features/map/presentation/places_screen.dart';
import '../../features/markets/presentation/market_profile_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/profile/presentation/change_password_screen.dart';
import '../../features/profile/presentation/my_data_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/shell/app_shell.dart';
import '../../l10n/generated/app_localizations.dart';
import '../layout/master_detail.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

/// Nomes/paths centralizados das rotas.
abstract final class AppRoutes {
  static const splash = '/splash';
  static const login = '/login';
  static const register = '/cadastro';
  static const forgotPassword = '/recuperar';
  static const otp = '/recuperar/otp';
  static const resetPassword = '/recuperar/nova-senha';
  static const home = '/';
  static const places = '/locais';
  static const search = '/pesquisar';
  static const cart = '/compras';
  static const compare = '/compras/comparar';
  static const notifications = '/notificacoes';
  static const fuel = '/combustivel';
  static const aiSearch = '/ia';
  static const designSystem = '/ds';
  static const profile = '/perfil';
  static const myData = '/perfil/dados';
  static const changePassword = '/perfil/senha';

  /// Escolher um ponto no mapa (`extra`: `LatLng?` inicial; devolve
  /// `LatLng`). Usado pela morada do perfil e pela comparação.
  static const pickLocation = '/localizacao';
  static const notificationSettings = '/notificacoes/permissoes';

  /// Perfil de mercado/posto: `marketProfile(1)` → `/mercado/1`.
  static String marketProfile(int id) => '/mercado/$id';

  /// Perfil dentro do separador Locais (mestre-detalhe com o mapa).
  static String placesMarket(int id) => '/locais/mercado/$id';

  /// Os mestres que têm detalhes (mestre-detalhe).
  static const masters = [places, cart, notifications, profile];

  /// O mestre de um caminho de detalhe (`/compras/comparar` → `/compras`);
  /// `null` se o caminho não é detalhe de nenhum.
  static String? masterOf(String path) {
    for (final master in masters) {
      if (path.startsWith('$master/')) return master;
    }
    return null;
  }

  /// Caminho de um detalhe relativo ao seu mestre, para o declarar como
  /// rota filha (`/compras/comparar` → `comparar`).
  static String childOf(String master, String detail) {
    assert(detail.startsWith('$master/'));
    return detail.substring(master.length + 1);
  }

  static const _authFlow = [login, register, forgotPassword];
}

/// Atalhos de ferramentas internas (galeria do design system) à vista.
/// Só em debug; as capturas para as lojas desligam-no por override.
final devToolsProvider = Provider<bool>((ref) => kDebugMode);

final routerProvider = Provider<GoRouter>((ref) {
  // Notifica o router quando o estado de auth muda (login/logout/restauro).
  // Só o que o redirect lê: uma edição de perfil também muda o estado e o
  // refresh, assíncrono, repunha a pilha anterior por cima do `pop()`.
  final refresh = ValueNotifier(0);
  ref
    ..onDispose(refresh.dispose)
    ..listen(
      authControllerProvider.select((a) => (a.isLoading, a.value != null)),
      (_, _) => refresh.value++,
    );

  // Mantém o estado do ecrã Locais (mapa, selecção) entre rotas.
  final placesKey = GlobalKey(debugLabel: 'places');
  final cartKey = GlobalKey(debugLabel: 'cart');
  final notificationsKey = GlobalKey(debugLabel: 'notifications');
  final profileKey = GlobalKey(debugLabel: 'profile');

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final location = state.matchedLocation;

      // Galeria do design system: só existe em debug (em release a rota
      // nem é registada) e abre mesmo sem sessão.
      if (kDebugMode && location == AppRoutes.designSystem) return null;

      // Estado em mutação (restauro no arranque, login/registo em curso):
      // não navegar — o arranque já começa no splash e, durante o login,
      // o ecrã mostra o spinner no botão. Redireccionar aqui desmontava
      // o LoginScreen e engolia o snackbar de erro.
      if (auth.isLoading) return null;

      final loggedIn = auth.value != null;
      final inAuthFlow = AppRoutes._authFlow
              .any((r) => location == r || location.startsWith('$r/')) ||
          location == AppRoutes.splash;

      if (!loggedIn && !inAuthFlow) return AppRoutes.login;
      if (loggedIn && inAuthFlow) return AppRoutes.home;
      if (!loggedIn && location == AppRoutes.splash) return AppRoutes.login;
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) =>
            GoogleAuth.ready && AppConfig.fromEnvironment.apiBaseUrl.isEmpty
                ? const SimpleRegisterScreen()
                : const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      // OTP e nova senha só fazem sentido com os argumentos do passo
      // anterior; sem eles (hot-restart, deep link) recomeça a recuperação.
      GoRoute(
        path: AppRoutes.otp,
        redirect: (context, state) =>
            state.extra is OtpArgs ? null : AppRoutes.forgotPassword,
        builder: (context, state) =>
            OtpScreen(args: state.extra! as OtpArgs),
      ),
      GoRoute(
        path: AppRoutes.resetPassword,
        redirect: (context, state) =>
            state.extra is String ? null : AppRoutes.forgotPassword,
        builder: (context, state) =>
            ResetPasswordScreen(resetToken: state.extra! as String),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.home,
              builder: (context, state) => const HomeScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            // Mestre-detalhe: o PlacesScreen é sempre o mesmo (o mapa não
            // perde a câmara) e decide onde mostrar o perfil — por cima
            // do mapa num telefone, no painel da lista em ecrãs largos.
            ShellRoute(
              builder: (context, state, child) => PlacesScreen(
                key: placesKey,
                detail: child,
                detailOpen: state.uri.path != AppRoutes.places,
                detailMarketId:
                    int.tryParse(state.pathParameters['id'] ?? ''),
              ),
              routes: [
                // O detalhe é **filho** da raiz: chegar-lhe por link
                // (`go`) deixa a raiz por baixo — há seta de voltar e o
                // Voltar do sistema regressa ao mapa em vez de sair.
                GoRoute(
                  path: AppRoutes.places,
                  pageBuilder: (context, state) =>
                      const NoTransitionPage(child: SizedBox.shrink()),
                  routes: [
                    GoRoute(
                      path: 'mercado/:id',
                      builder: (context, state) => MarketProfileScreen(
                          marketId: int.parse(state.pathParameters['id']!)),
                    ),
                  ],
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.search,
              builder: (context, state) => const AiSearchScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            // Mestre-detalhe: carrinho e comparação lado a lado em ecrãs
            // largos (a comparação acompanha a selecção do carrinho).
            ShellRoute(
              builder: (context, state, child) => MasterDetail(
                reverse: true,
                master: CartScreen(key: cartKey),
                detail: child,
                detailOpen: state.uri.path != AppRoutes.cart,
                placeholder: const ListCompareView(),
              ),
              routes: [
                GoRoute(
                  path: AppRoutes.cart,
                  pageBuilder: (context, state) =>
                      const NoTransitionPage(child: SizedBox.shrink()),
                  routes: [
                    GoRoute(
                      path: AppRoutes.childOf(AppRoutes.cart, AppRoutes.compare),
                      builder: (context, state) => const CompareScreen(),
                    ),
                  ],
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            ShellRoute(
              builder: (context, state, child) => MasterDetail(
                master: NotificationsScreen(key: notificationsKey),
                detail: child,
                detailOpen: state.uri.path != AppRoutes.notifications,
                placeholder: Builder(
                  builder: (context) => DetailPlaceholder(
                    icon: Icons.tune_rounded,
                    message:
                        AppLocalizations.of(context).detailNotifSettings,
                  ),
                ),
              ),
              routes: [
                GoRoute(
                  path: AppRoutes.notifications,
                  pageBuilder: (context, state) =>
                      const NoTransitionPage(child: SizedBox.shrink()),
                  routes: [
                    GoRoute(
                      path: AppRoutes.childOf(AppRoutes.notifications,
                          AppRoutes.notificationSettings),
                      builder: (context, state) =>
                          const NotificationSettingsScreen(),
                    ),
                  ],
                ),
              ],
            ),
          ]),
        ],
      ),
      GoRoute(
        path: AppRoutes.fuel,
        builder: (context, state) => const FuelScreen(),
      ),
      GoRoute(
        path: AppRoutes.aiSearch,
        builder: (context, state) => const AiSearchScreen(),
      ),
      GoRoute(
        path: '/mercado/:id',
        builder: (context, state) => MarketProfileScreen(
            marketId: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(
        path: AppRoutes.pickLocation,
        builder: (context, state) =>
            LocationPickerScreen(
          initial: state.extra is LatLng ? state.extra! as LatLng : null,
        ),
      ),
      // Perfil: menu à esquerda e formulários à direita em ecrãs largos.
      ShellRoute(
        builder: (context, state, child) => MasterDetail(
          master: ProfileScreen(key: profileKey),
          detail: child,
          detailOpen: state.uri.path != AppRoutes.profile,
          placeholder: Builder(
            builder: (context) => DetailPlaceholder(
              icon: Icons.person_outline_rounded,
              message: AppLocalizations.of(context).detailPickSetting,
            ),
          ),
        ),
        routes: [
          GoRoute(
            path: AppRoutes.profile,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: SizedBox.shrink()),
            routes: [
              GoRoute(
                path: AppRoutes.childOf(AppRoutes.profile, AppRoutes.myData),
                builder: (context, state) => const MyDataScreen(),
              ),
              GoRoute(
                path: AppRoutes.childOf(
                    AppRoutes.profile, AppRoutes.changePassword),
                builder: (context, state) => const ChangePasswordScreen(),
              ),
            ],
          ),
        ],
      ),
      // Galeria do design system: ferramenta interna. Em release a rota
      // nem é registada.
      if (kDebugMode)
        GoRoute(
          path: AppRoutes.designSystem,
          builder: (context, state) => const DsGalleryScreen(),
        ),
    ],
  );
});

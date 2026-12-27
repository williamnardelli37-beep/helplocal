import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../application/auth_controller.dart';
import '../../data/google_auth.dart';

/// Divisor "ou" + botões de login social (Facebook e Google).
///
/// Por agora são placeholders visuais — os SDKs reais (Facebook Login /
/// Google Sign-In) entram quando o backend v2 suportar OAuth.
class SocialLoginRow extends ConsumerWidget {
  const SocialLoginRow({super.key});

  Future<void> _google(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    void show(String text) =>
        messenger.showSnackBar(SnackBar(content: Text(text)));
    // Um backend próprio precisaria validar o token do Firebase.
    if (!GoogleAuth.ready || AppConfig.fromEnvironment.apiBaseUrl.isNotEmpty) {
      return show('Login com Google não configurado.');
    }
    try {
      await ref.read(authControllerProvider.notifier).loginWithGoogle();
    } catch (error) {
      debugPrint('Login Google: $error');
      show(GoogleAuth.describe(error));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: () => _google(context, ref),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.ink,
            minimumSize: const Size.fromHeight(52),
          ),
          icon: const Icon(Icons.account_circle_outlined),
          label: const Text('Continuar com Google'),
        ),
        const SizedBox(height: AppSpacing.xl),
        const Row(children: [
          Expanded(child: Divider()),
          Flexible(
            flex: 4,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text('ou entre com e-mail', textAlign: TextAlign.center),
            ),
          ),
          Expanded(child: Divider()),
        ]),
      ],
    );
  }
}

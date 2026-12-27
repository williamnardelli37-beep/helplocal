import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/layout/content_width.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_layout.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/glass_surface.dart';
import '../../../../core/widgets/brand_logo.dart';
import '../../../../l10n/generated/app_localizations.dart';

/// Layout partilhado dos ecrãs de autenticação.
///
/// O bloco (logo + título + conteúdo) fica **centrado verticalmente**
/// quando cabe no ecrã (login, recuperar); se não couber (cadastro),
/// degrada graciosamente para scroll a partir do topo.
class AuthScaffold extends ConsumerWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.showBack = false,
  });

  final String title;
  final String? subtitle;
  final bool showBack;
  final List<Widget> children;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: showBack ? BackButton(onPressed: () => context.pop()) : null,
        // Galeria do design system: ferramenta interna, só em debug.
        actions: [
          if (ref.watch(devToolsProvider)) ...[
            IconButton(
              tooltip: l10n.designSystem,
              onPressed: () => context.push(AppRoutes.designSystem),
              icon: const Icon(Icons.palette_outlined),
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            // Fold meio aberto: o formulário fica à esquerda da dobra.
            padding: EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.lg,
              AppSpacing.screen + hingeInsetOf(context),
              AppSpacing.lg,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - AppSpacing.lg * 2,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(maxWidth: AppLayout.maxAuthWidth),
                  child: GlassSurface(
                    padding: const EdgeInsets.all(AppSpacing.xxl),
                    child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: BrandLogo()),
                      const SizedBox(height: AppSpacing.xxxl),
                      Text(
                        title,
                        style: AppTypography.display,
                        textAlign: TextAlign.center,
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          subtitle!,
                          style: AppTypography.body,
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xxl),
                      ...children,
                    ],
                  ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

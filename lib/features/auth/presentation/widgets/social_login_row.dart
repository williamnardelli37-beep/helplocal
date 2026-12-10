import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../l10n/generated/app_localizations.dart';

/// Divisor "ou" + botões de login social (Facebook e Google).
///
/// Por agora são placeholders visuais — os SDKs reais (Facebook Login /
/// Google Sign-In) entram quando o backend v2 suportar OAuth.
class SocialLoginRow extends StatelessWidget {
  const SocialLoginRow({super.key});

  void _comingSoon(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          content: Text(AppLocalizations.of(context).socialComingSoon)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        Row(
          children: [
            const Expanded(child: Divider()),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Text(l10n.orDivider, style: AppTypography.caption),
            ),
            const Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _SocialCircle(
              tooltip: 'Facebook',
              onTap: () => _comingSoon(context),
              child: const Icon(Icons.facebook,
                  color: Color(0xFF1877F2), size: 28),
            ),
            const SizedBox(width: AppSpacing.lg),
            _SocialCircle(
              tooltip: 'Google',
              onTap: () => _comingSoon(context),
              child: const _GoogleGlyph(),
            ),
          ],
        ),
      ],
    );
  }
}

class _SocialCircle extends StatelessWidget {
  const _SocialCircle({
    required this.child,
    required this.onTap,
    required this.tooltip,
  });

  final Widget child;
  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.surface,
        shape: const CircleBorder(
          side: BorderSide(color: AppColors.outline),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox.square(
            dimension: 56,
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}

/// "G" multicolor da Google desenhado com shader — evita asset externo.
class _GoogleGlyph extends StatelessWidget {
  const _GoogleGlyph();

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (bounds) => const SweepGradient(
        startAngle: 0.6,
        colors: [
          Color(0xFF4285F4), // azul
          Color(0xFF34A853), // verde
          Color(0xFFFBBC05), // amarelo
          Color(0xFFEA4335), // vermelho
          Color(0xFF4285F4),
        ],
      ).createShader(bounds),
      child: Text(
        'G',
        style: GoogleFonts.sora(
          fontSize: 26,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          height: 1,
        ),
      ),
    );
  }
}

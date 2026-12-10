import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_button.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/auth_repository.dart';
import 'widgets/auth_scaffold.dart';

/// Argumentos tipados da rota OTP.
class OtpArgs {
  const OtpArgs({required this.challengeId, required this.identifier});

  final String challengeId;

  /// Identificador canónico usado no `forgot` — serve para reenviar.
  final String identifier;
}

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key, required this.args});

  final OtpArgs args;

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  static const _length = 6;
  static const resendCooldown = Duration(seconds: 30);

  final _controller = TextEditingController();
  final _focus = FocusNode();
  late String _challengeId = widget.args.challengeId;
  bool _loading = false;
  int _cooldown = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = resendCooldown.inSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _cooldown--);
      if (_cooldown <= 0) t.cancel();
    });
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _verify() async {
    final l10n = AppLocalizations.of(context);
    if (_controller.text.length != _length) {
      _snack(l10n.invalidCode);
      return;
    }
    setState(() => _loading = true);
    try {
      final resetToken = await ref.read(authRepositoryProvider).verifyOtp(
            challengeId: _challengeId,
            code: _controller.text,
          );
      if (!mounted) return;
      context.push(AppRoutes.resetPassword, extra: resetToken);
    } on ApiException catch (e) {
      if (!mounted) return;
      _snack(e.isValidation ? l10n.otpInvalid : e.message);
    } catch (_) {
      if (!mounted) return;
      _snack(l10n.genericError);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Reenviar = novo `forgot`: o backend devolve **novo** challenge e o
  /// anterior deixa de valer.
  Future<void> _resend() async {
    final l10n = AppLocalizations.of(context);
    try {
      final challenge = await ref
          .read(authRepositoryProvider)
          .forgotPassword(identifier: widget.args.identifier);
      if (!mounted) return;
      _challengeId = challenge.challengeId;
      _controller.clear();
      _startCooldown();
      _snack(l10n.otpResent);
    } catch (e) {
      if (!mounted) return;
      _snack(e is ApiException ? e.message : l10n.genericError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AuthScaffold(
      title: l10n.otpTitle,
      subtitle: l10n.otpSubtitleGeneric,
      showBack: true,
      children: [
        // Campo invisível que captura o input; as caixas são só visuais.
        GestureDetector(
          onTap: () => _focus.requestFocus(),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Opacity(
                opacity: 0,
                child: TextField(
                  controller: _controller,
                  focusNode: _focus,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  maxLength: _length,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => setState(() {}),
                ),
              ),
              IgnorePointer(
                child: ListenableBuilder(
                  listenable: _controller,
                  builder: (context, _) {
                    final text = _controller.text;
                    // Caixas até 48 de largura; em ecrãs estreitos encolhem
                    // para as 6 caberem.
                    return LayoutBuilder(builder: (context, c) {
                      const gap = AppSpacing.sm;
                      final width = ((c.maxWidth - gap * (_length - 1)) /
                              _length)
                          .clamp(32.0, _OtpBox.maxWidth);
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < _length; i++) ...[
                            if (i > 0) const SizedBox(width: gap),
                            _OtpBox(
                              width: width,
                              char: i < text.length ? text[i] : null,
                              active: i == text.length,
                            ),
                          ],
                        ],
                      );
                    });
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        AppButton(
          label: l10n.otpVerify,
          loading: _loading,
          onPressed: _verify,
        ),
        const SizedBox(height: AppSpacing.md),
        Center(
          child: TextButton(
            onPressed: _cooldown > 0 ? null : _resend,
            child: Text(_cooldown > 0
                ? l10n.otpResendIn(_cooldown)
                : l10n.otpResend),
          ),
        ),
      ],
    );
  }
}

class _OtpBox extends StatelessWidget {
  const _OtpBox({required this.width, this.char, this.active = false});

  static const maxWidth = 48.0;

  final double width;
  final String? char;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: AppMotion.fast,
      width: width,
      height: 58,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: active ? AppColors.teal : AppColors.outline,
          width: active ? 1.6 : 1,
        ),
      ),
      child: Text(
        char ?? '',
        style: AppTypography.headline,
      ),
    );
  }
}

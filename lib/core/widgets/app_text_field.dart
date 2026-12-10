import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

/// Campo de texto padrão — superfície branca, raio 16, ícone à esquerda.
/// Usado em auth (CPF, senha, email) e formulários.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    this.controller,
    this.hint,
    this.icon,
    this.suffix,
    this.obscureText = false,
    this.keyboardType,
    this.inputFormatters,
    this.textInputAction,
    this.validator,
    this.onChanged,
  });

  final TextEditingController? controller;
  final String? hint;
  final IconData? icon;
  final Widget? suffix;
  final bool obscureText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      textInputAction: textInputAction,
      validator: validator,
      onChanged: onChanged,
      style: Theme.of(context)
          .textTheme
          .bodyMedium
          ?.copyWith(color: AppColors.ink),
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon:
            icon == null ? null : Icon(icon, color: AppColors.grey, size: 22),
        suffixIcon: suffix,
      ),
    );
  }
}

/// Barra de pesquisa com acção opcional de leitura de código de barras.
class AppSearchBar extends StatelessWidget {
  const AppSearchBar({
    super.key,
    this.controller,
    this.hint = 'Pesquisar',
    this.onChanged,
    this.onSubmitted,
    this.onScanTap,
  });

  final TextEditingController? controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onScanTap;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      textInputAction: TextInputAction.search,
      style: Theme.of(context)
          .textTheme
          .bodyMedium
          ?.copyWith(color: AppColors.ink),
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon:
            const Icon(Icons.search_rounded, color: AppColors.grey, size: 22),
        suffixIcon: onScanTap == null
            ? null
            : IconButton(
                onPressed: onScanTap,
                tooltip: 'Ler código de barras',
                icon: const Icon(Icons.qr_code_scanner_rounded,
                    color: AppColors.inkSoft, size: 22),
              ),
      ),
    );
  }
}

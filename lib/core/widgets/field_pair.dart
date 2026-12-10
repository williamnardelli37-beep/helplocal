import 'package:flutter/widgets.dart';

import '../theme/app_spacing.dart';

/// Dois campos de formulário lado a lado, em proporção (nunca com
/// largura fixa); abaixo de [stackBelow] ficam um por baixo do outro —
/// ecrã externo do Fold, Split View 1/3.
class FieldPair extends StatelessWidget {
  const FieldPair({
    super.key,
    required this.first,
    required this.second,
    this.firstFlex = 1,
    this.secondFlex = 1,
    this.stackBelow = 300,
  });

  final Widget first;
  final Widget second;
  final int firstFlex;
  final int secondFlex;
  final double stackBelow;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < stackBelow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              first,
              const SizedBox(height: AppSpacing.md),
              second,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: firstFlex, child: first),
            const SizedBox(width: AppSpacing.md),
            Expanded(flex: secondFlex, child: second),
          ],
        );
      },
    );
  }
}

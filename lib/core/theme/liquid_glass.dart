import 'package:flutter/material.dart';

/// Fundo com manchas de cor suaves, para o vidro ter o que refletir.
class LiquidBackground extends StatelessWidget {
  const LiquidBackground({super.key, required this.child});
  final Widget child;

  Widget _blob(Alignment at, Color color) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
              center: at, radius: .9, colors: [color, color.withValues(alpha: 0)]),
        ),
        child: const SizedBox.expand(),
      );

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: const Color(0xFFFDF0D5),
        child: Stack(fit: StackFit.expand, children: [
          _blob(const Alignment(-1, -.9), const Color(0x99669BBC)),
          _blob(const Alignment(1.1, -.2), const Color(0x55C1121F)),
          _blob(const Alignment(-.3, 1.1), const Color(0x66669BBC)),
          child,
        ]),
      );
}

/// Cada rota leva o próprio fundo: evita ver a tela anterior por trás.
class GlassPageTransitions extends PageTransitionsBuilder {
  const GlassPageTransitions();

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context,
      Animation<double> animation, Animation<double> secondary, Widget child) {
    final page = LiquidBackground(child: child);
    return FadeTransition(opacity: animation, child: page);
  }
}

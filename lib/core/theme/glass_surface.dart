import 'dart:ui';

import 'package:flutter/material.dart';

/// Vidro líquido: desfoca o fundo, com brilho na borda superior.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.tint = Colors.white,
    this.opacity = .45,
    this.radius = 28,
    this.padding = EdgeInsets.zero,
    this.onTap,
  });

  final Widget child;
  final Color tint;
  final double opacity, radius;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final border = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: border, boxShadow: const [
        BoxShadow(color: Color(0x22003049), blurRadius: 28, offset: Offset(0, 12)),
      ]),
      child: ClipRRect(
        borderRadius: border,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: border,
              border: Border.all(color: Colors.white.withValues(alpha: .6)),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.alphaBlend(Colors.white.withValues(alpha: .22),
                      tint.withValues(alpha: opacity)),
                  tint.withValues(alpha: opacity),
                ],
              ),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onTap,
                child: Padding(padding: padding, child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

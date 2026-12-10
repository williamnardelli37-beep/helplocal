import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Moldura do leitor de código de barras/QR.
///
/// Representação visual do DS — cantos teal + linha de varrimento animada.
/// A câmara real (Fase 3) renderiza por trás desta moldura.
class ScannerFrame extends StatefulWidget {
  const ScannerFrame({
    super.key,
    this.hint = 'Aponte para o código de barras do produto',
  });

  final String hint;

  @override
  State<ScannerFrame> createState() => _ScannerFrameState();
}

class _ScannerFrameState extends State<ScannerFrame>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AspectRatio(
            aspectRatio: 1.6,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => CustomPaint(
                painter: _FramePainter(progress: _controller.value),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            widget.hint,
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

class _FramePainter extends CustomPainter {
  _FramePainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const cornerLength = 28.0;
    const radius = 18.0;
    final corner = Paint()
      ..color = AppColors.teal
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    final rect = Offset.zero & size;
    final r = RRect.fromRectAndRadius(rect, const Radius.circular(radius));

    // Quatro cantos.
    final path = Path()
      // topo esquerdo
      ..moveTo(rect.left, rect.top + cornerLength)
      ..lineTo(rect.left, rect.top + radius)
      ..arcToPoint(Offset(rect.left + radius, rect.top),
          radius: const Radius.circular(radius))
      ..lineTo(rect.left + cornerLength, rect.top)
      // topo direito
      ..moveTo(rect.right - cornerLength, rect.top)
      ..lineTo(rect.right - radius, rect.top)
      ..arcToPoint(Offset(rect.right, rect.top + radius),
          radius: const Radius.circular(radius))
      ..lineTo(rect.right, rect.top + cornerLength)
      // fundo direito
      ..moveTo(rect.right, rect.bottom - cornerLength)
      ..lineTo(rect.right, rect.bottom - radius)
      ..arcToPoint(Offset(rect.right - radius, rect.bottom),
          radius: const Radius.circular(radius))
      ..lineTo(rect.right - cornerLength, rect.bottom)
      // fundo esquerdo
      ..moveTo(rect.left + cornerLength, rect.bottom)
      ..lineTo(rect.left + radius, rect.bottom)
      ..arcToPoint(Offset(rect.left, rect.bottom - radius),
          radius: const Radius.circular(radius))
      ..lineTo(rect.left, rect.bottom - cornerLength);
    canvas.drawPath(path, corner);

    // Linha de varrimento.
    final y = rect.top + 12 + (rect.height - 24) * progress;
    final line = Paint()
      ..shader = LinearGradient(colors: [
        AppColors.teal.withValues(alpha: 0),
        AppColors.teal,
        AppColors.teal.withValues(alpha: 0),
      ]).createShader(Rect.fromLTWH(rect.left, y - 1, rect.width, 2))
      ..strokeWidth = 2;
    canvas.save();
    canvas.clipRRect(r);
    canvas.drawLine(
        Offset(rect.left + 8, y), Offset(rect.right - 8, y), line);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FramePainter oldDelegate) =>
      oldDelegate.progress != progress;
}

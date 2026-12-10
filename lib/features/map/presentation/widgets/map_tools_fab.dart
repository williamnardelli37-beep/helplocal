import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// Uma acção do menu de ferramentas do mapa.
class MapToolAction {
  const MapToolAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.closeOnTap = true,
    this.selected = false,
  });

  final IconData icon;
  final String label;

  /// `null` desactiva a acção (ex.: trânsito até haver fornecedor).
  final VoidCallback? onTap;

  /// Zoom mantém o menu aberto para tocar várias vezes.
  final bool closeOnTap;

  /// Realce teal para o estado activo (ex.: satélite ligado).
  final bool selected;
}

/// Botão flutuante que expande, com animação escalonada, um menu vertical
/// de acções com etiqueta — o mapa fica limpo até o utilizador pedir.
class MapToolsFab extends StatefulWidget {
  const MapToolsFab({
    super.key,
    required this.actions,
    required this.tooltip,
    this.controller,
  });

  final List<MapToolAction> actions;
  final String tooltip;

  /// Permite ao ecrã fechar o menu (ex.: toque no mapa).
  final MapToolsFabController? controller;

  @override
  State<MapToolsFab> createState() => _MapToolsFabState();
}

/// Controlo externo mínimo: só fechar.
class MapToolsFabController {
  VoidCallback? _close;

  void close() => _close?.call();
}

class _MapToolsFabState extends State<MapToolsFab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    reverseDuration: const Duration(milliseconds: 200),
  );
  bool _open = false;

  @override
  void initState() {
    super.initState();
    widget.controller?._close = _close;
    // Rebuild no fim da animação para o IgnorePointer reflectir o estado
    // final (fechado → etiquetas deixam de interceptar toques).
    _anim.addStatusListener((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(MapToolsFab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._close = null;
      widget.controller?._close = _close;
    }
  }

  @override
  void dispose() {
    widget.controller?._close = null;
    _anim.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _open = !_open);
    if (_open) {
      _anim.forward();
    } else {
      _anim.reverse();
    }
  }

  void _close() {
    if (!_open) return;
    setState(() => _open = false);
    _anim.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.actions.length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // As acções entram de baixo para cima: a mais próxima do botão
        // principal aparece primeiro.
        for (var i = 0; i < count; i++)
          _AnimatedAction(
            animation: _anim,
            // Ordem inversa: índice 0 é a acção do topo.
            order: count - 1 - i,
            count: count,
            visible: _open || _anim.isAnimating,
            action: widget.actions[i],
            onTap: () {
              final action = widget.actions[i];
              if (action.closeOnTap) _close();
              action.onTap?.call();
            },
          ),
        FloatingActionButton.small(
          heroTag: 'map-tools',
          tooltip: widget.tooltip,
          backgroundColor: _open ? AppColors.ink : AppColors.surface,
          foregroundColor: _open ? AppColors.surface : AppColors.ink,
          onPressed: _toggle,
          child: AnimatedSwitcher(
            duration: AppMotion.fast,
            transitionBuilder: (child, anim) =>
                ScaleTransition(scale: anim, child: child),
            child: Icon(
              _open ? Icons.close_rounded : Icons.tune_rounded,
              key: ValueKey(_open),
            ),
          ),
        ),
      ],
    );
  }
}

class _AnimatedAction extends StatelessWidget {
  const _AnimatedAction({
    required this.animation,
    required this.order,
    required this.count,
    required this.visible,
    required this.action,
    required this.onTap,
  });

  final Animation<double> animation;
  final int order;
  final int count;
  final bool visible;
  final MapToolAction action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Escalonamento: cada acção começa ~60 ms depois da anterior.
    final start = (order / count) * 0.5;
    final curved = CurvedAnimation(
      parent: animation,
      curve: Interval(
        start,
        (start + 0.5).clamp(0, 1),
        curve: Curves.easeOutCubic,
      ),
      reverseCurve: Interval(
        start,
        (start + 0.5).clamp(0, 1),
        curve: Curves.easeInCubic,
      ),
    );
    final enabled = action.onTap != null;

    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.4),
          end: Offset.zero,
        ).animate(curved),
        // Fora do ecrã quando fechado: não intercepta toques no mapa.
        child: IgnorePointer(
          ignoring: !visible,
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // A etiqueta também acciona a ferramenta (antes engolia o
                // toque sem fazer nada).
                GestureDetector(
                  onTap: enabled ? onTap : null,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs + 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.ink,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      boxShadow: AppShadows.card,
                    ),
                    child: Text(
                      action.label,
                      style: AppTypography.label.copyWith(
                        color: enabled
                            ? AppColors.surface
                            : AppColors.surface.withValues(alpha: .55),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                FloatingActionButton.small(
                  heroTag: 'map-tool-${action.label}',
                  tooltip: action.label,
                  elevation: 2,
                  backgroundColor: action.selected
                      ? AppColors.teal
                      : AppColors.surface,
                  foregroundColor: !enabled
                      ? AppColors.grey
                      : action.selected
                      ? AppColors.surface
                      : AppColors.ink,
                  onPressed: enabled ? onTap : null,
                  child: Icon(action.icon),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

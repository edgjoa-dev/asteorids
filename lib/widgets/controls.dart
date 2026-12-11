import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../game/game_logic.dart';

/// Controles táctiles: cruz de dirección a la izquierda y botón de disparo
/// a la derecha, fuera del área de juego.
///
/// `ControlDirection` vive en `game_logic.dart` para poder probar el
/// movimiento sin widgets. Dirección y disparo están conectados desde las
/// fases 3 y 4; los botones usan `Listener`, así que mover y disparar a la
/// vez funciona con varios dedos.
class Controls extends StatelessWidget {
  const Controls({
    super.key,
    this.onDirectionDown,
    this.onDirectionUp,
    this.onFire,
  });

  final ValueChanged<ControlDirection>? onDirectionDown;
  final ValueChanged<ControlDirection>? onDirectionUp;
  final VoidCallback? onFire;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _buildDirectionCross(),
          _PressableButton(
            size: kFireButtonSize,
            isCircular: true,
            onDown: onFire,
            child: const Icon(
              Icons.adjust,
              color: kGameForegroundColor,
              size: 40,
            ),
          ),
        ],
      ),
    );
  }

  /// Cruz de 4 botones (arriba, abajo, izquierda, derecha) en grilla 3x3.
  Widget _buildDirectionCross() {
    const emptyCell = SizedBox(width: kControlButtonSize, height: kControlButtonSize);
    const gap = SizedBox(width: kControlGap);
    const rowGap = SizedBox(height: kControlGap);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            emptyCell,
            gap,
            _directionButton(ControlDirection.up, Icons.arrow_upward),
            gap,
            emptyCell,
          ],
        ),
        rowGap,
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _directionButton(ControlDirection.left, Icons.arrow_back),
            gap,
            emptyCell,
            gap,
            _directionButton(ControlDirection.right, Icons.arrow_forward),
          ],
        ),
        rowGap,
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            emptyCell,
            gap,
            _directionButton(ControlDirection.down, Icons.arrow_downward),
            gap,
            emptyCell,
          ],
        ),
      ],
    );
  }

  Widget _directionButton(ControlDirection direction, IconData icon) {
    return _PressableButton(
      size: kControlButtonSize,
      onDown: () => onDirectionDown?.call(direction),
      onUp: () => onDirectionUp?.call(direction),
      child: Icon(icon, color: kGameForegroundColor),
    );
  }
}

/// Botón táctil con feedback visual (escala + relleno) y vibración.
///
/// Usa `Listener` en lugar de `GestureDetector` para reaccionar a
/// presión y liberación sin esperar al arena de gestos, y para soportar
/// multitáctil en las fases siguientes.
class _PressableButton extends StatefulWidget {
  const _PressableButton({
    required this.child,
    required this.size,
    this.isCircular = false,
    this.onDown,
    this.onUp,
  });

  final Widget child;
  final double size;
  final bool isCircular;
  final VoidCallback? onDown;
  final VoidCallback? onUp;

  @override
  State<_PressableButton> createState() => _PressableButtonState();
}

class _PressableButtonState extends State<_PressableButton> {
  bool _isPressed = false;

  void _handlePointerDown(PointerDownEvent event) {
    HapticFeedback.lightImpact();
    setState(() => _isPressed = true);
    widget.onDown?.call();
  }

  void _handlePointerEnd(PointerEvent event) {
    if (!_isPressed) return;
    setState(() => _isPressed = false);
    widget.onUp?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _handlePointerDown,
      onPointerUp: _handlePointerEnd,
      onPointerCancel: _handlePointerEnd,
      child: AnimatedScale(
        scale: _isPressed ? 0.92 : 1,
        duration: const Duration(milliseconds: 80),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            color: _isPressed ? kControlPressedFill : kControlFill,
            shape: widget.isCircular ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: widget.isCircular
                ? null
                : BorderRadius.circular(kControlBorderRadius),
            border: Border.all(
              color: _isPressed ? kGameForegroundColor : kControlBorder,
              width: 2,
            ),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../game/game_logic.dart';
import '../game/ship_skin.dart';

/// Abre el selector de skins y devuelve la elegida.
///
/// Devuelve `null` si el jugador cierra el panel sin elegir. El panel se
/// apoya en el borde inferior con el mismo estilo de líneas blancas del juego.
Future<ShipSkin?> showSkinPicker({
  required BuildContext context,
  required ShipSkin selected,
}) {
  return showModalBottomSheet<ShipSkin>(
    context: context,
    backgroundColor: kGameBackgroundColor,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      side: BorderSide(color: kControlBorder),
    ),
    builder: (context) => _SkinPickerSheet(selected: selected),
  );
}

class _SkinPickerSheet extends StatelessWidget {
  const _SkinPickerSheet({required this.selected});

  final ShipSkin selected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Elegir nave',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: kGameForegroundColor,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final skin in ShipSkin.values)
                  _SkinOption(skin: skin, isSelected: skin == selected),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Previsualización tocable de una skin.
class _SkinOption extends StatelessWidget {
  const _SkinOption({required this.skin, required this.isSelected});

  final ShipSkin skin;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? kGameForegroundColor : kControlBorder;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.lightImpact();
        Navigator.of(context).pop(skin);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: 92,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? kControlPressedFill : kControlFill,
          borderRadius: BorderRadius.circular(kControlBorderRadius),
          border: Border.all(color: color, width: 2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: kShipSize * 2,
              height: kShipSize * 2,
              child: CustomPaint(
                painter: _ShipPreviewPainter(skin: skin, color: color),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              skin.label,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dibuja la silueta de una skin centrada en el preview.
class _ShipPreviewPainter extends CustomPainter {
  const _ShipPreviewPainter({required this.skin, required this.color});

  final ShipSkin skin;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = kShipStrokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.drawPath(shipPathFor(skin), paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShipPreviewPainter oldDelegate) {
    return oldDelegate.skin != skin || oldDelegate.color != color;
  }
}

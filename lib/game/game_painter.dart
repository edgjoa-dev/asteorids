import 'package:material_ui/material_ui.dart';

import 'game_logic.dart';
import 'models.dart';

/// Dibuja los elementos del área de juego con `CustomPainter`.
///
/// En la fase 2 solo dibuja la nave; las balas (fase 4) y los asteroides
/// (fase 5) se agregan aquí en sus respectivas fases.
class GamePainter extends CustomPainter {
  GamePainter({required this.ship});

  final Ship ship;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final shipPaint = Paint()
      ..color = kGameForegroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = kShipStrokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(ship.angle);
    canvas.drawPath(_shipPath(), shipPaint);
    canvas.restore();
  }

  /// Silueta de la nave: triángulo con muesca trasera, apuntando hacia arriba.
  Path _shipPath() {
    return Path()
      ..moveTo(0, -kShipSize)
      ..lineTo(-kShipSize * 0.7, kShipSize * 0.6)
      ..lineTo(0, kShipSize * 0.2)
      ..lineTo(kShipSize * 0.7, kShipSize * 0.6)
      ..close();
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) {
    // La nave se muta sobre la misma instancia, así que se repinta siempre
    // que Flutter lo solicite.
    return true;
  }
}

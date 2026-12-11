import 'package:material_ui/material_ui.dart';

import 'game_logic.dart';
import 'models.dart';

/// Dibuja los elementos del área de juego con `CustomPainter`.
///
/// La nave existe desde la fase 2, las balas desde la fase 4 y los asteroides
/// desde la fase 5.
class GamePainter extends CustomPainter {
  GamePainter({
    required this.ship,
    required this.bullets,
    required this.asteroids,
  });

  final Ship ship;
  final List<Bullet> bullets;
  final List<Asteroid> asteroids;

  @override
  void paint(Canvas canvas, Size size) {
    final asteroidPaint = Paint()
      ..color = kGameForegroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = kAsteroidStrokeWidth
      ..strokeJoin = StrokeJoin.round;

    // Los asteroides van detrás de balas y nave.
    for (final asteroid in asteroids) {
      canvas.save();
      canvas.translate(asteroid.position.dx, asteroid.position.dy);
      final path = Path()..addPolygon(asteroid.vertices, true);
      canvas.drawPath(path, asteroidPaint);
      canvas.restore();
    }

    final bulletPaint = Paint()
      ..color = kGameForegroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = kBulletStrokeWidth
      ..strokeCap = StrokeCap.round;

    // Las balas son segmentos cortos orientados hacia donde viajan.
    for (final bullet in bullets) {
      canvas.save();
      canvas.translate(bullet.position.dx, bullet.position.dy);
      canvas.rotate(bullet.angle);
      canvas.drawLine(
        const Offset(0, -kBulletLength / 2),
        const Offset(0, kBulletLength / 2),
        bulletPaint,
      );
      canvas.restore();
    }

    final shipPaint = Paint()
      ..color = kGameForegroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = kShipStrokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.save();
    canvas.translate(ship.position.dx, ship.position.dy);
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
    // Las entidades se mutan sobre las mismas instancias, así que se repinta
    // siempre que Flutter lo solicite.
    return true;
  }
}

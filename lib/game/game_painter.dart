import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'game_logic.dart';
import 'models.dart';
import 'ship_skin.dart';

/// Dibuja los elementos del área de juego con `CustomPainter`.
///
/// La nave existe desde la fase 2, las balas desde la fase 4, los asteroides
/// desde la fase 5, el estallido desde la fase 6, las skins con su flama de
/// aceleración desde la fase 7, los powerups y el escudo de inmunidad desde
/// la fase 8.
class GamePainter extends CustomPainter {
  GamePainter({
    required this.ship,
    required this.bullets,
    required this.asteroids,
    this.powerUps = const [],
    this.shipSkin = ShipSkin.classic,
    this.showShip = true,
    this.showFlame = false,
    this.flamePhase = 0,
    this.showShield = false,
    this.shieldPhase = 0,
    this.explosionPosition,
    this.explosionProgress,
  });

  final Ship ship;
  final List<Bullet> bullets;
  final List<Asteroid> asteroids;

  /// Powerups flotando en el área; vacío cuando no hay ninguno.
  final List<PowerUp> powerUps;

  /// Forma con la que se dibuja la nave.
  final ShipSkin shipSkin;

  /// `false` durante el parpadeo de invulnerabilidad y la destrucción.
  final bool showShip;

  /// `true` mientras la nave se mueve y debe mostrar la flama trasera.
  final bool showFlame;

  /// Fase acumulada del parpadeo de la flama.
  final double flamePhase;

  /// `true` mientras la nave tiene activo el escudo del powerup de inmunidad.
  final bool showShield;

  /// Fase acumulada del pulso del escudo.
  final double shieldPhase;

  /// Centro del estallido; `null` cuando la nave no está destruida.
  final Offset? explosionPosition;

  /// Avance del estallido entre 0 y 1; `null` cuando no hay estallido.
  final double? explosionProgress;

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

    // Los powerups flotan detrás de las balas y parpadean al caducar.
    final powerUpPaint = Paint()
      ..color = kGameForegroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = kPowerUpStrokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (final powerUp in powerUps) {
      if (!isPowerUpVisibleDuringBlink(powerUp.remainingSeconds)) continue;
      canvas.save();
      canvas.translate(powerUp.position.dx, powerUp.position.dy);
      canvas.drawCircle(Offset.zero, kPowerUpRadius, powerUpPaint);
      canvas.drawPath(_powerUpSymbolPath(powerUp.type), powerUpPaint);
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

    final position = explosionPosition;
    final progress = explosionProgress;
    if (position != null && progress != null) {
      _paintExplosion(canvas, position, progress);
    }

    // El escudo va antes del early return: así el anillo permanece visible
    // aunque el casco parpadee y el jugador siempre note el efecto.
    if (showShield) {
      _paintShield(canvas, ship.position, shieldPhase);
    }

    if (!showShip) return;

    final shipPaint = Paint()
      ..color = kGameForegroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = kShipStrokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.save();
    canvas.translate(ship.position.dx, ship.position.dy);
    canvas.rotate(ship.angle);
    if (showFlame) {
      _paintFlame(canvas, flamePhase);
    }
    canvas.drawPath(shipPathFor(shipSkin), shipPaint);
    canvas.restore();
  }

  /// Flama translúcida detrás de la nave, en coordenadas locales.
  ///
  /// Dos capas: una externa tenue y otra interna más brillante, ambas con la
  /// misma fase de parpadeo. La nave se dibuja después para que la flama quede
  /// visualmente por debajo del casco.
  void _paintFlame(Canvas canvas, double phase) {
    final length = flameLengthAt(phase);
    final originY = kShipSize * kFlameOriginRatio;
    final tipY = originY + length;

    final outerFlame = Path()
      ..moveTo(-kFlameHalfWidth, originY)
      ..quadraticBezierTo(
        -kFlameHalfWidth * 0.9,
        originY + length * 0.55,
        0,
        tipY,
      )
      ..quadraticBezierTo(
        kFlameHalfWidth * 0.9,
        originY + length * 0.55,
        kFlameHalfWidth,
        originY,
      )
      ..close();

    final innerFlame = Path()
      ..moveTo(-kFlameHalfWidth * 0.45, originY)
      ..quadraticBezierTo(
        -kFlameHalfWidth * 0.4,
        originY + length * 0.45,
        0,
        originY + length * 0.7,
      )
      ..quadraticBezierTo(
        kFlameHalfWidth * 0.4,
        originY + length * 0.45,
        kFlameHalfWidth * 0.45,
        originY,
      )
      ..close();

    final outerPaint = Paint()
      ..color = kGameForegroundColor.withValues(alpha: kFlameOuterAlpha)
      ..style = PaintingStyle.fill;
    final innerPaint = Paint()
      ..color = kGameForegroundColor.withValues(alpha: kFlameInnerAlpha)
      ..style = PaintingStyle.fill;

    canvas.drawPath(outerFlame, outerPaint);
    canvas.drawPath(innerFlame, innerPaint);
  }

  /// Anillo del escudo de inmunidad, en coordenadas del mundo.
  ///
  /// No rota con la nave y su opacidad late con `shieldAlphaAt`; se dibuja
  /// aunque el casco esté oculto por el parpadeo para que el efecto del
  /// powerup siempre se note.
  void _paintShield(Canvas canvas, Offset center, double phase) {
    final paint = Paint()
      ..color = kGameForegroundColor.withValues(alpha: shieldAlphaAt(phase))
      ..style = PaintingStyle.stroke
      ..strokeWidth = kShieldStrokeWidth;
    canvas.drawCircle(center, kShieldRadius, paint);
  }

  /// Símbolo interior de cada poder, centrado dentro del anillo.
  ///
  /// Escudo para la inmunidad y cuatro líneas en abanico para el disparo
  /// (con los mismos ángulos que las balas que otorga).
  Path _powerUpSymbolPath(PowerUpType type) {
    switch (type) {
      case PowerUpType.invulnerability:
        return Path()
          ..moveTo(0, -6)
          ..lineTo(6, -3)
          ..lineTo(6, 2)
          ..quadraticBezierTo(6, 7, 0, 9)
          ..quadraticBezierTo(-6, 7, -6, 2)
          ..lineTo(-6, -3)
          ..close();
      case PowerUpType.fanShot:
        final path = Path();
        for (var index = 0; index < kFanShotCount; index++) {
          final angle = (index - (kFanShotCount - 1) / 2) * kFanShotSpacing;
          final direction = forwardVector(angle);
          path
            ..moveTo(0, 5)
            ..lineTo(direction.dx * 9, 5 + direction.dy * 9);
        }
        return path;
    }
  }

  /// Estallido de líneas radiales que crece y se desvanece.
  void _paintExplosion(Canvas canvas, Offset center, double progress) {
    final t = progress.clamp(0.0, 1.0).toDouble();
    final paint = Paint()
      ..color = kGameForegroundColor.withValues(alpha: 1 - t)
      ..style = PaintingStyle.stroke
      ..strokeWidth = kExplosionStrokeWidth
      ..strokeCap = StrokeCap.round;

    final innerRadius = kExplosionInnerRadius * t;
    final outerRadius = kExplosionMaxRadius * t;
    for (var index = 0; index < kExplosionLineCount; index++) {
      final angle = 2 * math.pi * index / kExplosionLineCount;
      final direction = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(
        center + direction * innerRadius,
        center + direction * outerRadius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) {
    // Las entidades se mutan sobre las mismas instancias, así que se repinta
    // siempre que Flutter lo solicite.
    return true;
  }
}

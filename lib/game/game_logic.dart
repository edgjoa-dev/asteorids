import 'dart:math' as math;
import 'dart:ui' show Color, Offset, Size;

import 'models.dart';

// Constantes del juego: todos los valores ajustables viven en un solo lugar
// (PLAN.md). Las fases posteriores agregan aquí sus propias constantes.

// Colores (líneas blancas sobre fondo negro).
const Color kGameBackgroundColor = Color(0xFF000000);
const Color kGameForegroundColor = Color(0xFFFFFFFF);
const Color kControlFill = Color(0x14FFFFFF); // 8% blanco
const Color kControlPressedFill = Color(0x33FFFFFF); // 20% blanco
const Color kControlBorder = Color(0x66FFFFFF); // 40% blanco

// Nave.
const double kShipSize = 24; // distancia del centro a la punta, en píxeles
const double kShipStrokeWidth = 2.5;
const double kShipSpeed = 260; // píxeles por segundo

// Balas.
const double kBulletSpeed = 520; // píxeles por segundo
const double kBulletLength = 10;
const double kBulletStrokeWidth = 2.5;
const int kMaxBullets = 5; // máximo de balas activas en pantalla

// Controles táctiles.
const double kControlButtonSize = 58;
const double kFireButtonSize = 78;
const double kControlGap = 8;
const double kControlBorderRadius = 14;

// Partida.
const int kStartingLives = 3;

// Bucle del juego.
const double kMaxFrameDeltaSeconds = 0.05; // evita saltos tras una pausa

/// Direcciones de la cruz de control.
///
/// Vive en la lógica (no en la UI) para poder probar el movimiento sin
/// depender de los widgets.
enum ControlDirection { up, down, left, right }

extension ControlDirectionMotion on ControlDirection {
  /// Ángulo de la nave al apuntar en esta dirección (`0` = arriba).
  double get angle {
    switch (this) {
      case ControlDirection.up:
        return 0;
      case ControlDirection.right:
        return math.pi / 2;
      case ControlDirection.down:
        return math.pi;
      case ControlDirection.left:
        return -math.pi / 2;
    }
  }

  /// Vector unitario de desplazamiento en esta dirección.
  Offset get unitVector {
    switch (this) {
      case ControlDirection.up:
        return const Offset(0, -1);
      case ControlDirection.right:
        return const Offset(1, 0);
      case ControlDirection.down:
        return const Offset(0, 1);
      case ControlDirection.left:
        return const Offset(-1, 0);
    }
  }
}

/// Envuelve `value` dentro del rango [min, max), como si fuera un ciclo.
///
/// Sirve para que la nave reaparezca por el lado opuesto al salir de una
/// pared (PLAN.md).
double wrapCoordinate(double value, double min, double max) {
  final span = max - min;
  if (span <= 0) return value;
  return min + (value - min) % span;
}

/// Avanza la nave según las direcciones pulsadas y el tiempo transcurrido.
///
/// La nave se mueve en la suma normalizada de las direcciones pulsadas (así
/// dos teclas a la vez producen diagonal sin cambiar la velocidad) y apunta a
/// la última pulsada. Sin direcciones pulsadas no cambia nada, por lo que no
/// hay inercia.
void updateShip({
  required Ship ship,
  required Iterable<ControlDirection> heldDirections,
  required double deltaSeconds,
  required Size playArea,
}) {
  final direction = heldDirections.isEmpty ? null : heldDirections.last;
  if (direction == null) return;

  ship.angle = direction.angle;

  var dx = 0.0;
  var dy = 0.0;
  for (final pressed in heldDirections) {
    dx += pressed.unitVector.dx;
    dy += pressed.unitVector.dy;
  }
  final length = math.sqrt(dx * dx + dy * dy);
  if (length == 0) return; // direcciones opuestas: se cancelan

  final step = kShipSpeed * deltaSeconds / length;
  ship.position = Offset(
    wrapCoordinate(
      ship.position.dx + dx * step,
      -kShipSize,
      playArea.width + kShipSize,
    ),
    wrapCoordinate(
      ship.position.dy + dy * step,
      -kShipSize,
      playArea.height + kShipSize,
    ),
  );
}

/// Vector unitario que apunta hacia donde mira `angle` (`0` = arriba).
///
/// Se usa para colocar la bala en la punta de la nave y avanzarla.
Offset forwardVector(double angle) {
  return Offset(math.sin(angle), -math.cos(angle));
}

/// Crea una bala en la punta de la nave si hay espacio para disparar.
///
/// Devuelve `null` cuando ya hay [kMaxBullets] balas activas: el plan indica
/// que no puede haber más de 5 en pantalla. La regla vive aquí (y no en la
/// pantalla) para poder probarla sin widgets.
Bullet? fireBullet({required Ship ship, required int activeBullets}) {
  if (activeBullets >= kMaxBullets) return null;
  return Bullet(
    position: ship.position + forwardVector(ship.angle) * kShipSize,
    angle: ship.angle,
  );
}

/// Avanza las balas y elimina las que ya salieron del área de juego.
///
/// A diferencia de la nave, las balas no se envuelven: desaparecen al salir
/// del rectángulo `[0, ancho] × [0, alto]` (PLAN.md).
void updateBullets({
  required List<Bullet> bullets,
  required double deltaSeconds,
  required Size playArea,
}) {
  for (final bullet in bullets) {
    bullet.position +=
        forwardVector(bullet.angle) * (kBulletSpeed * deltaSeconds);
  }
  bullets.removeWhere(
    (bullet) =>
        bullet.position.dx < 0 ||
        bullet.position.dx > playArea.width ||
        bullet.position.dy < 0 ||
        bullet.position.dy > playArea.height,
  );
}

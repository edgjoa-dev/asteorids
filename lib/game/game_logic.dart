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

// Flama de aceleración (fase 7).
const double kFlameBaseLength = 16; // píxeles detrás del casco
const double kFlameFlickerAmplitude = 5;
const double kFlameFlickerRate = 18; // radianes por segundo
const double kFlameHalfWidth = 5;
const double kFlameOriginRatio = 0.5; // inicio respecto a kShipSize
const double kFlameOuterAlpha = 0.25;
const double kFlameInnerAlpha = 0.5;

// Balas.
const double kBulletSpeed = 520; // píxeles por segundo
const double kBulletLength = 10;
const double kBulletStrokeWidth = 2.5;
const int kMaxBullets = 5; // máximo de balas activas en pantalla
const double kBulletCollisionRadius = 3;

// Asteroides.
const int kInitialAsteroids = 4;
const double kAsteroidLargeRadius = 42;
const double kAsteroidMediumRadius = 26;
const double kAsteroidSmallRadius = 15;
const double kAsteroidLargeSpeed = 55; // píxeles por segundo
const double kAsteroidMediumSpeed = 85;
const double kAsteroidSmallSpeed = 120;
const double kAsteroidStrokeWidth = 2.5;
const double kAsteroidSpawnMargin = 10;
const double kAsteroidMinSpawnDistance = 160; // desde el centro de la nave
const int kAsteroidSpawnAttempts = 50;
const int kAsteroidVertexCount = 10;
const double kAsteroidVertexVariation = 0.22;
const double kAsteroidSplitSpread = math.pi / 5; // 36° a cada lado

// Controles táctiles.
const double kControlButtonSize = 58;
const double kFireButtonSize = 78;
const double kControlGap = 8;
const double kControlBorderRadius = 14;

// Partida.
const int kStartingLives = 3;
const int kAsteroidLargeScore = 20;
const int kAsteroidMediumScore = 50;
const int kAsteroidSmallScore = 100;
const double kInvulnerabilitySeconds = 2;
const double kInvulnerabilityBlinkRate = 10; // alternancias por segundo
const double kShipCollisionRadius = 14; // círculo de choque de la nave
const double kShipDestructionSeconds = 0.5;
const int kExplosionLineCount = 10;
const double kExplosionInnerRadius = 6;
const double kExplosionMaxRadius = 34;
const double kExplosionStrokeWidth = 2.5;

// Bucle del juego.
const double kMaxFrameDeltaSeconds = 0.05; // evita saltos tras una pausa

// Powerups (fase 8).
const double kPowerUpDropChance = 0.15; // probabilidad al destruir un asteroide
const double kPowerUpMinDropIntervalSeconds = 8; // espera entre sueltes
const double kPowerUpTypeFanShotThreshold = 0.5; // ruleta: abanico si se supera
const double kPowerUpDurationSeconds = 5; // duración de ambos efectos
const double kPowerUpLifetimeSeconds = 10; // vida del powerup en el área
const double kPowerUpSpeed = 40; // píxeles por segundo de deriva
const double kPowerUpRadius = 12; // radio del anillo dibujado
const double kPowerUpCollisionRadius =
    kShipCollisionRadius + kPowerUpRadius; // distancia de recogida
const double kPowerUpStrokeWidth = 2.5;
const double kPowerUpBlinkThresholdSeconds = 2;
const double kPowerUpBlinkRate = 6; // alternancias por segundo

// Escudo visible del powerup de inmunidad (fase 8).
const double kShieldRadius = kShipSize * 1.3; // rodea el casco
const double kShieldStrokeWidth = 2;
const double kShieldBaseAlpha = 0.35;
const double kShieldPulseAmplitude = 0.15;
const double kShieldPulseRate = 4; // radianes por segundo

// Disparo en abanico (fase 8).
const int kFanShotCount = 4;
const double kFanShotSpacing = math.pi / 12; // 15° entre balas del abanico
const int kFanShotMaxBullets = 16; // tope mientras dura el abanico

// Barras de tiempo de los poderes activos (fase 10).
const Color kFanShotBarColor = Color(0xFF42A5F5); // azul
const Color kShieldBarColor = Color(0xFFE53935); // rojo
const Color kPowerUpBarTrackColor = Color(0x33FFFFFF); // 20% blanco
const double kPowerUpBarWidth = 96; // píxeles
const double kPowerUpBarHeight = 6; // píxeles
const double kPowerUpSecondsLabelWidth = 36; // ancho fijo del "N s"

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

/// Vector unitario de la suma de las direcciones pulsadas.
///
/// Devuelve [Offset.zero] cuando no hay direcciones o cuando se cancelan
/// (por ejemplo, arriba y abajo a la vez). Se usa para mover la nave y para
/// saber si la flama de aceleración debe dibujarse.
Offset movementVector(Iterable<ControlDirection> heldDirections) {
  var dx = 0.0;
  var dy = 0.0;
  for (final pressed in heldDirections) {
    dx += pressed.unitVector.dx;
    dy += pressed.unitVector.dy;
  }
  final length = math.sqrt(dx * dx + dy * dy);
  if (length == 0) return Offset.zero;
  return Offset(dx / length, dy / length);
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

  final movement = movementVector(heldDirections);
  if (movement == Offset.zero) return; // direcciones opuestas: se cancelan

  final step = kShipSpeed * deltaSeconds;
  ship.position = Offset(
    wrapCoordinate(
      ship.position.dx + movement.dx * step,
      -kShipSize,
      playArea.width + kShipSize,
    ),
    wrapCoordinate(
      ship.position.dy + movement.dy * step,
      -kShipSize,
      playArea.height + kShipSize,
    ),
  );
}

/// Longitud de la flama para una fase de parpadeo.
///
/// Combina dos senos para que el parpadeo no sea un pulso regular; el
/// resultado queda siempre dentro de `base ± amplitud`.
double flameLengthAt(double phase) {
  final wave = 0.65 * math.sin(phase) + 0.35 * math.sin(phase * 2.7 + 1.1);
  return kFlameBaseLength + kFlameFlickerAmplitude * wave;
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

/// Crea las cuatro balas del disparo en abanico si hay espacio para todas.
///
/// Las balas salen de la misma punta de la nave con un ángulo repartido a
/// cada lado de su dirección (`nave ± 22.5°` y `nave ± 7.5°`). Devuelve una
/// lista vacía cuando no caben las [kFanShotCount] balas: mientras dura el
/// abanico el tope pasa a [kFanShotMaxBullets] (fase 8).
List<Bullet> buildFanBullets({required Ship ship, required int activeBullets}) {
  if (activeBullets + kFanShotCount > kFanShotMaxBullets) return const [];
  final origin = ship.position + forwardVector(ship.angle) * kShipSize;
  return [
    for (var index = 0; index < kFanShotCount; index++)
      Bullet(
        position: origin,
        angle: ship.angle + (index - (kFanShotCount - 1) / 2) * kFanShotSpacing,
      ),
  ];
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

/// Sortea si un asteroide destruido suelta un powerup y de qué tipo.
///
/// Las ruletas se pasan como valores para poder probar la lógica sin depender
/// de un `Random` concreto. Devuelve `null` si ya hay un powerup en el área
/// (como máximo uno por vez), si aún no pasó la espera mínima entre sueltes o
/// si la ruleta de probabilidad no tocó (fase 8).
PowerUpType? powerUpFromRolls({
  required double chanceRoll,
  required double typeRoll,
  required double secondsSinceLastDrop,
  required bool powerUpOnField,
}) {
  if (powerUpOnField) return null;
  if (secondsSinceLastDrop < kPowerUpMinDropIntervalSeconds) return null;
  if (chanceRoll >= kPowerUpDropChance) return null;
  return typeRoll < kPowerUpTypeFanShotThreshold
      ? PowerUpType.invulnerability
      : PowerUpType.fanShot;
}

/// Crea un powerup que flota en [position] con deriva en dirección aleatoria.
PowerUp createPowerUp({
  required Offset position,
  required PowerUpType type,
  required math.Random random,
}) {
  return PowerUp(
    position: position,
    angle: random.nextDouble() * 2 * math.pi,
    type: type,
    remainingSeconds: kPowerUpLifetimeSeconds,
  );
}

/// Avanza los powerups con inercia, los envuelve en los bordes y elimina los
/// que agotan su tiempo de vida.
///
/// Usa la misma envoltura que los asteroides, así el poder sale completo antes
/// de reaparecer por el lado opuesto (fase 8).
void updatePowerUps({
  required List<PowerUp> powerUps,
  required double deltaSeconds,
  required Size playArea,
}) {
  for (final powerUp in powerUps) {
    final direction = forwardVector(powerUp.angle);
    final step = kPowerUpSpeed * deltaSeconds;
    final next = powerUp.position + direction * step;
    powerUp.position = Offset(
      wrapCoordinate(next.dx, -kPowerUpRadius, playArea.width + kPowerUpRadius),
      wrapCoordinate(
        next.dy,
        -kPowerUpRadius,
        playArea.height + kPowerUpRadius,
      ),
    );
    powerUp.remainingSeconds -= deltaSeconds;
  }
  powerUps.removeWhere((powerUp) => powerUp.remainingSeconds <= 0);
}

/// Devuelve el primer powerup que toca la nave, o `null` si no hay.
///
/// La distancia combinada es [kPowerUpCollisionRadius] (radio de la nave más
/// radio del anillo), igual que en las demás colisiones por círculos.
PowerUp? findShipPowerUpCollision({
  required Ship ship,
  required Iterable<PowerUp> powerUps,
}) {
  for (final powerUp in powerUps) {
    final distance = (ship.position - powerUp.position).distance;
    if (distance <= kPowerUpCollisionRadius) return powerUp;
  }
  return null;
}

/// Indica si un powerup debe dibujarse según el tiempo que le queda.
///
/// Parpadea al acercarse a su caducía para avisar que va a desaparecer.
bool isPowerUpVisibleDuringBlink(double remainingSeconds) {
  if (remainingSeconds > kPowerUpBlinkThresholdSeconds) return true;
  return (remainingSeconds * kPowerUpBlinkRate).floor().isEven;
}

/// Opacidad del escudo para una fase de pulso.
///
/// Oscila `kShieldBaseAlpha ± kShieldPulseAmplitude` con un seno, así el
/// anillo late sin desaparecer ni competir visualmente con la nave.
double shieldAlphaAt(double phase) {
  return kShieldBaseAlpha + kShieldPulseAmplitude * math.sin(phase);
}

/// Fracción de tiempo restante para la barra de un poder activo (0 a 1).
///
/// Devuelve [0, 1] aunque `total` sea cero o el valor ya esté agotado, así la
/// barra nunca se dibuja fuera de sus límites (fase 10).
double remainingTimeFraction({
  required double remaining,
  required double total,
}) {
  if (total <= 0) return 0;
  return (remaining / total).clamp(0.0, 1.0);
}

/// Radio, velocidad y siguiente tamaño de cada tipo de asteroide.
extension AsteroidSizeMetrics on AsteroidSize {
  double get radius {
    switch (this) {
      case AsteroidSize.large:
        return kAsteroidLargeRadius;
      case AsteroidSize.medium:
        return kAsteroidMediumRadius;
      case AsteroidSize.small:
        return kAsteroidSmallRadius;
    }
  }

  double get speed {
    switch (this) {
      case AsteroidSize.large:
        return kAsteroidLargeSpeed;
      case AsteroidSize.medium:
        return kAsteroidMediumSpeed;
      case AsteroidSize.small:
        return kAsteroidSmallSpeed;
    }
  }

  /// Tamaño en que se divide; `null` si es el más pequeño.
  AsteroidSize? get childSize {
    switch (this) {
      case AsteroidSize.large:
        return AsteroidSize.medium;
      case AsteroidSize.medium:
        return AsteroidSize.small;
      case AsteroidSize.small:
        return null;
    }
  }

  /// Puntos que otorga destruir un asteroide de este tamaño.
  int get points {
    switch (this) {
      case AsteroidSize.large:
        return kAsteroidLargeScore;
      case AsteroidSize.medium:
        return kAsteroidMediumScore;
      case AsteroidSize.small:
        return kAsteroidSmallScore;
    }
  }
}

/// Suma el puntaje de los asteroides destruidos en un impacto.
int scoreForAsteroids(Iterable<Asteroid> asteroids) {
  var total = 0;
  for (final asteroid in asteroids) {
    total += asteroid.size.points;
  }
  return total;
}

/// Genera los vértices de un polígono irregular alrededor del centro.
List<Offset> _buildAsteroidVertices({
  required double radius,
  required math.Random random,
}) {
  final vertices = <Offset>[];
  for (var index = 0; index < kAsteroidVertexCount; index++) {
    final angle = 2 * math.pi * index / kAsteroidVertexCount;
    final variation =
        1 -
        kAsteroidVertexVariation +
        random.nextDouble() * 2 * kAsteroidVertexVariation;
    vertices.add(
      Offset(math.cos(angle), math.sin(angle)) * (radius * variation),
    );
  }
  return vertices;
}

/// Crea un asteroide con forma irregular y una dirección de viaje.
Asteroid createAsteroid({
  required Offset position,
  required AsteroidSize size,
  required double angle,
  required math.Random random,
}) {
  return Asteroid(
    position: position,
    angle: angle,
    size: size,
    vertices: _buildAsteroidVertices(radius: size.radius, random: random),
  );
}

/// Elige un punto aleatorio dentro del área, lo más lejos posible de la nave.
///
/// Intenta [kAsteroidSpawnAttempts] veces; si el área es demasiado pequeña
/// para respetar [kAsteroidMinSpawnDistance], devuelve la candidata más lejana
/// en lugar de repetir el sorteo sin fin.
Offset _randomSpawnPosition({
  required Size playArea,
  required Offset shipPosition,
  required double radius,
  required math.Random random,
}) {
  final minX = radius + kAsteroidSpawnMargin;
  final minY = radius + kAsteroidSpawnMargin;
  final maxX = playArea.width - radius - kAsteroidSpawnMargin;
  final maxY = playArea.height - radius - kAsteroidSpawnMargin;

  // Área demasiado estrecha: no hay margen para sortear.
  if (maxX <= minX || maxY <= minY) return playArea.center(Offset.zero);

  var best = Offset(minX, minY);
  var bestDistance = -1.0;
  for (var attempt = 0; attempt < kAsteroidSpawnAttempts; attempt++) {
    final candidate = Offset(
      minX + random.nextDouble() * (maxX - minX),
      minY + random.nextDouble() * (maxY - minY),
    );
    final distance = (candidate - shipPosition).distance;
    if (distance > bestDistance) {
      best = candidate;
      bestDistance = distance;
    }
    if (distance >= kAsteroidMinSpawnDistance) return candidate;
  }
  return best;
}

/// Cantidad de asteroides grandes de una oleada.
///
/// La primera oleada mantiene [kInitialAsteroids] y cada una siguiente suma
/// uno (PLAN.md).
int asteroidCountForWave(int wave) {
  if (wave < 1) return kInitialAsteroids;
  return kInitialAsteroids + wave - 1;
}

/// Crea una oleada de asteroides grandes lejos de la nave.
List<Asteroid> spawnAsteroids({
  required Size playArea,
  required Offset shipPosition,
  required math.Random random,
  int count = kInitialAsteroids,
}) {
  return [
    for (var index = 0; index < count; index++)
      createAsteroid(
        position: _randomSpawnPosition(
          playArea: playArea,
          shipPosition: shipPosition,
          radius: kAsteroidLargeRadius,
          random: random,
        ),
        size: AsteroidSize.large,
        angle: random.nextDouble() * 2 * math.pi,
        random: random,
      ),
  ];
}

/// Avanza los asteroides en línea recta y los envuelve al salir del área.
void updateAsteroids({
  required List<Asteroid> asteroids,
  required double deltaSeconds,
  required Size playArea,
}) {
  for (final asteroid in asteroids) {
    final radius = asteroid.size.radius;
    final step = asteroid.size.speed * deltaSeconds;
    final next = asteroid.position + forwardVector(asteroid.angle) * step;
    asteroid.position = Offset(
      wrapCoordinate(next.dx, -radius, playArea.width + radius),
      wrapCoordinate(next.dy, -radius, playArea.height + radius),
    );
  }
}

/// Divide un asteroide en dos del tamaño inmediatamente inferior.
///
/// Los hijos nacen en el centro del padre y salen en diagonal respecto a su
/// dirección. Un asteroide pequeño desaparece y devuelve una lista vacía.
List<Asteroid> splitAsteroid({
  required Asteroid asteroid,
  required math.Random random,
}) {
  final childSize = asteroid.size.childSize;
  if (childSize == null) return const [];
  return [
    for (final sign in const [-1.0, 1.0])
      createAsteroid(
        position: asteroid.position,
        size: childSize,
        angle: asteroid.angle + sign * kAsteroidSplitSpread,
        random: random,
      ),
  ];
}

/// Resuelve los impactos de balas contra asteroides y devuelve los destruidos.
///
/// Cada bala impacta como máximo un asteroide. Los asteroides destruidos se
/// reemplazan por sus hijos; uno pequeño no deja hijos.
List<Asteroid> resolveBulletAsteroidCollisions({
  required List<Bullet> bullets,
  required List<Asteroid> asteroids,
  required math.Random random,
}) {
  final consumedBullets = <Bullet>{};
  final destroyed = <Asteroid>[];

  for (final bullet in bullets) {
    for (final asteroid in asteroids) {
      if (destroyed.contains(asteroid)) continue;
      final hitDistance = asteroid.size.radius + kBulletCollisionRadius;
      if ((bullet.position - asteroid.position).distance <= hitDistance) {
        consumedBullets.add(bullet);
        destroyed.add(asteroid);
        break;
      }
    }
  }

  bullets.removeWhere(consumedBullets.contains);
  asteroids.removeWhere(destroyed.contains);
  for (final asteroid in destroyed) {
    asteroids.addAll(splitAsteroid(asteroid: asteroid, random: random));
  }
  return destroyed;
}

/// Destruye los asteroides que tocan el anillo del escudo y los divide.
///
/// Mismo tratamiento que un impacto de bala, pero usando [kShieldRadius] como
/// círculo de impacto: así el escudo rompe el asteroide al tocar el anillo
/// visible. Los hijos se agregan al terminar de recorrer la lista, de modo
/// que solo se divide un nivel por tick y la cascada continúa en los
/// siguientes (fase 8).
List<Asteroid> resolveShieldAsteroidCollisions({
  required Ship ship,
  required List<Asteroid> asteroids,
  required math.Random random,
}) {
  final destroyed = <Asteroid>[];
  for (final asteroid in asteroids) {
    final hitDistance = kShieldRadius + asteroid.size.radius;
    if ((ship.position - asteroid.position).distance <= hitDistance) {
      destroyed.add(asteroid);
    }
  }
  if (destroyed.isEmpty) return const [];
  asteroids.removeWhere(destroyed.contains);
  for (final asteroid in destroyed) {
    asteroids.addAll(splitAsteroid(asteroid: asteroid, random: random));
  }
  return destroyed;
}

/// Comprueba si el círculo de la nave toca el círculo de un asteroide.
bool shipCollidesWithAsteroid({
  required Ship ship,
  required Asteroid asteroid,
}) {
  final hitDistance = kShipCollisionRadius + asteroid.size.radius;
  return (ship.position - asteroid.position).distance <= hitDistance;
}

/// Devuelve el primer asteroide que choca con la nave, o `null` si no hay.
Asteroid? findShipAsteroidCollision({
  required Ship ship,
  required Iterable<Asteroid> asteroids,
}) {
  for (final asteroid in asteroids) {
    if (shipCollidesWithAsteroid(ship: ship, asteroid: asteroid)) {
      return asteroid;
    }
  }
  return null;
}

/// Indica si la nave debe dibujarse según el tiempo de invulnerabilidad.
///
/// Durante la invulnerabilidad parpadea para avisar que los choques no
/// cuentan; con el tiempo agotado siempre está visible.
bool isShipVisibleDuringInvulnerability(double remainingSeconds) {
  if (remainingSeconds <= 0) return true;
  return (remainingSeconds * kInvulnerabilityBlinkRate).floor().isEven;
}

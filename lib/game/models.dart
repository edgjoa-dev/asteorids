import 'dart:ui' show Offset;

/// Entidades del juego.
///
/// La nave existe desde la fase 2, `Bullet` desde la fase 4, `Asteroid`
/// desde la fase 5 y `PowerUp` desde la fase 8.
class Ship {
  /// Posición en píxeles dentro del área de juego.
  ///
  /// Se centra al conocerse el tamaño real del área en el primer layout.
  Offset position = Offset.zero;

  /// Ángulo en radianes respecto a la vertical; `0` apunta hacia arriba.
  double angle = 0;
}

/// Bala disparada por la nave.
///
/// Viaja en línea recta en la dirección de la nave en el momento del disparo
/// y desaparece al salir del área de juego (no se envuelve como la nave).
class Bullet {
  Bullet({required this.position, required this.angle});

  /// Posición en píxeles dentro del área de juego.
  Offset position;

  /// Ángulo en radianes respecto a la vertical; `0` apunta hacia arriba.
  final double angle;
}

/// Tamaño de un asteroide. La división va grande → mediano → pequeño.
enum AsteroidSize { large, medium, small }

/// Asteroide que cruza el área en línea recta y se divide al ser destruido.
class Asteroid {
  Asteroid({
    required this.position,
    required this.angle,
    required this.size,
    required this.vertices,
  });

  /// Posición en píxeles dentro del área de juego.
  Offset position;

  /// Ángulo de viaje en radianes respecto a la vertical; `0` apunta arriba.
  final double angle;

  /// Tamaño actual; determina radio, velocidad y división.
  final AsteroidSize size;

  /// Vértices del polígono irregular, relativos al centro.
  ///
  /// Se generan una sola vez para que la silueta no parpadee entre cuadros.
  final List<Offset> vertices;
}

/// Efecto que otorga un powerup al recogerlo (fase 8).
enum PowerUpType {
  /// Cinco segundos sin recibir daño.
  invulnerability,

  /// Cinco segundos de disparo en abanico de cuatro balas.
  fanShot,
}

/// Powerup que flota con inercia en el área de juego hasta ser recogido.
///
/// Nace en el punto de un asteroide destruido, viaja en línea recta y se
/// envuelve por los bordes como los asteroides. Desaparece al agotar su
/// `remainingSeconds`.
class PowerUp {
  PowerUp({
    required this.position,
    required this.angle,
    required this.type,
    required this.remainingSeconds,
  });

  /// Posición en píxeles dentro del área de juego.
  Offset position;

  /// Ángulo de deriva en radianes respecto a la vertical; `0` apunta arriba.
  final double angle;

  /// Efecto que otorga al recogerlo.
  final PowerUpType type;

  /// Segundos que quedan antes de desaparecer.
  double remainingSeconds;
}

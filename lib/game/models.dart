import 'dart:ui' show Offset;

/// Entidades del juego.
///
/// La nave existe desde la fase 2, `Bullet` desde la fase 4 y `Asteroid`
/// llegará en la fase 5, para no dejar código sin usar.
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

import 'dart:ui' show Offset;

/// Entidades del juego.
///
/// La nave existe desde la fase 2. `Bullet` llega en la fase 4 y `Asteroid`
/// en la fase 5, para no dejar código sin usar.
class Ship {
  /// Posición en píxeles dentro del área de juego.
  ///
  /// Se centra al conocerse el tamaño real del área en el primer layout.
  Offset position = Offset.zero;

  /// Ángulo en radianes respecto a la vertical; `0` apunta hacia arriba.
  double angle = 0;
}

import 'dart:ui' show Path;

import 'game_logic.dart';

/// Formas disponibles para la nave (fase 7).
///
/// El skin es solo visual: no cambia el radio de colisión ni la velocidad.
enum ShipSkin { classic, dart, arrow, falcon, scout }

extension ShipSkinInfo on ShipSkin {
  /// Nombre que se muestra en el selector.
  String get label {
    switch (this) {
      case ShipSkin.classic:
        return 'Clásica';
      case ShipSkin.dart:
        return 'Dardo';
      case ShipSkin.arrow:
        return 'Flecha';
      case ShipSkin.falcon:
        return 'Caza';
      case ShipSkin.scout:
        return 'Explorador';
    }
  }
}

/// Silueta de la skin en coordenadas locales, apuntando hacia arriba.
///
/// Todas las formas quedan dentro del cuadro `[-kShipSize, kShipSize]`, así el
/// juego y los previews del selector comparten la misma escala. La usan tanto
/// `GamePainter` como el selector de skins.
Path shipPathFor(ShipSkin skin) {
  switch (skin) {
    case ShipSkin.classic:
      return Path()
        ..moveTo(0, -kShipSize)
        ..lineTo(-kShipSize * 0.7, kShipSize * 0.6)
        ..lineTo(0, kShipSize * 0.2)
        ..lineTo(kShipSize * 0.7, kShipSize * 0.6)
        ..close();
    case ShipSkin.dart:
      // Rombo alargado con la popa en punta.
      return Path()
        ..moveTo(0, -kShipSize)
        ..lineTo(-kShipSize * 0.35, kShipSize * 0.35)
        ..lineTo(0, kShipSize * 0.6)
        ..lineTo(kShipSize * 0.35, kShipSize * 0.35)
        ..close();
    case ShipSkin.arrow:
      // Galón ancho con muesca central.
      return Path()
        ..moveTo(0, -kShipSize)
        ..lineTo(-kShipSize * 0.8, kShipSize * 0.55)
        ..lineTo(-kShipSize * 0.4, kShipSize * 0.2)
        ..lineTo(0, kShipSize * 0.5)
        ..lineTo(kShipSize * 0.4, kShipSize * 0.2)
        ..lineTo(kShipSize * 0.8, kShipSize * 0.55)
        ..close();
    case ShipSkin.falcon:
      // Caza con alas barridas hacia atrás.
      return Path()
        ..moveTo(0, -kShipSize)
        ..lineTo(-kShipSize * 0.25, -kShipSize * 0.1)
        ..lineTo(-kShipSize * 0.9, kShipSize * 0.35)
        ..lineTo(-kShipSize * 0.55, kShipSize * 0.6)
        ..lineTo(0, kShipSize * 0.35)
        ..lineTo(kShipSize * 0.55, kShipSize * 0.6)
        ..lineTo(kShipSize * 0.9, kShipSize * 0.35)
        ..lineTo(kShipSize * 0.25, -kShipSize * 0.1)
        ..close();
    case ShipSkin.scout:
      // Casco hexagonal ancho.
      return Path()
        ..moveTo(0, -kShipSize * 0.9)
        ..lineTo(-kShipSize * 0.5, -kShipSize * 0.4)
        ..lineTo(-kShipSize * 0.7, kShipSize * 0.3)
        ..lineTo(0, kShipSize * 0.6)
        ..lineTo(kShipSize * 0.7, kShipSize * 0.3)
        ..lineTo(kShipSize * 0.5, -kShipSize * 0.4)
        ..close();
  }
}

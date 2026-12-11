import 'dart:math' as math;
import 'dart:ui' show Offset, Size;

import 'package:asteroids_app/game/game_logic.dart';
import 'package:asteroids_app/game/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ControlDirectionMotion', () {
    test('mapea cada dirección a su ángulo', () {
      expect(ControlDirection.up.angle, 0);
      expect(ControlDirection.right.angle, closeTo(math.pi / 2, 1e-9));
      expect(ControlDirection.down.angle, closeTo(math.pi, 1e-9));
      expect(ControlDirection.left.angle, closeTo(-math.pi / 2, 1e-9));
    });

    test('devuelve un vector unitario por dirección', () {
      expect(ControlDirection.up.unitVector, const Offset(0, -1));
      expect(ControlDirection.right.unitVector, const Offset(1, 0));
      expect(ControlDirection.down.unitVector, const Offset(0, 1));
      expect(ControlDirection.left.unitVector, const Offset(-1, 0));
    });
  });

  group('wrapCoordinate', () {
    test('conserva los valores dentro del rango', () {
      expect(wrapCoordinate(5, 0, 10), 5);
      expect(wrapCoordinate(0, 0, 10), 0);
    });

    test('envuelve al salir por el extremo superior', () {
      expect(wrapCoordinate(12, 0, 10), 2);
      expect(wrapCoordinate(10, 0, 10), 0);
    });

    test('envuelve al salir por el extremo inferior', () {
      expect(wrapCoordinate(-2, 0, 10), 8);
    });
  });

  group('updateShip', () {
    const playArea = Size(100, 200);
    const center = Offset(50, 100);

    Ship newShip() => Ship()
      ..position = center
      ..angle = 0;

    test('sin direcciones pulsadas no cambia nada', () {
      final ship = newShip();

      updateShip(
        ship: ship,
        heldDirections: const [],
        deltaSeconds: 1,
        playArea: playArea,
      );

      expect(ship.position, center);
      expect(ship.angle, 0);
    });

    test('se mueve en la dirección pulsada según el delta', () {
      final ship = newShip();

      updateShip(
        ship: ship,
        heldDirections: const [ControlDirection.right],
        deltaSeconds: 0.1,
        playArea: playArea,
      );

      expect(ship.position.dx, closeTo(50 + kShipSpeed * 0.1, 1e-9));
      expect(ship.position.dy, closeTo(100, 1e-9));
      expect(ship.angle, closeTo(math.pi / 2, 1e-9));
    });

    test('delta cero solo actualiza la orientación', () {
      final ship = newShip();

      updateShip(
        ship: ship,
        heldDirections: const [ControlDirection.down],
        deltaSeconds: 0,
        playArea: playArea,
      );

      expect(ship.position, center);
      expect(ship.angle, closeTo(math.pi, 1e-9));
    });

    test('dos direcciones a la vez producen diagonal sin cambiar velocidad',
        () {
      final ship = newShip();

      updateShip(
        ship: ship,
        heldDirections: const [ControlDirection.up, ControlDirection.right],
        deltaSeconds: 0.1,
        playArea: playArea,
      );

      final distance = (ship.position - center).distance;
      expect(distance, closeTo(kShipSpeed * 0.1, 1e-9));
      expect(ship.position.dx, greaterThan(center.dx));
      expect(ship.position.dy, lessThan(center.dy));
      // La nave apunta a la última dirección pulsada.
      expect(ship.angle, closeTo(math.pi / 2, 1e-9));
    });

    test('direcciones opuestas se cancelan', () {
      final ship = newShip();

      updateShip(
        ship: ship,
        heldDirections: const [ControlDirection.up, ControlDirection.down],
        deltaSeconds: 0.1,
        playArea: playArea,
      );

      expect(ship.position, center);
      expect(ship.angle, closeTo(math.pi, 1e-9));
    });

    test('apunta a la última dirección pulsada', () {
      final ship = newShip();

      updateShip(
        ship: ship,
        heldDirections: const [ControlDirection.right, ControlDirection.left],
        deltaSeconds: 0.1,
        playArea: playArea,
      );

      expect(ship.angle, closeTo(-math.pi / 2, 1e-9));
    });

    test('se envuelve al salir por la derecha', () {
      final ship = newShip()..position = const Offset(100, 100);

      updateShip(
        ship: ship,
        heldDirections: const [ControlDirection.right],
        deltaSeconds: 0.1,
        playArea: playArea,
      );

      // 100 + 26 se pasa del límite (124) y reaparece cerca del borde
      // izquierdo (-24).
      expect(ship.position.dx, closeTo(-22, 1e-9));
      expect(ship.position.dy, closeTo(100, 1e-9));
    });

    test('se envuelve al salir por arriba', () {
      final ship = newShip()..position = const Offset(50, 0);

      updateShip(
        ship: ship,
        heldDirections: const [ControlDirection.up],
        deltaSeconds: 0.1,
        playArea: playArea,
      );

      // 0 - 26 se pasa del límite (-24) y reaparece cerca del borde
      // inferior (224).
      expect(ship.position.dy, closeTo(222, 1e-9));
      expect(ship.position.dx, closeTo(50, 1e-9));
    });
  });
}

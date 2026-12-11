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

  group('forwardVector', () {
    test('apunta arriba, derecha y abajo para los ángulos base', () {
      final up = forwardVector(0);
      final right = forwardVector(math.pi / 2);
      final down = forwardVector(math.pi);

      expect(up.dx, closeTo(0, 1e-9));
      expect(up.dy, closeTo(-1, 1e-9));
      expect(right.dx, closeTo(1, 1e-9));
      expect(right.dy, closeTo(0, 1e-9));
      expect(down.dx, closeTo(0, 1e-9));
      expect(down.dy, closeTo(1, 1e-9));
    });
  });

  group('fireBullet', () {
    test('crea la bala en la punta de la nave apuntando arriba', () {
      final ship = Ship()
        ..position = const Offset(50, 100)
        ..angle = 0;

      final bullet = fireBullet(ship: ship, activeBullets: 0);

      expect(bullet, isNotNull);
      expect(bullet!.position.dx, closeTo(50, 1e-9));
      expect(bullet.position.dy, closeTo(100 - kShipSize, 1e-9));
      expect(bullet.angle, 0);
    });

    test('hereda el ángulo de la nave y nace en esa punta', () {
      final ship = Ship()
        ..position = const Offset(50, 100)
        ..angle = math.pi / 2;

      final bullet = fireBullet(ship: ship, activeBullets: 0);

      expect(bullet, isNotNull);
      expect(bullet!.position.dx, closeTo(50 + kShipSize, 1e-9));
      expect(bullet.position.dy, closeTo(100, 1e-9));
      expect(bullet.angle, closeTo(math.pi / 2, 1e-9));
    });

    test('no crea balas al llegar al máximo en pantalla', () {
      final ship = Ship();

      expect(fireBullet(ship: ship, activeBullets: kMaxBullets), isNull);
      expect(fireBullet(ship: ship, activeBullets: kMaxBullets - 1), isNotNull);
    });
  });

  group('updateBullets', () {
    const playArea = Size(200, 300);

    test('mueve cada bala según su ángulo y el delta', () {
      final bullets = [
        Bullet(position: const Offset(100, 150), angle: math.pi / 2),
        Bullet(position: const Offset(100, 150), angle: 0),
      ];

      updateBullets(bullets: bullets, deltaSeconds: 0.1, playArea: playArea);

      expect(bullets[0].position.dx, closeTo(100 + kBulletSpeed * 0.1, 1e-9));
      expect(bullets[0].position.dy, closeTo(150, 1e-9));
      expect(bullets[1].position.dx, closeTo(100, 1e-9));
      expect(bullets[1].position.dy, closeTo(150 - kBulletSpeed * 0.1, 1e-9));
    });

    test('elimina las balas que salen por cualquier borde', () {
      final bullets = [
        Bullet(position: const Offset(-1, 150), angle: 0),
        Bullet(position: const Offset(201, 150), angle: 0),
        Bullet(position: const Offset(100, -1), angle: 0),
        Bullet(position: const Offset(100, 301), angle: 0),
        Bullet(position: const Offset(100, 150), angle: 0),
      ];

      updateBullets(bullets: bullets, deltaSeconds: 0, playArea: playArea);

      expect(bullets, hasLength(1));
      expect(bullets.single.position, const Offset(100, 150));
    });
  });

  group('AsteroidSizeMetrics', () {
    test('asigna radio y velocidad a cada tamaño', () {
      expect(AsteroidSize.large.radius, kAsteroidLargeRadius);
      expect(AsteroidSize.large.speed, kAsteroidLargeSpeed);
      expect(AsteroidSize.medium.radius, kAsteroidMediumRadius);
      expect(AsteroidSize.medium.speed, kAsteroidMediumSpeed);
      expect(AsteroidSize.small.radius, kAsteroidSmallRadius);
      expect(AsteroidSize.small.speed, kAsteroidSmallSpeed);
    });

    test('encadena la división hasta desaparecer', () {
      expect(AsteroidSize.large.childSize, AsteroidSize.medium);
      expect(AsteroidSize.medium.childSize, AsteroidSize.small);
      expect(AsteroidSize.small.childSize, isNull);
    });
  });

  group('spawnAsteroids', () {
    const playArea = Size(400, 600);
    const shipPosition = Offset(200, 300);

    test('crea la oleada inicial de cuatro asteroides grandes', () {
      final asteroids = spawnAsteroids(
        playArea: playArea,
        shipPosition: shipPosition,
        random: math.Random(1),
      );

      expect(asteroids, hasLength(kInitialAsteroids));
      for (final asteroid in asteroids) {
        expect(asteroid.size, AsteroidSize.large);
        expect(asteroid.vertices, hasLength(kAsteroidVertexCount));
        expect(
          (asteroid.position - shipPosition).distance,
          greaterThanOrEqualTo(kAsteroidMinSpawnDistance),
        );
      }
    });

    test('mantiene los asteroides dentro del área con margen', () {
      final margin = kAsteroidLargeRadius + kAsteroidSpawnMargin;

      for (var seed = 0; seed < 20; seed++) {
        final asteroids = spawnAsteroids(
          playArea: playArea,
          shipPosition: shipPosition,
          random: math.Random(seed),
        );

        for (final asteroid in asteroids) {
          expect(asteroid.position.dx, greaterThanOrEqualTo(margin));
          expect(
            asteroid.position.dx,
            lessThanOrEqualTo(playArea.width - margin),
          );
          expect(asteroid.position.dy, greaterThanOrEqualTo(margin));
          expect(
            asteroid.position.dy,
            lessThanOrEqualTo(playArea.height - margin),
          );
        }
      }
    });
  });

  group('createAsteroid', () {
    test('genera vértices irregulares alrededor del radio', () {
      const radius = kAsteroidMediumRadius;
      final minDistance = radius * (1 - kAsteroidVertexVariation);
      final maxDistance = radius * (1 + kAsteroidVertexVariation);

      final asteroid = createAsteroid(
        position: Offset.zero,
        size: AsteroidSize.medium,
        angle: 0,
        random: math.Random(3),
      );

      expect(asteroid.vertices, hasLength(kAsteroidVertexCount));
      for (final vertex in asteroid.vertices) {
        expect(vertex.distance, greaterThanOrEqualTo(minDistance - 1e-9));
        expect(vertex.distance, lessThanOrEqualTo(maxDistance + 1e-9));
      }
    });
  });

  group('updateAsteroids', () {
    const playArea = Size(200, 300);

    test('mueve el asteroide en la dirección de su ángulo', () {
      final asteroid = Asteroid(
        position: const Offset(100, 150),
        angle: math.pi / 2,
        size: AsteroidSize.small,
        vertices: const [],
      );

      updateAsteroids(
        asteroids: [asteroid],
        deltaSeconds: 0.1,
        playArea: playArea,
      );

      expect(
        asteroid.position.dx,
        closeTo(100 + kAsteroidSmallSpeed * 0.1, 1e-9),
      );
      expect(asteroid.position.dy, closeTo(150, 1e-9));
    });

    test('envuelve por los cuatro bordes', () {
      final asteroids = [
        Asteroid(
          position: const Offset(220, 150),
          angle: 0,
          size: AsteroidSize.small,
          vertices: const [],
        ),
        Asteroid(
          position: const Offset(-20, 150),
          angle: 0,
          size: AsteroidSize.small,
          vertices: const [],
        ),
        Asteroid(
          position: const Offset(100, 320),
          angle: 0,
          size: AsteroidSize.small,
          vertices: const [],
        ),
        Asteroid(
          position: const Offset(100, -20),
          angle: 0,
          size: AsteroidSize.small,
          vertices: const [],
        ),
      ];

      updateAsteroids(
        asteroids: asteroids,
        deltaSeconds: 0,
        playArea: playArea,
      );

      expect(asteroids[0].position, const Offset(-10, 150));
      expect(asteroids[1].position, const Offset(210, 150));
      expect(asteroids[2].position, const Offset(100, -10));
      expect(asteroids[3].position, const Offset(100, 310));
    });
  });

  group('splitAsteroid', () {
    test('divide un grande en dos medianos', () {
      final parent = createAsteroid(
        position: const Offset(100, 100),
        size: AsteroidSize.large,
        angle: math.pi / 2,
        random: math.Random(1),
      );

      final children = splitAsteroid(
        asteroid: parent,
        random: math.Random(2),
      );

      expect(children, hasLength(2));
      for (final child in children) {
        expect(child.size, AsteroidSize.medium);
        expect(child.position, parent.position);
        expect(child.vertices, hasLength(kAsteroidVertexCount));
      }
      expect(
        children[0].angle,
        closeTo(math.pi / 2 - kAsteroidSplitSpread, 1e-9),
      );
      expect(
        children[1].angle,
        closeTo(math.pi / 2 + kAsteroidSplitSpread, 1e-9),
      );
    });

    test('divide un mediano en dos pequeños', () {
      final parent = createAsteroid(
        position: const Offset(50, 60),
        size: AsteroidSize.medium,
        angle: 0,
        random: math.Random(3),
      );

      final children = splitAsteroid(
        asteroid: parent,
        random: math.Random(4),
      );

      expect(children, hasLength(2));
      expect(children.every((child) => child.size == AsteroidSize.small), isTrue);
    });

    test('un pequeño no deja hijos', () {
      final parent = createAsteroid(
        position: const Offset(50, 60),
        size: AsteroidSize.small,
        angle: 0,
        random: math.Random(5),
      );

      expect(
        splitAsteroid(asteroid: parent, random: math.Random(6)),
        isEmpty,
      );
    });
  });

  group('resolveBulletAsteroidCollisions', () {
    Asteroid smallAt(Offset position) => createAsteroid(
          position: position,
          size: AsteroidSize.small,
          angle: 0,
          random: math.Random(1),
        );

    test('una bala dentro del radio destruye el asteroide y se consume', () {
      final bullet = Bullet(position: const Offset(100, 100), angle: 0);
      final asteroid = smallAt(const Offset(100, 110));
      final bullets = [bullet];
      final asteroids = [asteroid];

      final destroyed = resolveBulletAsteroidCollisions(
        bullets: bullets,
        asteroids: asteroids,
        random: math.Random(2),
      );

      expect(destroyed, [asteroid]);
      expect(bullets, isEmpty);
      expect(asteroids, isEmpty); // un pequeño no deja hijos
    });

    test('una bala fuera del radio no impacta', () {
      final bullets = [
        Bullet(position: const Offset(100, 100), angle: 0),
      ];
      final asteroids = [smallAt(const Offset(100, 150))];

      final destroyed = resolveBulletAsteroidCollisions(
        bullets: bullets,
        asteroids: asteroids,
        random: math.Random(2),
      );

      expect(destroyed, isEmpty);
      expect(bullets, hasLength(1));
      expect(asteroids, hasLength(1));
    });

    test('un impacto grande deja dos medianos en su lugar', () {
      final bullets = [
        Bullet(position: const Offset(100, 100), angle: 0),
      ];
      final asteroids = [
        createAsteroid(
          position: const Offset(100, 100),
          size: AsteroidSize.large,
          angle: 0,
          random: math.Random(3),
        ),
      ];

      resolveBulletAsteroidCollisions(
        bullets: bullets,
        asteroids: asteroids,
        random: math.Random(4),
      );

      expect(bullets, isEmpty);
      expect(asteroids, hasLength(2));
      expect(
        asteroids.every((asteroid) => asteroid.size == AsteroidSize.medium),
        isTrue,
      );
    });

    test('una bala impacta como máximo un asteroide', () {
      final bullets = [
        Bullet(position: const Offset(100, 100), angle: 0),
      ];
      final asteroids = [
        smallAt(const Offset(100, 100)),
        smallAt(const Offset(100, 100)),
      ];

      final destroyed = resolveBulletAsteroidCollisions(
        bullets: bullets,
        asteroids: asteroids,
        random: math.Random(2),
      );

      expect(destroyed, hasLength(1));
      expect(bullets, isEmpty);
      expect(asteroids, hasLength(1));
    });

    test('dos balas pueden destruir dos asteroides', () {
      final bullets = [
        Bullet(position: const Offset(100, 100), angle: 0),
        Bullet(position: const Offset(100, 200), angle: 0),
      ];
      final asteroids = [
        smallAt(const Offset(105, 100)),
        smallAt(const Offset(100, 205)),
      ];

      final destroyed = resolveBulletAsteroidCollisions(
        bullets: bullets,
        asteroids: asteroids,
        random: math.Random(2),
      );

      expect(destroyed, hasLength(2));
      expect(bullets, isEmpty);
      expect(asteroids, isEmpty);
    });
  });
}

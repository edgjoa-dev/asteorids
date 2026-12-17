import 'dart:math' as math;
import 'dart:ui' show Offset, Size;

import 'package:asteroids_app/game/game_logic.dart';
import 'package:asteroids_app/game/models.dart';
import 'package:asteroids_app/game/ship_skin.dart';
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

    test(
      'dos direcciones a la vez producen diagonal sin cambiar velocidad',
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
      },
    );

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

  group('movementVector', () {
    test('sin direcciones no hay movimiento', () {
      expect(movementVector(const []), Offset.zero);
    });

    test('una dirección devuelve su vector unitario', () {
      expect(movementVector(const [ControlDirection.up]), const Offset(0, -1));
      expect(
        movementVector(const [ControlDirection.right]),
        const Offset(1, 0),
      );
    });

    test('la diagonal se normaliza', () {
      final movement = movementVector(const [
        ControlDirection.up,
        ControlDirection.right,
      ]);

      expect(
        math.sqrt(movement.dx * movement.dx + movement.dy * movement.dy),
        closeTo(1, 1e-9),
      );
      expect(movement.dx, closeTo(1 / math.sqrt(2), 1e-9));
      expect(movement.dy, closeTo(-1 / math.sqrt(2), 1e-9));
    });

    test('las direcciones opuestas se cancelan', () {
      expect(
        movementVector(const [ControlDirection.up, ControlDirection.down]),
        Offset.zero,
      );
      expect(
        movementVector(const [ControlDirection.left, ControlDirection.right]),
        Offset.zero,
      );
    });
  });

  group('flameLengthAt', () {
    test('se mantiene dentro de base ± amplitud', () {
      for (var index = 0; index < 200; index++) {
        final length = flameLengthAt(index * 0.37);

        expect(
          length,
          greaterThanOrEqualTo(
            kFlameBaseLength - kFlameFlickerAmplitude - 1e-9,
          ),
        );
        expect(
          length,
          lessThanOrEqualTo(kFlameBaseLength + kFlameFlickerAmplitude + 1e-9),
        );
      }
    });
  });

  group('ShipSkin', () {
    test('ofrece al menos cinco skins', () {
      expect(ShipSkin.values.length, greaterThanOrEqualTo(5));
    });

    test('cada skin tiene una etiqueta única', () {
      final labels = ShipSkin.values.map((skin) => skin.label).toList();

      expect(labels.toSet(), hasLength(labels.length));
      for (final label in labels) {
        expect(label, isNotEmpty);
      }
    });

    test('cada silueta queda dentro del cuadro de la nave', () {
      for (final skin in ShipSkin.values) {
        final bounds = shipPathFor(skin).getBounds();

        expect(bounds.isEmpty, isFalse);
        expect(bounds.left, greaterThanOrEqualTo(-kShipSize));
        expect(bounds.right, lessThanOrEqualTo(kShipSize));
        expect(bounds.top, greaterThanOrEqualTo(-kShipSize));
        expect(bounds.bottom, lessThanOrEqualTo(kShipSize));
      }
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

    test('asigna el puntaje de cada tamaño', () {
      expect(AsteroidSize.large.points, 20);
      expect(AsteroidSize.medium.points, 50);
      expect(AsteroidSize.small.points, 100);
    });
  });

  group('scoreForAsteroids', () {
    Asteroid asteroidOf(AsteroidSize size) => Asteroid(
      position: Offset.zero,
      angle: 0,
      size: size,
      vertices: const [],
    );

    test('suma el puntaje de todos los destruidos', () {
      final destroyed = [
        asteroidOf(AsteroidSize.large),
        asteroidOf(AsteroidSize.medium),
        asteroidOf(AsteroidSize.small),
      ];

      expect(scoreForAsteroids(destroyed), 170);
    });

    test('devuelve cero sin asteroides', () {
      expect(scoreForAsteroids(const []), 0);
    });
  });

  group('asteroidCountForWave', () {
    test('empieza en cuatro y suma uno por oleada', () {
      expect(asteroidCountForWave(1), 4);
      expect(asteroidCountForWave(2), 5);
      expect(asteroidCountForWave(3), 6);
    });

    test('una oleada inválida usa la cantidad inicial', () {
      expect(asteroidCountForWave(0), 4);
      expect(asteroidCountForWave(-3), 4);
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

      final children = splitAsteroid(asteroid: parent, random: math.Random(2));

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

      final children = splitAsteroid(asteroid: parent, random: math.Random(4));

      expect(children, hasLength(2));
      expect(
        children.every((child) => child.size == AsteroidSize.small),
        isTrue,
      );
    });

    test('un pequeño no deja hijos', () {
      final parent = createAsteroid(
        position: const Offset(50, 60),
        size: AsteroidSize.small,
        angle: 0,
        random: math.Random(5),
      );

      expect(splitAsteroid(asteroid: parent, random: math.Random(6)), isEmpty);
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
      final bullets = [Bullet(position: const Offset(100, 100), angle: 0)];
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
      final bullets = [Bullet(position: const Offset(100, 100), angle: 0)];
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
      final bullets = [Bullet(position: const Offset(100, 100), angle: 0)];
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

  group('resolveShieldAsteroidCollisions', () {
    Ship shipAt(Offset position) => Ship()..position = position;

    Asteroid asteroidAt(Offset position, AsteroidSize size) =>
        Asteroid(position: position, angle: 0, size: size, vertices: const []);

    test('destruye un asteroide que toca el anillo y lo divide', () {
      final ship = shipAt(const Offset(100, 100));
      final large = asteroidAt(
        Offset(100 + kShieldRadius + kAsteroidLargeRadius - 1, 100),
        AsteroidSize.large,
      );
      final asteroids = [large];

      final destroyed = resolveShieldAsteroidCollisions(
        ship: ship,
        asteroids: asteroids,
        random: math.Random(1),
      );

      expect(destroyed, [large]);
      expect(asteroids, hasLength(2));
      expect(
        asteroids.every((asteroid) => asteroid.size == AsteroidSize.medium),
        isTrue,
      );
    });

    test('rompe en el anillo aunque el asteroide esté fuera del casco', () {
      final ship = shipAt(const Offset(100, 100));
      // 38 px: fuera del radio de la nave (14) pero dentro del anillo.
      final asteroid = asteroidAt(const Offset(138, 100), AsteroidSize.small);
      final asteroids = [asteroid];

      final destroyed = resolveShieldAsteroidCollisions(
        ship: ship,
        asteroids: asteroids,
        random: math.Random(1),
      );

      expect(destroyed, [asteroid]);
      expect(asteroids, isEmpty);
    });

    test('no toca asteroides fuera del anillo', () {
      final ship = shipAt(const Offset(100, 100));
      final large = asteroidAt(
        Offset(100 + kShieldRadius + kAsteroidLargeRadius + 10, 100),
        AsteroidSize.large,
      );
      final asteroids = [large];

      final destroyed = resolveShieldAsteroidCollisions(
        ship: ship,
        asteroids: asteroids,
        random: math.Random(1),
      );

      expect(destroyed, isEmpty);
      expect(asteroids, [large]);
    });

    test('un asteroide pequeño desaparece sin dejar hijos', () {
      final ship = shipAt(const Offset(100, 100));
      final small = asteroidAt(const Offset(105, 100), AsteroidSize.small);
      final asteroids = [small];

      final destroyed = resolveShieldAsteroidCollisions(
        ship: ship,
        asteroids: asteroids,
        random: math.Random(1),
      );

      expect(destroyed, [small]);
      expect(asteroids, isEmpty);
    });

    test('destruye todos los asteroides que tocan el anillo', () {
      final ship = shipAt(const Offset(100, 100));
      final asteroids = [
        asteroidAt(const Offset(105, 100), AsteroidSize.small),
        asteroidAt(const Offset(100, 108), AsteroidSize.small),
        asteroidAt(const Offset(300, 300), AsteroidSize.small),
      ];

      final destroyed = resolveShieldAsteroidCollisions(
        ship: ship,
        asteroids: asteroids,
        random: math.Random(1),
      );

      expect(destroyed, hasLength(2));
      expect(asteroids, hasLength(1));
      expect(asteroids.single.position, const Offset(300, 300));
    });
  });

  group('findShipAsteroidCollision', () {
    Ship shipAt(Offset position) => Ship()..position = position;

    Asteroid asteroidAt(Offset position, AsteroidSize size) =>
        Asteroid(position: position, angle: 0, size: size, vertices: const []);

    test('detecta el choque justo en el borde del radio combinado', () {
      final ship = shipAt(const Offset(100, 100));
      final asteroid = asteroidAt(
        const Offset(100 + kShipCollisionRadius + kAsteroidSmallRadius, 100),
        AsteroidSize.small,
      );

      expect(
        findShipAsteroidCollision(ship: ship, asteroids: [asteroid]),
        asteroid,
      );
    });

    test('no detecta choque fuera del radio', () {
      final ship = shipAt(const Offset(100, 100));
      final asteroid = asteroidAt(const Offset(200, 100), AsteroidSize.small);

      expect(
        findShipAsteroidCollision(ship: ship, asteroids: [asteroid]),
        isNull,
      );
    });

    test('usa el radio del tamaño del asteroide', () {
      final ship = shipAt(const Offset(100, 100));
      final large = asteroidAt(
        const Offset(
          100 + kShipCollisionRadius + kAsteroidLargeRadius - 1,
          100,
        ),
        AsteroidSize.large,
      );

      expect(findShipAsteroidCollision(ship: ship, asteroids: [large]), large);
    });

    test('devuelve el primer asteroide que choca', () {
      final ship = shipAt(const Offset(100, 100));
      final far = asteroidAt(const Offset(300, 300), AsteroidSize.small);
      final near = asteroidAt(const Offset(110, 100), AsteroidSize.small);

      expect(
        findShipAsteroidCollision(ship: ship, asteroids: [far, near]),
        near,
      );
    });
  });

  group('isShipVisibleDuringInvulnerability', () {
    test('siempre es visible sin invulnerabilidad', () {
      expect(isShipVisibleDuringInvulnerability(0), isTrue);
    });

    test('alterna durante la invulnerabilidad', () {
      expect(
        isShipVisibleDuringInvulnerability(kInvulnerabilitySeconds),
        isTrue,
      );
      expect(isShipVisibleDuringInvulnerability(1.95), isFalse);
      expect(isShipVisibleDuringInvulnerability(1.85), isTrue);
    });
  });

  group('shieldAlphaAt', () {
    test('se mantiene dentro de base ± amplitud', () {
      const minAlpha = kShieldBaseAlpha - kShieldPulseAmplitude;
      const maxAlpha = kShieldBaseAlpha + kShieldPulseAmplitude;
      for (final phase in const [0.0, 1.0, 2.5, 4.0, 7.5, -3.0]) {
        final alpha = shieldAlphaAt(phase);
        expect(alpha, greaterThanOrEqualTo(minAlpha));
        expect(alpha, lessThanOrEqualTo(maxAlpha));
      }
    });

    test('late con la fase del pulso', () {
      expect(shieldAlphaAt(0), closeTo(kShieldBaseAlpha, 1e-9));
      expect(
        shieldAlphaAt(math.pi / 2),
        closeTo(kShieldBaseAlpha + kShieldPulseAmplitude, 1e-9),
      );
      expect(
        shieldAlphaAt(3 * math.pi / 2),
        closeTo(kShieldBaseAlpha - kShieldPulseAmplitude, 1e-9),
      );
    });

    test('el radio rodea la nave sin taparla', () {
      expect(kShieldRadius, greaterThan(kShipSize));
    });
  });

  group('buildFanBullets', () {
    test('crea cuatro balas simétricas alrededor de la punta de la nave', () {
      final ship = Ship()
        ..position = const Offset(50, 100)
        ..angle = 0;

      final bullets = buildFanBullets(ship: ship, activeBullets: 0);
      final offsets = [
        -1.5,
        -0.5,
        0.5,
        1.5,
      ].map((offset) => offset * kFanShotSpacing).toList();

      expect(bullets, hasLength(kFanShotCount));
      for (var index = 0; index < bullets.length; index++) {
        expect(bullets[index].angle, closeTo(offsets[index], 1e-9));
        expect(bullets[index].position.dx, closeTo(50, 1e-9));
        expect(bullets[index].position.dy, closeTo(100 - kShipSize, 1e-9));
      }
    });

    test('las balas salen giradas con la nave', () {
      final ship = Ship()
        ..position = const Offset(50, 100)
        ..angle = math.pi / 2;

      final bullets = buildFanBullets(ship: ship, activeBullets: 0);

      expect(
        bullets.first.angle,
        closeTo(math.pi / 2 - 1.5 * kFanShotSpacing, 1e-9),
      );
      expect(
        bullets.last.angle,
        closeTo(math.pi / 2 + 1.5 * kFanShotSpacing, 1e-9),
      );
      expect(bullets.first.position.dx, closeTo(50 + kShipSize, 1e-9));
      expect(bullets.first.position.dy, closeTo(100, 1e-9));
    });

    test('no dispara si no caben las cuatro balas del toque', () {
      final ship = Ship();

      expect(
        buildFanBullets(ship: ship, activeBullets: kFanShotMaxBullets - 3),
        isEmpty,
      );
      expect(
        buildFanBullets(ship: ship, activeBullets: kFanShotMaxBullets - 4),
        hasLength(kFanShotCount),
      );
    });
  });

  group('powerUpFromRolls', () {
    test('suelta inmunidad o abanico según la ruleta de tipo', () {
      expect(
        powerUpFromRolls(
          chanceRoll: 0.1,
          typeRoll: 0.3,
          secondsSinceLastDrop: kPowerUpMinDropIntervalSeconds,
          powerUpOnField: false,
        ),
        PowerUpType.invulnerability,
      );
      expect(
        powerUpFromRolls(
          chanceRoll: 0.1,
          typeRoll: kPowerUpTypeFanShotThreshold,
          secondsSinceLastDrop: kPowerUpMinDropIntervalSeconds,
          powerUpOnField: false,
        ),
        PowerUpType.fanShot,
      );
    });

    test('no suelta cuando la ruleta de probabilidad no toca', () {
      expect(
        powerUpFromRolls(
          chanceRoll: kPowerUpDropChance,
          typeRoll: 0,
          secondsSinceLastDrop: 60,
          powerUpOnField: false,
        ),
        isNull,
      );
    });

    test('no suelta si ya hay un powerup en el área', () {
      expect(
        powerUpFromRolls(
          chanceRoll: 0,
          typeRoll: 0,
          secondsSinceLastDrop: 60,
          powerUpOnField: true,
        ),
        isNull,
      );
    });

    test('no suelta antes de la espera mínima entre sueltes', () {
      expect(
        powerUpFromRolls(
          chanceRoll: 0,
          typeRoll: 0,
          secondsSinceLastDrop: kPowerUpMinDropIntervalSeconds - 0.1,
          powerUpOnField: false,
        ),
        isNull,
      );
      expect(
        powerUpFromRolls(
          chanceRoll: 0,
          typeRoll: 0,
          secondsSinceLastDrop: kPowerUpMinDropIntervalSeconds,
          powerUpOnField: false,
        ),
        isNotNull,
      );
    });
  });

  group('createPowerUp', () {
    test('nace con la vida completa y una deriva dentro de la vuelta', () {
      for (var seed = 0; seed < 20; seed++) {
        final powerUp = createPowerUp(
          position: const Offset(10, 20),
          type: PowerUpType.fanShot,
          random: math.Random(seed),
        );

        expect(powerUp.position, const Offset(10, 20));
        expect(powerUp.type, PowerUpType.fanShot);
        expect(powerUp.remainingSeconds, kPowerUpLifetimeSeconds);
        expect(powerUp.angle, greaterThanOrEqualTo(0));
        expect(powerUp.angle, lessThan(2 * math.pi));
      }
    });
  });

  group('updatePowerUps', () {
    const playArea = Size(200, 300);

    PowerUp powerUpAt(
      Offset position, {
      double angle = 0,
      double remainingSeconds = kPowerUpLifetimeSeconds,
    }) => PowerUp(
      position: position,
      angle: angle,
      type: PowerUpType.invulnerability,
      remainingSeconds: remainingSeconds,
    );

    test('deriva en la dirección de su ángulo y descuenta su vida', () {
      final powerUp = powerUpAt(const Offset(100, 150), angle: math.pi / 2);

      updatePowerUps(
        powerUps: [powerUp],
        deltaSeconds: 0.5,
        playArea: playArea,
      );

      expect(powerUp.position.dx, closeTo(100 + kPowerUpSpeed * 0.5, 1e-9));
      expect(powerUp.position.dy, closeTo(150, 1e-9));
      expect(
        powerUp.remainingSeconds,
        closeTo(kPowerUpLifetimeSeconds - 0.5, 1e-9),
      );
    });

    test('envuelve por los bordes como los asteroides', () {
      final powerUps = [
        powerUpAt(const Offset(100, -10), angle: 0),
        powerUpAt(const Offset(210, 150), angle: math.pi / 2),
      ];

      updatePowerUps(powerUps: powerUps, deltaSeconds: 1, playArea: playArea);

      // El anillo tiene radio 12, así que se envuelve en [-12, 212] y
      // [-12, 312].
      expect(powerUps[0].position.dy, closeTo(274, 1e-9));
      expect(powerUps[0].position.dx, closeTo(100, 1e-9));
      expect(powerUps[1].position.dx, closeTo(26, 1e-9));
      expect(powerUps[1].position.dy, closeTo(150, 1e-9));
    });

    test('elimina el powerup que agota su tiempo de vida', () {
      final powerUps = [
        powerUpAt(const Offset(10, 10), remainingSeconds: 0.5),
        powerUpAt(const Offset(50, 50), remainingSeconds: 5),
      ];

      updatePowerUps(powerUps: powerUps, deltaSeconds: 1, playArea: playArea);

      expect(powerUps, hasLength(1));
      expect(powerUps.single.remainingSeconds, closeTo(4, 1e-9));
    });
  });

  group('findShipPowerUpCollision', () {
    PowerUp powerUpAt(Offset position) => PowerUp(
      position: position,
      angle: 0,
      type: PowerUpType.invulnerability,
      remainingSeconds: kPowerUpLifetimeSeconds,
    );

    test('detecta el poder justo en la distancia de recogida', () {
      final ship = Ship()..position = const Offset(100, 100);
      final powerUp = powerUpAt(
        const Offset(100 + kPowerUpCollisionRadius, 100),
      );

      expect(
        findShipPowerUpCollision(ship: ship, powerUps: [powerUp]),
        powerUp,
      );
    });

    test('no detecta el poder fuera de distancia', () {
      final ship = Ship()..position = const Offset(100, 100);
      final powerUp = powerUpAt(
        const Offset(100 + kPowerUpCollisionRadius + 1, 100),
      );

      expect(findShipPowerUpCollision(ship: ship, powerUps: [powerUp]), isNull);
    });

    test('devuelve el primero que toca la nave', () {
      final ship = Ship()..position = const Offset(100, 100);
      final far = powerUpAt(const Offset(300, 300));
      final near = powerUpAt(const Offset(120, 100));

      expect(findShipPowerUpCollision(ship: ship, powerUps: [far, near]), near);
    });
  });

  group('isPowerUpVisibleDuringBlink', () {
    test('siempre visible con más tiempo que el umbral', () {
      expect(isPowerUpVisibleDuringBlink(kPowerUpLifetimeSeconds), isTrue);
      expect(
        isPowerUpVisibleDuringBlink(kPowerUpBlinkThresholdSeconds + 0.1),
        isTrue,
      );
    });

    test('alterna al acercarse a la caducía', () {
      // floor(1.83 * 6) = 10 (par) y floor(1.95 * 6) = 11 (impar).
      expect(isPowerUpVisibleDuringBlink(1.83), isTrue);
      expect(isPowerUpVisibleDuringBlink(1.95), isFalse);
    });
  });

  group('remainingTimeFraction', () {
    test('barra llena al iniciar y vacía al agotar', () {
      expect(
        remainingTimeFraction(remaining: kPowerUpDurationSeconds, total: 5),
        1,
      );
      expect(remainingTimeFraction(remaining: 0, total: 5), 0);
    });

    test('crece en forma lineal con el tiempo restante', () {
      expect(
        remainingTimeFraction(remaining: 2.5, total: 5),
        closeTo(0.5, 1e-9),
      );
      expect(remainingTimeFraction(remaining: 1, total: 5), closeTo(0.2, 1e-9));
    });

    test('nunca se sale de 0 ni de 1', () {
      expect(remainingTimeFraction(remaining: -1, total: 5), 0);
      expect(remainingTimeFraction(remaining: 9, total: 5), 1);
    });

    test('devuelve 0 con una duración total inválida', () {
      expect(remainingTimeFraction(remaining: 5, total: 0), 0);
      expect(remainingTimeFraction(remaining: 5, total: -2), 0);
    });
  });
}

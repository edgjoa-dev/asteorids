# Arquitectura del juego

Juego tipo Asteroids escrito en Flutter **sin paquetes de juego** (sin Flame):
dibujo con `CustomPainter`, estado con `StatefulWidget` y bucle con `Ticker`
(fase 3). Este documento describe cómo está organizado el código y cómo
extenderlo; las reglas y el alcance de cada fase viven en `PLAN.md`.

## Estructura

```
lib/
  main.dart                 # Punto de entrada: orientación, estilo de barra
                            # de sistema, tema oscuro y arranque de GameScreen
  game/
    game_screen.dart        # Pantalla: layout de 3 zonas y estado (HUD)
    game_logic.dart         # Constantes ajustables del juego (sin widgets)
    game_painter.dart       # CustomPainter: dibuja nave / balas / asteroides
    models.dart             # Entidades: Ship y Bullet (Asteroid en la fase 5)
  widgets/
    controls.dart           # Cruz de dirección + botón de disparo (multitáctil)
docs/
  arquitectura.md           # Este documento
test/
  game_logic_test.dart      # Pruebas de la lógica (fase 3 en adelante)
```

## Flujo de datos

```
main.dart
  └─ GameScreen (StatefulWidget)
       ├─ HUD (arriba)          → texto blanco con puntaje y vidas
       ├─ CustomPaint (centro)  → GamePainter(ship, bullets) dibuja el área
       └─ Controls (abajo)      → callbacks onDirectionDown/Up y onFire
```

- `GameScreen` es el único lugar con estado de UI. Las entidades (`Ship`,
  `Bullet`) se crean ahí y se pasan al pintor.
- `GamePainter` no tiene estado del juego: solo recibe entidades y las dibuja
  en píxeles del área de juego.
- `game_logic.dart` concentra **todas** las constantes ajustables (colores,
  tamaños, vidas, velocidades y límites). No importa de `material_ui`: solo
  `dart:ui`, `dart:math` y `models.dart`. Vive ahí también `ControlDirection`
  (con su ángulo y vector unitario) para poder probar el movimiento sin
  depender de la UI.
- `Controls` recibe callbacks opcionales: los de dirección y `onFire` están
  conectados desde las fases 3 y 4.

## Bucle y movimiento (fase 3)

- **Bucle:** `GameScreen` usa `SingleTickerProviderStateMixin` y arranca un
  `Ticker` en `initState`; cada tick calcula el tiempo transcurrido en
  segundos y lo pasa a la lógica. El delta se limita a
  `kMaxFrameDeltaSeconds` para evitar saltos si la app vuelve de segundo
  plano, y el `Ticker` se libera en `dispose()`.
- **Sin repintados inútiles:** si no hay direcciones pulsadas o aún no se
  conoce el tamaño del área de juego, el tick no llama a `setState`.
- **Estado de entrada:** `GameScreen` guarda `_heldDirections` (lista ordenada
  sin duplicados): alta en `onDirectionDown`, baja en `onDirectionUp`.
- **Movimiento (`updateShip` en `game_logic.dart`):** suma los vectores
  unitarios de las direcciones pulsadas y los normaliza (dos teclas a la vez
  dan diagonal con la misma velocidad), avanza `kShipSpeed * deltaSeconds`
  sin inercia y apunta a la última dirección pulsada. Direcciones opuestas se
  cancelan. Sin pulsaciones no cambia nada.
- **Posición:** la nave tiene `Offset position`. El tamaño real del área de
  juego se conoce con un `LayoutBuilder` en el `Expanded`; la primera vez se
  centra la nave. El `CustomPaint` va dentro de un `ClipRect` para que la
  nave al envolverse no invada el HUD ni los controles.
- **Bordes:** `wrapCoordinate` envuelve cada eje dentro de
  `[-kShipSize, tamaño + kShipSize]`, así la nave sale completa antes de
  reaparecer por el lado opuesto.
- **Haptics:** los botones mantienen el `lightImpact` de la fase 2. Las
  vibraciones de muerte y eventos especiales quedan para las fases 5/6.

## Disparo (fase 4)

- **Entidad:** `Bullet` guarda una `position` mutable y el `angle` fijo del
  disparo (`0` = arriba), así que viaja en línea recta.
- **Origen:** `fireBullet` en `game_logic.dart` coloca la bala en la punta de
  la nave (`ship.position + forwardVector(angle) * kShipSize`) y devuelve
  `null` si ya hay `kMaxBullets` (5) activas: los toques extra se ignoran.
  La regla vive en la lógica para poder probarla sin widgets.
- **Avance y límites:** `updateBullets` mueve cada bala con
  `kBulletSpeed * deltaSeconds` y elimina con `removeWhere` las que salen del
  rectángulo del área. A diferencia de la nave, las balas no se envuelven.
- **Entrada:** `Controls.onFire` está conectado a `GameScreen._handleFire` y
  se dispara una vez por `onPointerDown` (el toque sostenido no repite). Como
  cada botón usa su propio `Listener`, se puede mover y disparar a la vez con
  dos dedos.
- **Bucle:** el `Ticker` no se detiene cuando no hay direcciones pulsadas si
  quedan balas en vuelo; solo evita `setState` cuando no hay nada que mover.
- **Dibujo:** cada bala es un segmento de `kBulletLength` centrado en su
  posición y rotado por su ángulo, con el mismo estilo de línea blanca.

## Convención de fases

Cada fase sigue el mismo patrón:

1. Agregar o modificar el modelo en `models.dart` (si introduce una entidad).
2. Agregar la lógica y sus constantes en `game_logic.dart` (sin widgets).
3. Dibujar en `game_painter.dart`.
4. Conectar estado y callbacks en `game_screen.dart` / `controls.dart`.
5. Agregar pruebas en `test/game_logic_test.dart` cuando haya lógica.
6. Actualizar `docs/`, `README.md`, `AGENTS.md` y `PLAN.md`.

### Ejemplo: agregar la entidad `Asteroid` (fase 5)

1. `models.dart`: `class Asteroid { Offset position; double angle; ... }`.
2. `game_logic.dart`: constantes (`kAsteroidSpeed`, tamaños) y funciones de
   aparición/movimiento con envoltura en los bordes.
3. `game_screen.dart`: lista de asteroides y llamada a su `update` en el tick.
4. `game_painter.dart`: dibujar cada asteroide como polígono irregular blanco.
5. `game_logic.dart`: colisiones por distancia entre círculos y división.
6. Pruebas en `test/game_logic_test.dart` y actualización de `docs/`.

## Convenciones de código

- **Imports:** `package:material_ui/material_ui.dart`. `package:flutter/material.dart`
  está deprecado en Flutter 3.50.1 y hace fallar `flutter analyze` (y el CI).
  `HapticFeedback` sí se importa desde `package:flutter/services.dart`.
- **Idioma:** identificadores y nombres de archivo en inglés; textos en
  pantalla y comentarios en español.
- **Movimiento:** por delta time, nunca por cuadros. **Colisiones:** distancia
  entre círculos.
- **Multitáctil:** los botones usan `Listener` (no `GestureDetector`) para
  detectar presión/liberación sin el arena de gestos y para permitir mover
  y disparar a la vez.
- **Recursos:** liberar el `Ticker` en `dispose()`.

## Verificación

```bash
flutter analyze   # sin errores = requisito para cerrar fase
flutter test      # pruebas de lógica (test/game_logic_test.dart, desde fase 3)
flutter run
```

El CI (`.github/workflows/ci.yml`) corre `analyze` en cada PR hacia `develop`
y `test` solo si existe `test/`; al pasar, hace squash-merge automático y
borra la rama.

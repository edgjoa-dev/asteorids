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
    models.dart             # Entidades: Ship (y luego Bullet, Asteroid)
  widgets/
    controls.dart           # Cruz de dirección + botón de disparo (multitáctil)
docs/
  arquitectura.md           # Este documento
test/
  game_logic_test.dart      # Pruebas de lógica (aún no existe; fase 3)
```

## Flujo de datos

```
main.dart
  └─ GameScreen (StatefulWidget)
       ├─ HUD (arriba)          → texto blanco con puntaje y vidas
       ├─ CustomPaint (centro)  → GamePainter(ship) dibuja el área de juego
       └─ Controls (abajo)      → callbacks onDirectionDown/Up y onFire
```

- `GameScreen` es el único lugar con estado de UI. Las entidades (`Ship`)
  se crean ahí y se pasan al pintor.
- `GamePainter` no tiene estado del juego: solo recibe entidades y las dibuja
  en píxeles del área de juego.
- `game_logic.dart` concentra **todas** las constantes ajustables (colores,
  tamaños, vidas, y más adelante velocidades y límites). No importa de
  `material_ui`: solo `dart:ui` para `Color`.
- `Controls` recibe callbacks opcionales: en la fase 2 están sin conectar;
  la fase 3 conecta el movimiento y la fase 4 el disparo.

## Convención de fases

Cada fase sigue el mismo patrón:

1. Agregar o modificar el modelo en `models.dart` (si introduce una entidad).
2. Agregar la lógica y sus constantes en `game_logic.dart` (sin widgets).
3. Dibujar en `game_painter.dart`.
4. Conectar estado y callbacks en `game_screen.dart` / `controls.dart`.
5. Agregar pruebas en `test/game_logic_test.dart` cuando haya lógica.
6. Actualizar `docs/`, `README.md`, `AGENTS.md` y `PLAN.md`.

### Ejemplo: agregar la entidad `Bullet` (fase 4)

1. `models.dart`: `class Bullet { Offset position; double angle; }`
2. `game_logic.dart`: `kBulletSpeed`, `kMaxBullets = 5`.
3. `game_screen.dart`: lista de balas + `Ticker` (fase 3) que las avanza.
4. `game_painter.dart`: dibujar cada bala como círculo/línea blanca.
5. `Controls.onFire` deja de ser `null`.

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
flutter test      # disponible desde la fase 3 (crea test/)
flutter run
```

El CI (`.github/workflows/ci.yml`) corre `analyze` en cada PR hacia `develop`
y `test` solo si existe `test/`; al pasar, hace squash-merge automático y
borra la rama.

# Asteroides (Flutter)

Juego tipo Asteroids lo más simple posible: una nave, asteroides y disparos.
Sin imágenes ni sonidos: solo líneas blancas sobre fondo negro, dibujadas con
`CustomPainter`. Sin paquetes de juego (no Flame).

- Plataforma principal: Android en vertical (optimizado para iOS si corre en
  dispositivos Apple).
- Controles táctiles: cruz de dirección a la izquierda y disparo a la derecha,
  con vibración de retroalimentación (`HapticFeedback`).

## Estado de fases

- [x] 1. CI (GitHub Actions)
- [x] 2. Base (estructura, pantalla negra, nave, controles)
- [x] 3. Movimiento (bucle Ticker, mover/girar la nave, diagonales, bordes)
- [x] 4. Disparo
- [ ] 5. Asteroides
- [ ] 6. Partida (vidas, puntaje, oleadas, Game Over, reinicio)

## Estructura

```
lib/main.dart              # App, orientación vertical y tema oscuro
lib/game/game_screen.dart  # Pantalla: HUD, área de juego y controles
lib/game/game_logic.dart   # Constantes ajustables (sin widgets)
lib/game/game_painter.dart # CustomPainter (nave, balas, asteroides)
lib/game/models.dart       # Ship y Bullet (Asteroid en la fase 5)
lib/widgets/controls.dart   # Cruz de dirección + botón de disparo
```

El detalle de la arquitectura y cómo agregar una fase o entidad está en
[`docs/arquitectura.md`](docs/arquitectura.md). El alcance y las reglas del
juego están en [`PLAN.md`](PLAN.md).

## Comandos

```bash
flutter run       # correr la app
flutter analyze   # análisis estático (requisito para cerrar fase)
flutter test      # pruebas de lógica (desde la fase 3)
```

## Git / CI

- Producción: `main`. Integración: `develop`.
- Cada funcionalidad en `future/<NombreFuncionalidad>` → PR hacia `develop`.
- El CI (GitHub Actions) corre `analyze`/`test` y, al pasar, hace squash-merge
  automático del PR y borra la rama.

# Asteroides (Flutter)

Juego tipo Asteroids lo más simple posible: una nave, asteroides y disparos.
Sin imágenes ni sonidos: solo líneas blancas sobre fondo negro, dibujadas con
`CustomPainter`. Sin paquetes de juego (no Flame).

- Plataforma principal: Android en vertical (optimizado para iOS si corre en
  dispositivos Apple).
- Controles táctiles: cruz de dirección a la izquierda y disparo a la derecha,
  con vibración de retroalimentación (`HapticFeedback`).
- Partida completa: 3 vidas, puntaje por tamaño, oleadas crecientes, destrucción
  de la nave con reaparición invulnerable, Game Over y reinicio.
- 5 skins de nave elegibles desde el HUD, con flama de aceleración al moverse
  (solo visual; no cambia las colisiones).
- Powerups que sueltan los asteroides: inmunidad de 5 s (con un escudo
  pulsante alrededor de la nave que rompe los asteroides que toca) y disparo
  en abanico de 4 balas durante 5 s. Flotan con inercia y hay que recogerlos.
- Pausa desde el HUD para congelar la partida en curso; un overlay con
  "Reanudar" la continúa sin perder el progreso.
- Barra de tiempo de cada poder activo en la esquina del área de juego: azul
  para el abanico y roja para el escudo, junto con los segundos restantes.

## Estado de fases

- [x] 1. CI (GitHub Actions)
- [x] 2. Base (estructura, pantalla negra, nave, controles)
- [x] 3. Movimiento (bucle Ticker, mover/girar la nave, diagonales, bordes)
- [x] 4. Disparo
- [x] 5. Asteroides
- [x] 6. Partida (vidas, puntaje, oleadas, Game Over, reinicio)
- [x] 7. Skins (5 formas elegibles) y flama de aceleración
- [x] 8. Powerups (inmunidad con escudo y disparo en abanico, 5 s cada uno)
- [x] 9. Pausa (botón en el HUD y overlay "Reanudar")
- [x] 10. Barras de tiempo de los poderes activos (abanico en azul, escudo en rojo)

## Estructura

```
lib/main.dart              # App, orientación vertical y tema oscuro
lib/game/game_screen.dart  # Pantalla: HUD, área de juego y controles
lib/game/game_logic.dart   # Constantes ajustables y lógica (sin widgets)
lib/game/game_painter.dart # CustomPainter (nave, flama, balas, asteroides,
                           # estallido y powerups)
lib/game/models.dart       # Ship, Bullet, Asteroid y PowerUp
lib/game/ship_skin.dart    # Skins de la nave y sus siluetas
lib/widgets/controls.dart  # Cruz de dirección + botón de disparo
lib/widgets/skin_picker.dart # Selector de skins con previews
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

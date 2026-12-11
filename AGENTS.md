# AGENTS.md

## Qué es esto
Juego tipo Asteroids en Flutter (Android vertical, sin imágenes ni sonidos: líneas blancas sobre negro). **El plan maestro es `PLAN.md`**: léelo completo antes de tocar código. Este archivo solo complementa con contexto verificado.

## Reglas de trabajo (de PLAN.md, obligatorias)
- Implementar **una fase a la vez** y detenerse para que el usuario la pruebe. No saltar fases.
- No escribir código del juego si el usuario aún no aprobó el `AGENTS.md`.
- Después de cada funcionalidad nueva, crear la documentación necesaria (mantenibilidad/escalabilidad).
- Código simple y legible; **no agregar funciones que no estén en `PLAN.md`**.
- Nombres de código en inglés; **textos en pantalla y comentarios en español**.
- Valores ajustables (velocidades, vidas, límites) como constantes en un solo lugar.
- Movimiento por delta time, no por cuadros. Colisiones por distancia entre círculos.
- Liberar el `Ticker` en `dispose()`.
- Stack: Flutter/Dart con null safety, **sin paquetes externos de juego (no Flame)**, dibujo con `CustomPainter`, estado con `StatefulWidget`, bucle con `Ticker`. Se permite `haptics_feedback` para retroalimentación táctil.

## Comandos (verificados en esta máquina)
```bash
flutter analyze   # sin errores = requisito para cerrar fase (corre en ~15s)
flutter test      # pruebas de lógica (test/game_logic_test.dart, existe desde la fase 3)
flutter run
```
- Cada fase agrega sus casos a `test/game_logic_test.dart`; el CI los corre automáticamente porque `test/` ya existe.
- `analysis_options.yaml` ya excluye `build/**`, `android/**`, `ios/**` del analizador.
- Orden de verificación al cerrar fase: `flutter analyze` → `flutter test` → correr la app.

## Quirk importante del toolchain
- Flutter instalado: **3.50.1 stable / Dart 3.14.0** (pubspec: `sdk: ^3.14.0`).
- **`package:flutter/material.dart` está deprecado en esta versión.** Importar `package:material_ui/material_ui.dart` (ya en `pubspec.yaml`). No "arreglar" los imports volviendo a `flutter/material.dart`.
- No modificar `pubspec.lock` a mano; usar pub.

## Estructura (fases 2 a 5 implementadas; el resto llega en sus fases)
```
lib/main.dart                 # App, orientación vertical y tema oscuro
lib/game/game_screen.dart     # pantalla, HUD, estado y bucle Ticker (fases 3 a 5)
lib/game/game_logic.dart      # constantes + lógica de nave, disparo y asteroides
lib/game/game_painter.dart    # CustomPainter (nave, balas y asteroides)
lib/game/models.dart          # Ship, Bullet y Asteroid
lib/widgets/controls.dart     # cruz de dirección + disparo (dirección y disparo conectados)
test/game_logic_test.dart     # pruebas de la lógica (nave, disparo, asteroides)
## Estructura (fases 2 a 4 implementadas; el resto llega en sus fases)
```
lib/main.dart                 # App, orientación vertical y tema oscuro
lib/game/game_screen.dart     # pantalla, HUD, estado y bucle Ticker (fases 3 a 5)
lib/game/game_logic.dart      # constantes + lógica de nave, disparo y asteroides
lib/game/game_painter.dart    # CustomPainter (nave, balas y asteroides)
lib/game/models.dart          # Ship, Bullet y Asteroid
lib/widgets/controls.dart     # cruz de dirección + disparo (dirección y disparo conectados)
test/game_logic_test.dart     # pruebas de la lógica (nave, disparo, asteroides)
```

## Git / CI (PLAN.md)
- Producción: `main`. Integración: `develop` (existe en el remoto y es la rama por defecto del repo).
- Cada funcionalidad en rama `future/<NombreFuncionalidad>` → PR obligatorio hacia `develop`; borrar la rama tras integrarla.
- OJO: `main` **no tiene protección de rama** (verificado vía API de GitHub). Sin ella, el "merge directo a main bloqueado" de PLAN.md no se aplica. Configurarla en GitHub → Settings → Branches (requiere PR + status check de CI) y habilitar "Automatically delete head branches".
- **El CI hace squash-merge automático** de PRs hacia `develop` al pasar (job `merge` en `ci.yml`, borra la rama). No hacer merge manual de ramas `future/*`.
- Fase 1 (workflow en `.github/workflows/ci.yml`): integrada en `develop` vía PR #2 con CI en verde.

## Estado de fases
- [x] 1. CI (GitHub Actions)
- [x] 2. Base (estructura, pantalla negra, nave, controles)
- [x] 3. Movimiento (bucle Ticker, mover/girar la nave, diagonales, bordes)
- [x] 4. Disparo
- [x] 5. Asteroides (aparición, movimiento, colisión con balas y división)
- [ ] 6. Partida (vidas, puntaje, oleadas, Game Over, reinicio)

## Otros
- Vibraciones (`HapticFeedback`): los botones vibran al presionarse (`lightImpact`) desde la fase 2; destruir un asteroide produce `mediumImpact` desde la fase 5. Las vibraciones de muerte llegan en la fase 6.
- `PLAN.md` puede tener cambios sin commitear: revisar `git status`/`git diff` antes de editar y no descartarlos.
- `README.md` resume el proyecto y el estado de fases; el detalle de arquitectura está en `docs/arquitectura.md` y `PLAN.md` manda si difieren.

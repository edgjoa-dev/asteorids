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

## Estructura (todas las fases implementadas)
```
lib/main.dart                 # App, orientación vertical y tema oscuro
lib/game/game_screen.dart     # pantalla, HUD, estado, partida, bucle Ticker, powerups, pausa y barras de tiempo (fases 3 a 10)
lib/game/game_logic.dart      # constantes + lógica de nave, disparo, asteroides, partida, flama y powerups
lib/game/game_painter.dart    # CustomPainter (nave, flama, balas, asteroides, estallido y powerups)
lib/game/models.dart          # Ship, Bullet, Asteroid y PowerUp
lib/game/ship_skin.dart       # enum ShipSkin, etiquetas y siluetas de la nave
lib/widgets/controls.dart     # cruz de dirección + disparo (dirección y disparo conectados)
lib/widgets/skin_picker.dart  # selector de skins con previews
test/game_logic_test.dart     # pruebas de la lógica (nave, disparo, asteroides y powerups)
test/pause_test.dart          # pruebas del overlay de pausa (widget)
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
- [x] 6. Partida (vidas, puntaje, oleadas, destrucción, invulnerabilidad, Game Over y reinicio)
- [x] 7. Skins (5 formas elegibles desde el HUD) y flama de aceleración al moverse
- [x] 8. Powerups (15 % al destruir un asteroide, uno a la vez, 10 s en pantalla: inmunidad 5 s y abanico de 4 balas 5 s con tope de 16)
- [x] 9. Pausa (botón en el HUD, overlay "Pausa" con "Reanudar")
- [x] 10. Barras de tiempo de los powerups activos (abanico en azul, escudo en rojo)

## Otros
- Vibraciones (`HapticFeedback`): los botones vibran al presionarse (`lightImpact`) desde la fase 2; destruir un asteroide produce `mediumImpact` desde la fase 5; perder una vida produce `heavyImpact`, el botón "Reiniciar" usa `lightImpact` (fase 6), elegir un skin usa `lightImpact` (fase 7) y recoger un powerup usa `lightImpact` (fase 8).
- Powerups (fase 8): los sueltan los asteroides destruidos (15 %, espera mínima de 8 s, máximo uno a la vez), flotan con inercia y se envuelven por los bordes; hay que recogerlos con la nave. La inmunidad reutiliza el parpadeo de invulnerabilidad y dibuja un escudo pulsante alrededor de la nave mientras el poder dura (solo el powerup lo muestra y rompe los asteroides que tocan el anillo); el abanico sube el tope de balas a 16 mientras dura. Los indicadores de tiempo viven en el HUD del área de juego. Se limpian al morir sin vidas y al reiniciar.
- Barras de tiempo (fase 10): el indicador muestra icono, barra de tiempo y segundos restantes de cada poder activo (abanico en azul, escudo en rojo). La barra roja solo refleja el powerup de inmunidad, no la invulnerabilidad de 2 s al reaparecer.
- Skins: se eligen desde el icono de paleta del HUD, se pausa la partida mientras el selector está abierto y la elección se mantiene al reiniciar, pero **no** se persiste entre sesiones (sin paquetes de almacenamiento).
- Pausa: el botón del HUD (icono de pausa/reproducción) congela la partida en curso sin perder el progreso y un overlay ofrece "Reanudar"; está deshabilitada en Game Over y con el selector de skins abierto, y el reinicio la limpia.
- La flama de aceleración es solo visual: aparece detrás de la nave mientras se mueve, usa animación por delta time y no afecta colisiones ni reglas.
- `PLAN.md` puede tener cambios sin commitear: revisar `git status`/`git diff` antes de editar y no descartarlos.
- `README.md` resume el proyecto y el estado de fases; el detalle de arquitectura está en `docs/arquitectura.md` y `PLAN.md` manda si difieren.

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
flutter test      # OJO: falla con "Test directory test not found" hasta que exista test/
flutter run
```
- No hay `test/` todavía: crear `test/game_logic_test.dart` junto con la fase que lo necesite; recién ahí `flutter test` pasa.
- `analysis_options.yaml` ya excluye `build/**`, `android/**`, `ios/**` del analizador.
- Orden de verificación al cerrar fase: `flutter analyze` → `flutter test` (cuando haya pruebas) → correr la app.

## Quirk importante del toolchain
- Flutter instalado: **3.50.1 stable / Dart 3.14.0** (pubspec: `sdk: ^3.14.0`).
- **`package:flutter/material.dart` está deprecado en esta versión.** Importar `package:material_ui/material_ui.dart` (ya en `pubspec.yaml`). No "arreglar" los imports volviendo a `flutter/material.dart`.
- No modificar `pubspec.lock` a mano; usar pub.

## Estructura prevista (aún no implementada, fase 2+)
```
lib/main.dart            # App y orientación (existe, solo Hello World)
lib/game/game_screen.dart    # pantalla, Ticker, estado
lib/game/game_logic.dart     # lógica sin widgets
lib/game/game_painter.dart   # CustomPainter
lib/game/models.dart         # Ship, Asteroid, Bullet
lib/widgets/controls.dart     # cruz de dirección + disparo
test/game_logic_test.dart
```

## Git / CI (PLAN.md)
- Producción: `main`. Integración: `develop` (existe en el remoto y es la rama por defecto del repo).
- Cada funcionalidad en rama `future/<NombreFuncionalidad>` → PR obligatorio hacia `develop`; borrar la rama tras integrarla.
- OJO: `main` **no tiene protección de rama** (verificado vía API de GitHub). Sin ella, el "merge directo a main bloqueado" de PLAN.md no se aplica. Configurarla en GitHub → Settings → Branches (requiere PR + status check de CI) y habilitar "Automatically delete head branches".
- **El CI hace squash-merge automático** de PRs hacia `develop` al pasar (job `merge` en `ci.yml`, borra la rama). No hacer merge manual de ramas `future/*`.
- Fase 1 (workflow en `.github/workflows/`): pendiente de verificar en verde en GitHub.

## Estado de fases
- [ ] 1. CI (GitHub Actions)
- [ ] 2. Base (estructura, pantalla negra, nave, controles)
- [ ] 3. Movimiento
- [ ] 4. Disparo
- [ ] 5. Asteroides
- [ ] 6. Partida (vidas, puntaje, oleadas, Game Over, reinicio)

## Otros
- `PLAN.md` puede tener cambios sin commitear: revisar `git status`/`git diff` antes de editar y no descartarlos.
- `README.md` es el template por defecto de Flutter; `PLAN.md` manda si difieren.

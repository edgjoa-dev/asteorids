# Plan inicial: Asteroides en Flutter

## Instrucciones para el agente
1. Lee este plan completo.
2. Crea `AGENTS.md` (en plural) en la raíz del proyecto con: resumen del juego, stack, estructura, comandos, reglas de trabajo y estado de las fases. Debe ser breve y directo.
3. No escribas código del juego hasta que yo apruebe el `AGENTS.md`.
4. Después, implementa **una fase a la vez** y detente para que yo la pruebe.
5. Después de crear una nuevo funcionalidad se requiere que se cree la documentación necesaria para efectos de mantenibilidad y escalabilidad.

## Objetivo
Un juego tipo Asteroids, lo más simple posible: una nave, asteroides y disparos.

## Stack
- Flutter y Dart (versión estable), con null safety.
- **Sin paquetes externos** (no usar Flame).
- Dibujo con `CustomPainter`; bucle del juego con `Ticker`.
- Estado con `StatefulWidget`.
- Plataforma principal: Android, en orientación vertical.
- Sin imágenes ni sonidos: solo figuras (líneas blancas sobre fondo negro).
- Optimizado para ios si se juega en dispositivos apple y optimizado para android si se juega en android.
- Agrega haptics_feedback para retoalimentar al usuario
- Optimizar para una buena UX/UI agradable para el usuario.

## CI - Github actions
- rama de integración: develop
- rama de producción: main
- flujo: cada funcionalidad se creara su propia rama con el formato "future/NombreFuncionalidaNueva" y se requiere hacer pull request para integrarla a la rama "develop". Si todo es correcto la rama se integra y se borrará automaticamente para mantener limpio el repo de github. Cabe señalar que el repo ya está configurado para no hacer merge directo a main, por lo que se requiere un pullrequest forsozo.
-

## Pantalla
- Arriba: puntaje y vidas.
- Centro: área de juego.
- Abajo: controles táctiles, fuera del área de juego.
  - Izquierda: cruz con 4 botones (arriba, abajo, izquierda, derecha).
  - Derecha: botón de disparo.

## Reglas del juego
- **Movimiento:** la nave se mueve mientras se mantiene presionado un botón, sin inercia.
- **Dirección:** la nave apunta hacia la última dirección presionada. Inicia apuntando arriba.
- **Multitáctil:** se debe poder mover y disparar al mismo tiempo.
- **Disparo:** una bala por toque, en la dirección de la nave. Máximo 5 balas en pantalla. La bala desaparece al salir del área.
- **Bordes:** la nave y los asteroides que salen por un lado reaparecen por el lado opuesto.
- **Asteroides:** inician 4, en posiciones y direcciones aleatorias, lejos de la nave.
- **División:** grande → 2 medianos → 2 pequeños → desaparece.
- **Puntaje:** grande 20, mediano 50, pequeño 100.
- **Vidas:** 3. Al chocar se pierde una, la nave vuelve al centro y es invulnerable 2 segundos.
- **Oleadas:** al destruir todos los asteroides, aparece una nueva oleada con uno más.
- **Fin:** sin vidas se muestra "Game Over", el puntaje y un botón "Reiniciar".
- **Pausa:** un botón en el HUD congela la partida en curso; un overlay con "Pausa" y un botón "Reanudar" la continúa sin perder el progreso.

## Estructura
```
lib/
  main.dart              # App y orientación
  game/
    game_screen.dart     # Pantalla, Ticker y estado
    game_logic.dart      # Movimiento, colisiones, puntaje (sin widgets)
    game_painter.dart    # CustomPainter
    models.dart          # Ship, Asteroid, Bullet
  widgets/
    controls.dart        # Botones de dirección y disparo
test/
  game_logic_test.dart  
```

## Reglas de código
- Código simple y legible; no agregar funciones que no estén en este plan.
- Nombres de código en inglés; textos en pantalla y comentarios en español.
- Valores ajustables (velocidades, vidas, límites) como constantes en un solo lugar.
- Movimiento basado en el tiempo transcurrido (delta time), no en cuadros.
- Colisiones por distancia entre círculos.
- Liberar el `Ticker` en `dispose()`.

## Fases
- [x] **1. CI:** Crear el workflow para implementar CI en repo de github con github actions.
- [x] **2. Base:** proyecto, estructura, pantalla negra, nave dibujada y controles visibles.
- [x] **3. Movimiento:** bucle del juego, mover y girar la nave, bordes y retro alimenación al usuario con haptics.
- [x] **4. Disparo:** balas y multitáctil.
- [x] **5. Asteroides:** aparición, movimiento, colisiones con balas y división.
- [x] **6. Partida:** vidas, puntaje, oleadas, Game Over y reinicio.
- [x] **7. Skins:** 5 skins/formas elegibles desde el HUD y flama de aceleración detrás de la nave al moverse.
- [x] **8. Powerups:** Cada cierto tiempo aleatoriamente al dispararle a un asteroide este dará 5 segundos inmunidad (con un escudo visible alrededor de la nave que rompe los asteroides que toca) y otro powerup es que al reventar un asteroide saldará otro poder el cual consiste en dar disparo en abanico de 4 balas durante 5s.
- [x] **9. Pausa:** botón en el HUD para pausar la partida en curso y overlay con "Pausa" y "Reanudar" que la continúa conservando el progreso.
- [x] **10. Barras de tiempo:** mientras la nave tenga activo un powerup se muestra en la esquina del área de juego su icono, los segundos restantes y una barra de tiempo que se vacía con el efecto: azul para el disparo en abanico y roja para el escudo de inmunidad. La barra roja solo aparece por el powerup, no durante la invulnerabilidad de reaparición.

## Comandos
```
flutter run
flutter analyze
flutter test
```

## Criterio para cerrar cada fase
`flutter analyze` sin errores, `flutter test` en verde (cuando haya pruebas), la app corre y la fase queda marcada en `AGENTS.md`.
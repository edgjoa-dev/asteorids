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
    game_screen.dart        # Pantalla: layout de 3 zonas, estado y partida
    game_logic.dart         # Constantes ajustables y lógica (sin widgets)
    game_painter.dart       # CustomPainter: nave / flama / balas / asteroides
                            # / estallido / powerups
    models.dart             # Entidades: Ship, Bullet, Asteroid y PowerUp
    ship_skin.dart          # Skins de la nave: enum, etiquetas y siluetas
  widgets/
    controls.dart           # Cruz de dirección + botón de disparo (multitáctil)
    skin_picker.dart        # Selector de skins con previews (bottom sheet)
docs/
  arquitectura.md           # Este documento
test/
  game_logic_test.dart      # Pruebas de la lógica (fase 3 en adelante)
```

## Flujo de datos

```
main.dart
  └─ GameScreen (StatefulWidget)
       ├─ HUD (arriba)          → puntaje, selector de skin y vidas
       ├─ CustomPaint (centro)  → GamePainter(ship, bullets, asteroids,
       │                          powerUps, shipSkin, showShip, showFlame,
       │                          flamePhase, explosionPosition/Progress)
       │                          + overlay de Game Over
       │                          + indicadores de poderes activos
       └─ Controls (abajo)      → callbacks onDirectionDown/Up y onFire
```

- `GameScreen` es el único lugar con estado de UI. Las entidades (`Ship`,
  `Bullet` y `Asteroid`) se crean ahí y se pasan al pintor.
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
- **Haptics:** los botones mantienen el `lightImpact` de la fase 2; los
  impactos con asteroides y la muerte de la nave se detallan en las secciones
  de las fases 5 y 6.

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

## Asteroides (fase 5)

- **Entidad:** `Asteroid` guarda una `position` mutable, el `angle` fijo de
  viaje, un `AsteroidSize` (`large`, `medium`, `small`) y sus `vertices`
  relativos al centro. Los vértices forman un polígono irregular que se genera
  una sola vez, para que la silueta no cambie ni parpadee entre cuadros.
- **Tamaños:** la extensión `AsteroidSizeMetrics` concentra radio, velocidad y
  siguiente tamaño. Grande: radio 42 / 55 px/s → 2 medianos. Mediano: 26 / 85
  → 2 pequeños. Pequeño: 15 / 120 → desaparece. Todos los valores son
  constantes ajustables en `game_logic.dart`.
- **Aparición (`spawnAsteroids`):** crea 4 asteroides grandes con dirección
  aleatoria. Sortea posiciones dentro del área con margen y a una distancia
  mínima de 160 px de la nave, con un número acotado de intentos; si el área no
  permite esa distancia, usa la candidata más lejana (nunca se queda en bucle).
  El `Random` se inyecta para poder probar la aparición con semillas.
- **Movimiento (`updateAsteroids`):** avance recto por
  `velocidad * deltaSeconds` y `wrapCoordinate` con margen igual al radio, así
  el asteroide sale completo antes de reaparecer por el lado opuesto.
- **Colisiones (`resolveBulletAsteroidCollisions`):** distancia entre centros
  menor o igual a `radio + kBulletCollisionRadius`. Cada bala consume como
  máximo un asteroide. Los impactos eliminan la bala y el asteroide, y agregan
  los hijos en el centro del padre con ángulos `padre ± kAsteroidSplitSpread`.
  Devuelve la lista de destruidos para el haptic y el puntaje (fase 6).
- **Oleadas:** cuando una colisión deja el área sin asteroides se genera la
  siguiente oleada con uno más (detalle en la sección de la fase 6).
- **Haptics:** destruir un asteroide dispara `HapticFeedback.mediumImpact`
  una vez por tick con impactos.
- **Dibujo:** cada asteroide se dibuja como polígono cerrado con
  `Path.addPolygon`, detrás de balas y nave.

## Partida (fase 6)

- **Estado:** `GameScreen` guarda `_score`, `_lives` (3), `_wave` (1),
  `_isGameOver`, `_invulnerabilityRemaining`, `_destructionRemaining` y
  `_explosionPosition`. Se mantiene el patrón de las fases anteriores (estado en
  la pantalla) y la lógica reutilizable se concentra en `game_logic.dart`.
- **Puntaje:** `AsteroidSizeMetrics.points` asigna 20/50/100 según el tamaño y
  `scoreForAsteroids` suma los destruidos en el tick. Se calcula con la lista
  que devuelve `resolveBulletAsteroidCollisions`, antes de agregar los hijos.
- **Oleadas:** `asteroidCountForWave(wave)` devuelve
  `kInitialAsteroids + wave - 1`. Cuando la lista de asteroides queda vacía y
  la partida sigue, `_startNextWave` incrementa `_wave` y genera esa cantidad
  de asteroides grandes. La oleada inicial también usa esa función.
- **Colisión nave–asteroide:** `findShipAsteroidCollision` compara la distancia
  entre centros con `kShipCollisionRadius + asteroid.size.radius`. No se evalúa
  mientras la nave es invulnerable.
- **Secuencia de destrucción:**
  1. `_destroyShip` descuenta una vida, guarda el punto del choque y activa
     `_destructionRemaining = kShipDestructionSeconds` (0.5 s); limpia las
     direcciones pulsadas.
  2. Durante la destrucción la nave no se dibuja ni recibe controles ni
     colisiones. Las balas y los asteroides siguen moviéndose y puntuando.
  3. Al terminar, si quedan vidas la nave reaparece en el centro con ángulo 0 y
     `kInvulnerabilitySeconds` (2 s) de invulnerabilidad; si no quedan vidas se
     activa `_isGameOver` y la partida se congela.
- **Invulnerabilidad:** `isShipVisibleDuringInvulnerability` alterna la
  visibilidad de la nave diez veces por segundo para comunicar el estado; el
  temporizador solo avanza mientras la nave está activa. Este parpadeo es el
  único indicador de la invulnerabilidad de reaparición: el escudo visible es
  exclusivo del powerup de la fase 8.
- **Game Over:** overlay dentro del área de juego con “Game Over”, el puntaje y
  el botón “Reiniciar”. Los controles se atenúan y se ignoran. `_restartGame`
  reinicia vidas, puntaje, oleada, nave, balas, asteroides y temporizadores.
- **Haptics:** `heavyImpact` al perder una vida, `mediumImpact` al destruir
  asteroides y `lightImpact` al reiniciar.
- **Dibujo:** `GamePainter` omite la nave cuando `showShip` es `false` y dibuja
  un estallido de líneas radiales que crece hasta `kExplosionMaxRadius` y se
  desvanece según `explosionProgress`.
- **Orden del tick:** avanzar balas y asteroides → resolver impactos y sumar
  puntaje → actualizar destrucción o nave/colisión → generar oleada si la
  partida continúa → disparar los haptics correspondientes.

## Skins y flama (fase 7)

- **Skins:** `ShipSkin` (`classic`, `dart`, `arrow`, `falcon`, `scout`) vive en
  `ship_skin.dart` junto con su etiqueta en español y `shipPathFor(skin)`, que
  devuelve la silueta en coordenadas locales escalada con `kShipSize`. La misma
  función la usan `GamePainter` y los previews del selector, así que el juego y
  la previsualización siempre coinciden.
- **Selección:** el HUD tiene un icono de paleta entre el puntaje y las vidas.
  `showSkinPicker` abre un `showModalBottomSheet` oscuro con las cinco formas;
  al tocar una se aplica al instante, vibra con `lightImpact` y el panel se
  cierra devolviendo la skin elegida.
- **Pausa:** mientras `_isChoosingSkin` es `true` el `Ticker` actualiza
  `_lastTick` pero no avanza la partida, así el jugador no recibe daño mientras
  elige y no hay saltos al cerrar el panel. Al abrirlo se limpian las
  direcciones pulsadas para evitar un movimiento atascado.
- **Alcance:** la skin se conserva al reiniciar la partida, pero no se persiste
  entre sesiones de la app (no se agregaron paquetes de almacenamiento). Es solo
  visual: `kShipCollisionRadius` no cambia.
- **Flama:** `_flamePhase` avanza con `deltaSeconds * kFlameFlickerRate` solo
  cuando `movementVector(_heldDirections)` no es cero y la nave es visible. El
  painter dibuja dos capas translúcidas (`kFlameOuterAlpha` y
  `kFlameInnerAlpha`) detrás del casco, con longitud `flameLengthAt(phase)`
  (base ± amplitud). `movementVector` también lo usa `updateShip`, así la
  diagonal se normaliza y las direcciones opuestas no encienden la flama.
- **Pruebas:** `movementVector` (vacío, una dirección, diagonal y opuestas),
  `flameLengthAt` (dentro de base ± amplitud) y `ShipSkin` (al menos 5 formas,
  etiquetas únicas y siluetas dentro del cuadro de `kShipSize`).
- **Selector en pruebas:** `test/skin_picker_test.dart` abre el panel y verifica
  que muestra las cinco etiquetas y que devuelve la skin tocada.

## Powerups (fase 8)

- **Entidad:** `PowerUp` (`models.dart`) guarda una `position` mutable, el
  `angle` fijo de deriva, su `PowerUpType` (`invulnerability` o `fanShot`) y un
  `remainingSeconds` mutable con el tiempo que le queda. Como las demás
  entidades, no lleva lógica de juego dentro.
- **Suelte:** tras resolver los impactos, si un asteroide se destruyó,
  `_maybeDropPowerUp` llama a `powerUpFromRolls` con dos ruletas de `Random` y
  el tiempo transcurrido desde el último suelte. Esa función devuelve `null` si
  ya hay un powerup en el área (como máximo uno a la vez), si faltan los
  `kPowerUpMinDropIntervalSeconds` (8 s) o si la ruleta no tocó el
  `kPowerUpDropChance` (15 %). Al soltar uno se reinicia el contador.
- **Flotación (`updatePowerUps`):** avanza con `kPowerUpSpeed * deltaSeconds`
  en su ángulo, se envuelve con `wrapCoordinate` usando el radio del anillo y
  descuenta `kPowerUpLifetimeSeconds` (10 s); al llegar a cero se elimina.
- **Recogida:** `findShipPowerUpCollision` compara la distancia entre centros
  con `kPowerUpCollisionRadius` (radio de la nave + radio del anillo). Se
  evalúa **antes** que el choque con asteroides, así un escudo tomado en el
  mismo cuadro salva la nave. Solo aplica mientras la nave está activa (ni
  destruida ni en Game Over) y vibra con `lightImpact`.
- **Efectos (`_applyPowerUp`):** cada poder renueva su temporizador a
  `kPowerUpDurationSeconds` (5 s) con `math.max`, así recogerlo de nuevo lo
  renueva y nunca se acumula. La inmunidad reutiliza `_invulnerabilityRemaining`
  (con su parpadeo) y enciende `_isShieldPowerUpActive` para el escudo
  visible; el abanico usa `_fanShotRemaining`, que solo descuenta mientras la
  nave está viva.
- **Escudo visible:** `_isShieldPowerUpActive` solo lo activa el powerup de
  inmunidad y se apaga al agotarse `_invulnerabilityRemaining`, en Game Over y
  al reiniciar. `_shieldPhase` avanza con `deltaSeconds * kShieldPulseRate`
  mientras está activo y `GamePainter` dibuja el anillo con
  `shieldAlphaAt(phase)` (opacidad `kShieldBaseAlpha ± kShieldPulseAmplitude`,
  radio `kShieldRadius`) en coordenadas del mundo, así no rota con la nave. El
  anillo se dibuja antes del corte de `showShip`, de modo que permanece
  visible aunque el casco parpadee.
- **Escudo y asteroides:** mientras `_isShieldPowerUpActive`, `_onTick` suma a
  los impactos de bala los que devuelve `resolveShieldAsteroidCollisions`, que
  destruye todo asteroide cuya distancia a la nave sea
  `kShieldRadius + asteroid.size.radius` y lo divide con `splitAsteroid`. Los
  destruidos entran en la misma lista que ya usan el puntaje, el sorteo de
  suelte y el haptic `mediumImpact`, así que no hay reglas duplicadas. Los
  hijos se agregan al terminar de recorrer la lista: solo se divide un nivel
  por tick y la cascada continúa en los siguientes. La invulnerabilidad de
  reaparición no rompe nada y la nave no pierde vida, porque la colisión con
  asteroides sigue desactivada mientras hay inmunidad. El escudo evalúa la
  posición de la nave al inicio del tick, por lo que un poder recién tomado
  empieza a romper en el cuadro siguiente.
- **Disparo en abanico:** mientras `_fanShotRemaining > 0`, `_handleFire`
  llama a `buildFanBullets`, que devuelve 4 balas desde la punta con ángulos
  `nave ± 22.5°` y `nave ± 7.5°` (`kFanShotSpacing` = 15°). El tope sube de
  `kMaxBullets` (5) a `kFanShotMaxBullets` (16) durante el efecto: si no caben
  las cuatro del toque, no dispara nada. Al expirar, las balas ya lanzadas
  siguen su vuelo con las reglas habituales.
- **Dibujo:** `GamePainter` dibuja un anillo con el símbolo del poder (escudo
  o abanico, con los mismos ángulos que las balas que otorga) detrás de las
  balas, y lo parpadea en los últimos `kPowerUpBlinkThresholdSeconds` (2 s)
  con `isPowerUpVisibleDuringBlink`.
- **Indicadores:** `_buildActivePowerUps` muestra en la esquina superior del
  área de juego el icono, los segundos restantes (redondeados hacia arriba) y
  la barra de tiempo de cada efecto activo. El icono de escudo solo aparece con
  el powerup (`_isShieldPowerUpActive`), así la invulnerabilidad de reaparición
  se comunica únicamente con el parpadeo. Va en el `Stack` sobre el
  `CustomPaint`, así no altera el layout ni el tamaño del área de juego.
- **Ciclo de partida:** Game Over limpia `_powerUps`, `_fanShotRemaining` y
  `_isShieldPowerUpActive`; `_restartGame` hace lo mismo (y reinicia
  `_shieldPhase`) además del contador de suelte. Los powerups sobreviven al
  cambio de oleada y se congelan con la pausa del selector de skins como todo
  lo demás.
- **Pruebas:** sorteos (probabilidad, espera, cupo y tipo), creación, deriva
  con envoltura, caducidad, recogida por distancia, parpadeo, la geometría y
  el cupo del abanico, el pulso del escudo (`shieldAlphaAt` se mantiene
  dentro de `base ± amplitud`) y la colisión del escudo (anillo contra casco,
  división de los destruidos y varios asteroides a la vez).

## Pausa (fase 9)

- **Estado:** `_isPaused` en `game_screen.dart`. Mientras es `true`, `_onTick`
  actualiza `_lastTick` y sale antes de avanzar la partida (igual que con el
  selector de skins), así no hay salto de tiempo al reanudar.
- **Botón:** el HUD tiene un `IconButton` junto al de paleta que alterna entre
  `Icons.pause_outlined` y `Icons.play_arrow_outlined`, con tooltip “Pausar” /
  “Reanudar” y vibración `lightImpact`. Se deshabilita (icono atenuado con
  `disabledColor`) durante Game Over y mientras el selector de skins está
  abierto.
- **Overlay:** al pausar se dibuja un overlay dentro del área de juego con el
  texto “Pausa” y el botón “Reanudar”, que comparte `_overlayButtonStyle` con
  el botón “Reiniciar” de Game Over.
- **Controles:** `_areControlsBlocked` combina Game Over, destrucción de la
  nave y pausa; mientras sea `true` los controles se atenúan (opacidad 0.35),
  se ignoran los toques (`IgnorePointer`) y `_handleDirectionDown` /
  `_handleFire` no hacen nada. Al pausar se limpian las direcciones pulsadas
  para evitar un movimiento atascado al reanudar.
- **Interacciones:** `_togglePause` se ignora en Game Over o con el selector de
  skins abierto; `_openSkinPicker` no se abre con la pausa activa (un solo
  estado de pausa a la vez) y `_restartGame` limpia `_isPaused`, así el
  reinicio siempre arranca en marcha. El puntaje, las vidas, los asteroides,
  los powerups y los temporizadores se conservan tal cual.
- **Pruebas:** `test/pause_test.dart` verifica que el overlay aparece al
  pausar y desaparece al reanudar, que los controles quedan atenuados y que el
  puntaje y las vidas se conservan.

## Barras de tiempo (fase 10)

- **Constantes:** en `game_logic.dart` viven los colores de las barras
  (`kFanShotBarColor` azul para el abanico, `kShieldBarColor` rojo para el
  escudo), la pista (`kPowerUpBarTrackColor`), las medidas (`kPowerUpBarWidth`,
  `kPowerUpBarHeight`) y el ancho fijo del texto de segundos
  (`kPowerUpSecondsLabelWidth`).
- **Fracción de tiempo:** `remainingTimeFraction(remaining, total)` es la
  única fuente del relleno de la barra; limita el resultado a `[0, 1]` y
  devuelve `0` si `total <= 0`, así la barra nunca se dibuja fuera de sus
  límites y se puede probar sin widgets.
- **Alcance del escudo:** `GameScreen._isShieldPowerUpActive` distingue el escudo
  de un powerup de la invulnerabilidad de 2 s que da la reaparición tras
  perder una vida. Se enciende al recoger el poder, se apaga al agotarse el
  tiempo, al reaparecer, en Game Over y al reiniciar. Por eso la barra roja
  solo aparece con el powerup, como se pidió.
- **Dibujo:** `_buildTimeBar` pinta una pista tenue y, encima, un relleno de
  color cuyo ancho es `kPowerUpBarWidth * fracción`. Es un `Stack` de
  `Container` sin depender de los widgets del tema de Material. Cada efecto
  usa una fila `_buildPowerUpRow` (icono, barra y segundos con ancho fijo) y
  las filas se apilan en un `Column` cuando están activas a la vez.
- **Pruebas:** `remainingTimeFraction` cubre barra llena, vacía, lineal,
  valores fuera de rango y duración total inválida.

## Convención de fases

Cada fase sigue el mismo patrón:

1. Agregar o modificar el modelo en `models.dart` (si introduce una entidad).
2. Agregar la lógica y sus constantes en `game_logic.dart` (sin widgets).
3. Dibujar en `game_painter.dart`.
4. Conectar estado y callbacks en `game_screen.dart` / `controls.dart`.
5. Agregar pruebas en `test/game_logic_test.dart` cuando haya lógica.
6. Actualizar `docs/`, `README.md`, `AGENTS.md` y `PLAN.md`.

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

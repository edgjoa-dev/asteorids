import 'dart:math' as math;

import 'package:flutter/scheduler.dart' show Ticker;
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../widgets/controls.dart';
import '../widgets/skin_picker.dart';
import 'game_logic.dart';
import 'game_painter.dart';
import 'models.dart';
import 'ship_skin.dart';

/// Pantalla del juego con tres zonas (PLAN.md):
/// arriba puntaje y vidas, al centro el área de juego y abajo los controles.
///
/// Contiene el bucle del juego: un `Ticker` actualiza la nave, las balas y los
/// asteroides en cada cuadro. Desde la fase 6 también controla vidas, puntaje,
/// oleadas, destrucción de la nave, invulnerabilidad y Game Over, y desde la
/// fase 9 la pausa manual desde el HUD.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  final Ship _ship = Ship();

  // Balas y asteroides activos. Se mutan en el mismo lugar para no recrear las
  // listas en cada tick.
  final List<Bullet> _bullets = [];
  final List<Asteroid> _asteroids = [];
  final math.Random _random = math.Random();

  // Direcciones pulsadas ahora, de la más reciente a la más antigua: la nave
  // apunta a la primera de la lista y se mueve con todas a la vez.
  final List<ControlDirection> _heldDirections = [];

  // Tamaño real del área de juego, conocido al primer layout; también es la
  // señal de que la nave ya está centrada.
  Size _playAreaSize = Size.zero;
  bool _isShipPlaced = false;

  // Estado de la partida (fase 6).
  int _score = 0;
  int _lives = kStartingLives;
  int _wave = 1;
  bool _isGameOver = false;

  // Skin elegida y flama de aceleración (fase 7). El skin se conserva al
  // reiniciar, pero no se guarda entre sesiones de la app.
  ShipSkin _shipSkin = ShipSkin.classic;
  double _flamePhase = 0;
  bool _isChoosingSkin = false;

  // Pausa manual (fase 9): el botón del HUD congela la partida en curso sin
  // perder el progreso; el botón del overlay la reanuda.
  bool _isPaused = false;

  // Tiempo restante de invulnerabilidad tras reaparecer o por un escudo.
  double _invulnerabilityRemaining = 0;

  // Powerups en el área y efectos activos (fase 8).
  final List<PowerUp> _powerUps = [];
  double _fanShotRemaining = 0;

  // Escudo del powerup de inmunidad: solo el poder otorga el anillo visible;
  // la invulnerabilidad de reaparición (fase 6) mantiene solo el parpadeo.
  bool _isShieldPowerUpActive = false;
  double _shieldPhase = 0;

  // Tiempo desde el último powerup suelto; arranca en la espera mínima para
  // que el primer asteroide destruido pueda soltar uno.
  double _secondsSinceLastPowerUpDrop = kPowerUpMinDropIntervalSeconds;

  // Destrucción de la nave: mientras dura no se dibuja ni se controla.
  double _destructionRemaining = 0;
  Offset _explosionPosition = Offset.zero;

  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

  Offset get _respawnPosition => _playAreaSize.center(Offset.zero);

  /// La nave no recibe controles ni colisiones durante la destrucción o el
  /// Game Over.
  bool get _isShipInactive => _isGameOver || _destructionRemaining > 0;

  bool get _isShipVisible =>
      !_isShipInactive &&
      isShipVisibleDuringInvulnerability(_invulnerabilityRemaining);

  /// Los controles se atenúan e ignoran durante Game Over, la destrucción de
  /// la nave o la pausa.
  bool get _areControlsBlocked => _isShipInactive || _isPaused;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  /// Actualiza el estado del juego en cada cuadro del `Ticker`.
  void _onTick(Duration elapsed) {
    final deltaSeconds =
        (elapsed - _lastTick).inMicroseconds / Duration.microsecondsPerSecond;
    _lastTick = elapsed;

    // Sin área conocida no hay nada que actualizar y, con Game Over, el
    // selector de skins abierto o la pausa activa, la partida queda congelada.
    // `_lastTick` se actualiza antes de salir, así que al reanudar no hay
    // salto de tiempo.
    if (_playAreaSize == Size.zero ||
        _isGameOver ||
        _isChoosingSkin ||
        _isPaused) {
      return;
    }

    // Si no hay nada que mover ni temporizadores activos, se evita el rebuild.
    if (_heldDirections.isEmpty &&
        _bullets.isEmpty &&
        _asteroids.isEmpty &&
        _powerUps.isEmpty &&
        _invulnerabilityRemaining <= 0 &&
        _fanShotRemaining <= 0 &&
        _destructionRemaining <= 0) {
      return;
    }

    final cappedDelta = deltaSeconds > kMaxFrameDeltaSeconds
        ? kMaxFrameDeltaSeconds
        : deltaSeconds;

    var destroyedAsteroids = <Asteroid>[];
    var lostLife = false;
    var pickedUpPowerUp = false;

    setState(() {
      updateBullets(
        bullets: _bullets,
        deltaSeconds: cappedDelta,
        playArea: _playAreaSize,
      );
      updateAsteroids(
        asteroids: _asteroids,
        deltaSeconds: cappedDelta,
        playArea: _playAreaSize,
      );
      destroyedAsteroids = [
        ...resolveBulletAsteroidCollisions(
          bullets: _bullets,
          asteroids: _asteroids,
          random: _random,
        ),
        // El escudo del powerup rompe los asteroides que tocan su anillo.
        if (_isShieldPowerUpActive)
          ...resolveShieldAsteroidCollisions(
            ship: _ship,
            asteroids: _asteroids,
            random: _random,
          ),
      ];
      _score += scoreForAsteroids(destroyedAsteroids);

      // Un asteroide destruido puede soltar un powerup (fase 8).
      if (destroyedAsteroids.isNotEmpty) {
        _maybeDropPowerUp(destroyedAsteroids.first.position);
      }
      updatePowerUps(
        powerUps: _powerUps,
        deltaSeconds: cappedDelta,
        playArea: _playAreaSize,
      );
      _secondsSinceLastPowerUpDrop += cappedDelta;

      if (_destructionRemaining > 0) {
        _updateDestruction(cappedDelta);
      } else {
        // La flama solo avanza mientras la nave se desplaza de verdad.
        if (movementVector(_heldDirections) != Offset.zero) {
          _flamePhase += cappedDelta * kFlameFlickerRate;
        }
        if (_updateActiveShip(cappedDelta)) pickedUpPowerUp = true;
        if (_destructionRemaining > 0) lostLife = true;
      }

      // Una oleada nueva solo aparece si la partida sigue y queda alguna vida.
      if (!_isGameOver && _lives > 0 && _asteroids.isEmpty) {
        _startNextWave();
      }
    });

    if (lostLife) {
      HapticFeedback.heavyImpact();
    }
    if (destroyedAsteroids.isNotEmpty) {
      HapticFeedback.mediumImpact();
    }
    if (pickedUpPowerUp) {
      HapticFeedback.lightImpact();
    }
  }

  /// Sortea el suelte de un powerup en el punto de un asteroide destruido.
  ///
  /// La probabilidad, la espera mínima y el cupo de uno por vez viven en
  /// `powerUpFromRolls` (fase 8).
  void _maybeDropPowerUp(Offset position) {
    final type = powerUpFromRolls(
      chanceRoll: _random.nextDouble(),
      typeRoll: _random.nextDouble(),
      secondsSinceLastDrop: _secondsSinceLastPowerUpDrop,
      powerUpOnField: _powerUps.isNotEmpty,
    );
    if (type == null) return;
    _powerUps.add(
      createPowerUp(position: position, type: type, random: _random),
    );
    _secondsSinceLastPowerUpDrop = 0;
  }

  /// Aplica el poder recogido, renovando su duración si ya estaba activo.
  void _applyPowerUp(PowerUpType type) {
    switch (type) {
      case PowerUpType.invulnerability:
        _isShieldPowerUpActive = true;
        _invulnerabilityRemaining = math.max(
          _invulnerabilityRemaining,
          kPowerUpDurationSeconds,
        );
      case PowerUpType.fanShot:
        _fanShotRemaining = math.max(
          _fanShotRemaining,
          kPowerUpDurationSeconds,
        );
    }
  }

  /// Avanza la nave viva, recoge powerups y comprueba el choque con asteroides.
  ///
  /// Devuelve `true` si en este cuadro se recogió un poder, para que el tick
  /// dispare su haptic fuera de `setState`.
  bool _updateActiveShip(double deltaSeconds) {
    if (_invulnerabilityRemaining > 0) {
      _invulnerabilityRemaining = math.max(
        0.0,
        _invulnerabilityRemaining - deltaSeconds,
      );
      // Agotada la inmunidad del poder desaparece su escudo visible.
      if (_invulnerabilityRemaining <= 0) {
        _isShieldPowerUpActive = false;
      }
    }
    if (_fanShotRemaining > 0) {
      _fanShotRemaining = math.max(0.0, _fanShotRemaining - deltaSeconds);
    }
    if (_isShieldPowerUpActive) {
      _shieldPhase += deltaSeconds * kShieldPulseRate;
    }

    updateShip(
      ship: _ship,
      heldDirections: _heldDirections,
      deltaSeconds: deltaSeconds,
      playArea: _playAreaSize,
    );

    // La recogida se evalúa antes que los choques: un escudo tomado en este
    // mismo cuadro salva la nave.
    var pickedUpPowerUp = false;
    final powerUp = findShipPowerUpCollision(ship: _ship, powerUps: _powerUps);
    if (powerUp != null) {
      _powerUps.remove(powerUp);
      _applyPowerUp(powerUp.type);
      pickedUpPowerUp = true;
    }

    if (_invulnerabilityRemaining > 0) return pickedUpPowerUp;

    final collision = findShipAsteroidCollision(
      ship: _ship,
      asteroids: _asteroids,
    );
    if (collision != null) {
      _destroyShip();
    }
    return pickedUpPowerUp;
  }

  /// Descuenta una vida y arranca la destrucción de la nave.
  void _destroyShip() {
    _lives--;
    _explosionPosition = _ship.position;
    _destructionRemaining = kShipDestructionSeconds;
    _heldDirections.clear();
  }

  /// Avanza la destrucción y, al terminar, reaparece o muestra Game Over.
  void _updateDestruction(double deltaSeconds) {
    _destructionRemaining = math.max(0.0, _destructionRemaining - deltaSeconds);
    if (_destructionRemaining > 0) return;

    if (_lives <= 0) {
      _isGameOver = true;
      _bullets.clear();
      _powerUps.clear();
      _fanShotRemaining = 0;
      _isShieldPowerUpActive = false;
      return;
    }

    _ship.position = _respawnPosition;
    _ship.angle = 0;
    _invulnerabilityRemaining = kInvulnerabilitySeconds;
    _isShieldPowerUpActive = false;
  }

  /// Genera la siguiente oleada, con un asteroide grande más.
  void _startNextWave() {
    _wave++;
    _asteroids.addAll(
      spawnAsteroids(
        playArea: _playAreaSize,
        shipPosition: _destructionRemaining > 0
            ? _respawnPosition
            : _ship.position,
        random: _random,
        count: asteroidCountForWave(_wave),
      ),
    );
  }

  void _handleDirectionDown(ControlDirection direction) {
    if (_areControlsBlocked) return;
    if (!_heldDirections.contains(direction)) {
      _heldDirections.add(direction);
    }
  }

  void _handleDirectionUp(ControlDirection direction) {
    _heldDirections.remove(direction);
  }

  /// Dispara una bala por toque, o las cuatro del abanico si está activo.
  ///
  /// Mientras dura el disparo en abanico el tope sube a `kFanShotMaxBullets`
  /// y el disparo se ignora si no caben las cuatro balas del toque (fase 8).
  void _handleFire() {
    if (_playAreaSize == Size.zero || _areControlsBlocked) return;

    final List<Bullet> newBullets;
    if (_fanShotRemaining > 0) {
      newBullets = buildFanBullets(ship: _ship, activeBullets: _bullets.length);
    } else {
      final bullet = fireBullet(ship: _ship, activeBullets: _bullets.length);
      newBullets = bullet == null ? const [] : [bullet];
    }
    if (newBullets.isEmpty) return;
    setState(() => _bullets.addAll(newBullets));
  }

  /// Abre el selector de skins y pausa la partida mientras está visible.
  Future<void> _openSkinPicker() async {
    if (_isChoosingSkin || _isPaused) return;
    _heldDirections.clear();
    setState(() => _isChoosingSkin = true);

    final selected = await showSkinPicker(
      context: context,
      selected: _shipSkin,
    );
    if (!mounted) return;

    setState(() {
      _isChoosingSkin = false;
      if (selected != null) {
        _shipSkin = selected;
      }
    });
  }

  /// Pausa o reanuda la partida en curso.
  ///
  /// Al pausar se limpian las direcciones pulsadas para evitar un movimiento
  /// atascado al reanudar. El `Ticker` sigue corriendo y actualiza
  /// `_lastTick`, por lo que la partida no avanza durante la pausa ni salta
  /// al continuar.
  void _togglePause() {
    if (_isGameOver || _isChoosingSkin) return;
    HapticFeedback.lightImpact();
    setState(() {
      _isPaused = !_isPaused;
      if (_isPaused) {
        _heldDirections.clear();
      }
    });
  }

  /// Reinicia la partida completa manteniendo el tamaño del área de juego.
  void _restartGame() {
    if (_playAreaSize == Size.zero) return;
    HapticFeedback.lightImpact();
    setState(() {
      _score = 0;
      _lives = kStartingLives;
      _wave = 1;
      _isGameOver = false;
      _isPaused = false;
      _invulnerabilityRemaining = 0;
      _isShieldPowerUpActive = false;
      _shieldPhase = 0;
      _destructionRemaining = 0;
      _explosionPosition = Offset.zero;
      _powerUps.clear();
      _fanShotRemaining = 0;
      _secondsSinceLastPowerUpDrop = kPowerUpMinDropIntervalSeconds;
      _heldDirections.clear();
      _bullets.clear();
      _asteroids.clear();
      _ship.position = _respawnPosition;
      _ship.angle = 0;
      _asteroids.addAll(
        spawnAsteroids(
          playArea: _playAreaSize,
          shipPosition: _ship.position,
          random: _random,
          count: asteroidCountForWave(_wave),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kGameBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHud(),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final size = constraints.biggest;
                  // La primera vez se conoce el tamaño real del área de
                  // juego y se centra la nave.
                  if (size != _playAreaSize) {
                    _playAreaSize = size;
                    if (!_isShipPlaced) {
                      _ship.position = size.center(Offset.zero);
                      _isShipPlaced = true;
                      _asteroids.addAll(
                        spawnAsteroids(
                          playArea: size,
                          shipPosition: _ship.position,
                          random: _random,
                          count: asteroidCountForWave(_wave),
                        ),
                      );
                    }
                  }
                  return SizedBox.expand(
                    child: Stack(
                      children: [
                        Positioned.fill(
                          // Recorta el área para que la nave al envolverse no
                          // invada el HUD ni los controles.
                          child: ClipRect(
                            child: CustomPaint(
                              painter: GamePainter(
                                ship: _ship,
                                bullets: _bullets,
                                asteroids: _asteroids,
                                powerUps: _powerUps,
                                shipSkin: _shipSkin,
                                showShip: _isShipVisible,
                                showFlame:
                                    _isShipVisible &&
                                    movementVector(_heldDirections) !=
                                        Offset.zero,
                                flamePhase: _flamePhase,
                                showShield:
                                    _isShieldPowerUpActive && !_isShipInactive,
                                shieldPhase: _shieldPhase,
                                explosionPosition: _destructionRemaining > 0
                                    ? _explosionPosition
                                    : null,
                                explosionProgress: _destructionRemaining > 0
                                    ? 1 -
                                          _destructionRemaining /
                                              kShipDestructionSeconds
                                    : null,
                              ),
                              child: const SizedBox.expand(),
                            ),
                          ),
                        ),
                        if (_fanShotRemaining > 0 || _isShieldPowerUpActive)
                          Positioned(
                            top: 8,
                            left: 12,
                            child: _buildActivePowerUps(),
                          ),
                        if (_isGameOver)
                          Positioned.fill(child: _buildGameOverOverlay()),
                        if (_isPaused)
                          Positioned.fill(child: _buildPauseOverlay()),
                      ],
                    ),
                  );
                },
              ),
            ),
            IgnorePointer(
              ignoring: _areControlsBlocked,
              child: AnimatedOpacity(
                opacity: _areControlsBlocked ? 0.35 : 1,
                duration: const Duration(milliseconds: 150),
                child: Controls(
                  onDirectionDown: _handleDirectionDown,
                  onDirectionUp: _handleDirectionUp,
                  onFire: _handleFire,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHud() {
    const style = TextStyle(
      color: kGameForegroundColor,
      fontSize: 18,
      fontWeight: FontWeight.w600,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Puntaje: $_score', style: style),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: _isGameOver || _isChoosingSkin ? null : _togglePause,
                tooltip: _isPaused ? 'Reanudar' : 'Pausar',
                icon: Icon(
                  _isPaused ? Icons.play_arrow_outlined : Icons.pause_outlined,
                ),
                color: kGameForegroundColor,
                disabledColor: kGameForegroundColor.withValues(alpha: 0.35),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              ),
              IconButton(
                onPressed: _openSkinPicker,
                tooltip: 'Elegir nave',
                icon: const Icon(Icons.palette_outlined),
                color: kGameForegroundColor,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              ),
            ],
          ),
          Text('Vidas: $_lives', style: style),
        ],
      ),
    );
  }

  /// Indicador de los poderes activos, fijo en la esquina del área de juego.
  ///
  /// Cada efecto muestra su icono, su barra de tiempo restante y los segundos
  /// que quedan (redondeados hacia arriba). El abanico usa barra azul y el
  /// escudo barra roja (fase 10). Se dibuja sobre el painter sin alterar el
  /// layout.
  Widget _buildActivePowerUps() {
    const style = TextStyle(
      color: kGameForegroundColor,
      fontSize: 16,
      fontWeight: FontWeight.w600,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_fanShotRemaining > 0)
          _buildPowerUpRow(
            icon: Icons.call_split,
            barColor: kFanShotBarColor,
            fraction: remainingTimeFraction(
              remaining: _fanShotRemaining,
              total: kPowerUpDurationSeconds,
            ),
            secondsRemaining: _fanShotRemaining.ceil(),
            style: style,
          ),
        if (_isShieldPowerUpActive) ...[
          const SizedBox(height: 8),
          _buildPowerUpRow(
            icon: Icons.shield_outlined,
            barColor: kShieldBarColor,
            fraction: remainingTimeFraction(
              remaining: _invulnerabilityRemaining,
              total: kPowerUpDurationSeconds,
            ),
            secondsRemaining: _invulnerabilityRemaining.ceil(),
            style: style,
          ),
        ],
      ],
    );
  }

  /// Fila de un poder activo: icono, barra de tiempo y segundos restantes.
  Widget _buildPowerUpRow({
    required IconData icon,
    required Color barColor,
    required double fraction,
    required int secondsRemaining,
    required TextStyle style,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: kGameForegroundColor, size: 20),
        const SizedBox(width: 6),
        _buildTimeBar(color: barColor, fraction: fraction),
        SizedBox(
          width: kPowerUpSecondsLabelWidth,
          child: Text(
            '$secondsRemaining s',
            style: style,
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }

  /// Barra de tiempo restante: pista tenue con el relleno de color encima.
  ///
  /// El relleno mide `ancho * fracción`, así la barra se vacía de derecha a
  /// izquierda y no depende de widgets del tema.
  Widget _buildTimeBar({required Color color, required double fraction}) {
    final radius = BorderRadius.circular(kPowerUpBarHeight / 2);
    return Stack(
      children: [
        Container(
          width: kPowerUpBarWidth,
          height: kPowerUpBarHeight,
          decoration: BoxDecoration(
            color: kPowerUpBarTrackColor,
            borderRadius: radius,
          ),
        ),
        Container(
          width: kPowerUpBarWidth * fraction,
          height: kPowerUpBarHeight,
          decoration: BoxDecoration(color: color, borderRadius: radius),
        ),
      ],
    );
  }

  /// Estilo de los botones de acción de los overlays (Game Over y Pausa).
  static final ButtonStyle _overlayButtonStyle = OutlinedButton.styleFrom(
    foregroundColor: kGameForegroundColor,
    side: const BorderSide(color: kGameForegroundColor, width: 2),
    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
    textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
  );

  /// Overlay de pausa dentro del área de juego: ofrece reanudar la partida
  /// en curso sin perder el progreso.
  Widget _buildPauseOverlay() {
    return ColoredBox(
      color: const Color(0xCC000000),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Pausa',
              style: TextStyle(
                color: kGameForegroundColor,
                fontSize: 36,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: _togglePause,
              style: _overlayButtonStyle,
              child: const Text('Reanudar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGameOverOverlay() {
    return ColoredBox(
      color: const Color(0xCC000000),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Game Over',
              style: TextStyle(
                color: kGameForegroundColor,
                fontSize: 36,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Puntaje: $_score',
              style: const TextStyle(
                color: kGameForegroundColor,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 28),
            OutlinedButton(
              onPressed: _restartGame,
              style: _overlayButtonStyle,
              child: const Text('Reiniciar'),
            ),
          ],
        ),
      ),
    );
  }
}

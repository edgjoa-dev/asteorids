import 'package:flutter/scheduler.dart' show Ticker;
import 'package:material_ui/material_ui.dart';

import '../widgets/controls.dart';
import 'game_logic.dart';
import 'game_painter.dart';
import 'models.dart';

/// Pantalla del juego con tres zonas (PLAN.md):
/// arriba puntaje y vidas, al centro el área de juego y abajo los controles.
///
/// Contiene el bucle del juego (fase 3): un `Ticker` actualiza la nave en
/// cada cuadro y fuerza el repintado.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  final Ship _ship = Ship();

  // Direcciones pulsadas ahora, de la más reciente a la más antigua: la nave
  // apunta a la primera de la lista y se mueve con todas a la vez.
  final List<ControlDirection> _heldDirections = [];

  // Tamaño real del área de juego, conocido al primer layout; también es la
  // señal de que la nave ya está centrada.
  Size _playAreaSize = Size.zero;
  bool _isShipPlaced = false;

  // Valores de la fase 2 (pantalla base): se vuelven mutables en la fase 6,
  // cuando el juego empiece a calcular puntaje y perder vidas.
  final int _score = 0;
  final int _lives = kStartingLives;

  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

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

    // Sin área conocida o sin direcciones pulsadas no hay nada visual que
    // repintar, así que se evita el rebuild del árbol.
    if (_playAreaSize == Size.zero || _heldDirections.isEmpty) return;

    setState(() {
      updateShip(
        ship: _ship,
        heldDirections: _heldDirections,
        deltaSeconds: deltaSeconds > kMaxFrameDeltaSeconds
            ? kMaxFrameDeltaSeconds
            : deltaSeconds,
        playArea: _playAreaSize,
      );
    });
  }

  void _handleDirectionDown(ControlDirection direction) {
    if (!_heldDirections.contains(direction)) {
      _heldDirections.add(direction);
    }
  }

  void _handleDirectionUp(ControlDirection direction) {
    _heldDirections.remove(direction);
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
                    }
                  }
                  // Recorta el área para que la nave al envolverse no invada
                  // el HUD ni los controles.
                  return ClipRect(
                    child: CustomPaint(
                      painter: GamePainter(ship: _ship),
                      child: const SizedBox.expand(),
                    ),
                  );
                },
              ),
            ),
            Controls(
              onDirectionDown: _handleDirectionDown,
              onDirectionUp: _handleDirectionUp,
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
          Text('Vidas: $_lives', style: style),
        ],
      ),
    );
  }
}

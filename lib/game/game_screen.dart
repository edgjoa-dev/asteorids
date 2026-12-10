import 'package:material_ui/material_ui.dart';

import '../widgets/controls.dart';
import 'game_logic.dart';
import 'game_painter.dart';
import 'models.dart';

/// Pantalla del juego con tres zonas (PLAN.md):
/// arriba puntaje y vidas, al centro el área de juego y abajo los controles.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final Ship _ship = Ship();

  // Valores de la fase 2 (pantalla base): se vuelven mutables en la fase 6,
  // cuando el juego empiece a calcular puntaje y perder vidas.
  final int _score = 0;
  final int _lives = kStartingLives;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kGameBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHud(),
            Expanded(
              child: CustomPaint(
                painter: GamePainter(ship: _ship),
                child: const SizedBox.expand(),
              ),
            ),
            const Controls(),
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

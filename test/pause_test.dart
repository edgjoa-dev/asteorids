import 'package:asteroids_app/game/game_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('la pausa congela la partida y el overlay la reanuda', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: GameScreen()));

    // La primera vez se conoce el tamaño real del área de juego.
    await tester.pump();

    expect(find.text('Pausa'), findsNothing);

    await tester.tap(find.byTooltip('Pausar'));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Pausa'), findsOneWidget);
    expect(find.text('Reanudar'), findsOneWidget);
    expect(find.byTooltip('Reanudar'), findsOneWidget);

    // Los controles táctiles quedan atenuados e ignorados durante la pausa.
    final controls = tester.widget<AnimatedOpacity>(
      find.byType(AnimatedOpacity),
    );
    expect(controls.opacity, 0.35);

    await tester.tap(find.text('Reanudar'));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Pausa'), findsNothing);
    expect(find.text('Reanudar'), findsNothing);
    expect(find.byTooltip('Pausar'), findsOneWidget);

    final resumedControls = tester.widget<AnimatedOpacity>(
      find.byType(AnimatedOpacity),
    );
    expect(resumedControls.opacity, 1);
  });

  testWidgets('la partida conserva su progreso al reanudar', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: GameScreen()));
    await tester.pump();

    await tester.tap(find.byTooltip('Pausar'));
    await tester.pump(const Duration(milliseconds: 200));

    // El HUD sigue mostrando el puntaje y las vidas de la partida pausada.
    expect(find.text('Puntaje: 0'), findsOneWidget);
    expect(find.text('Vidas: 3'), findsOneWidget);

    await tester.tap(find.text('Reanudar'));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Puntaje: 0'), findsOneWidget);
    expect(find.text('Vidas: 3'), findsOneWidget);
  });
}

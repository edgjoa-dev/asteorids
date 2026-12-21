import 'package:asteroids_app/game/ship_skin.dart';
import 'package:asteroids_app/widgets/skin_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('el selector muestra las cinco skins y devuelve la elegida', (
    tester,
  ) async {
    ShipSkin? selected;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              selected = await showSkinPicker(
                context: context,
                selected: ShipSkin.classic,
              );
            },
            child: const Text('Abrir selector'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir selector'));
    await tester.pumpAndSettle();

    for (final skin in ShipSkin.values) {
      expect(find.text(skin.label), findsOneWidget);
    }

    await tester.tap(find.text(ShipSkin.dart.label));
    await tester.pumpAndSettle();

    expect(selected, ShipSkin.dart);
  });
}

import 'package:alma_frontend/main.dart';
import 'package:alma_frontend/pantallas/onboarding.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('la primera vez muestra los avisos y los recuerda',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    expect(await PantallaOnboarding.yaVisto(), isFalse);

    await tester.pumpWidget(const AlmaApp());
    await tester.tap(find.text('Entendí, seguir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Permitir y seguir'));
    await tester.pumpAndSettle();

    expect(find.text('Escanear\nmedicamento'), findsOneWidget);
    expect(await PantallaOnboarding.yaVisto(), isTrue);
  });

  testWidgets('las siguientes veces arranca directo en el inicio',
      (tester) async {
    await tester.pumpWidget(const AlmaApp(mostrarAvisos: false));
    await tester.pumpAndSettle();

    expect(find.text('Entendí, seguir'), findsNothing);
    expect(find.text('Escanear\nmedicamento'), findsOneWidget);
  });
}

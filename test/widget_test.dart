import 'package:flutter_test/flutter_test.dart';

import 'package:alma_frontend/main.dart';

void main() {
  testWidgets('la pantalla de arranque muestra el boton de conexion',
      (WidgetTester tester) async {
    await tester.pumpWidget(const AlmaApp());

    expect(find.text('Probar conexion'), findsOneWidget);
    expect(find.textContaining('Asistente de Lectura'), findsOneWidget);
  });
}

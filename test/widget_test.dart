import 'package:flutter_test/flutter_test.dart';

import 'package:alma_frontend/main.dart';

void main() {
  testWidgets('la pantalla de inicio muestra la accion de escaneo',
      (WidgetTester tester) async {
    await tester.pumpWidget(const AlmaApp());

    expect(find.text('Escanear\nmedicamento'), findsOneWidget);
    expect(find.text('Historial'), findsOneWidget);
  });
}

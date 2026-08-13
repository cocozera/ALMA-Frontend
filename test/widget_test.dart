import 'package:flutter_test/flutter_test.dart';

import 'package:alma_frontend/main.dart';
import 'package:alma_frontend/pantallas/inicio.dart';
import 'package:flutter/material.dart';

void main() {
  testWidgets('la app arranca con el aviso de alcance',
      (WidgetTester tester) async {
    await tester.pumpWidget(const AlmaApp());

    expect(find.textContaining('no sustituye la consulta'), findsOneWidget);
    expect(find.text('ENTENDIDO, CONTINUAR'), findsOneWidget);
  });

  testWidgets('los dos avisos llevan a la pantalla de inicio',
      (WidgetTester tester) async {
    await tester.pumpWidget(const AlmaApp());

    await tester.tap(find.text('ENTENDIDO, CONTINUAR'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No se graba video'), findsOneWidget);

    await tester.tap(find.text('ENTENDIDO, CONTINUAR'));
    await tester.pumpAndSettle();
    expect(find.text('ESCANEAR\nMEDICAMENTO'), findsOneWidget);
    expect(find.text('MI CUENTA'), findsOneWidget);
  });

  testWidgets('sin cuenta, mi cuenta ofrece crear una',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: PantallaInicio()));

    await tester.tap(find.text('MI CUENTA'));
    await tester.pumpAndSettle();

    expect(find.text('No tienes una cuenta creada'), findsOneWidget);
    expect(find.text('CREAR UNA CUENTA'), findsOneWidget);
  });
}

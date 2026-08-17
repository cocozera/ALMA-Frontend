import 'package:flutter_test/flutter_test.dart';

import 'package:alma_frontend/main.dart';
import 'package:alma_frontend/pantallas/inicio.dart';
import 'package:flutter/material.dart';

void main() {
  testWidgets('la app arranca con el aviso de alcance',
      (WidgetTester tester) async {
    await tester.pumpWidget(const AlmaApp());

    expect(find.textContaining('no reemplaza la consulta'), findsOneWidget);
    expect(find.text('Paso 1 de 2'), findsOneWidget);
    expect(find.text('Entendí, seguir'), findsOneWidget);
  });

  testWidgets('los dos avisos llevan a la pantalla de inicio',
      (WidgetTester tester) async {
    await tester.pumpWidget(const AlmaApp());

    await tester.tap(find.text('Entendí, seguir'));
    await tester.pumpAndSettle();
    expect(find.text('Paso 2 de 2'), findsOneWidget);
    expect(find.textContaining('No graba video'), findsOneWidget);

    await tester.tap(find.text('Permitir y seguir'));
    await tester.pumpAndSettle();
    expect(find.text('Escanear\nmedicamento'), findsOneWidget);
    expect(find.text('Mi cuenta'), findsOneWidget);
    expect(find.text('Mi historial'), findsOneWidget);
  });

  testWidgets('sin cuenta, mi cuenta abre el dialogo que invita a crearla',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: PantallaInicio()));

    await tester.tap(find.text('Mi cuenta'));
    await tester.pumpAndSettle();

    expect(find.text('Todavía no\ntenés cuenta'), findsOneWidget);
    expect(find.text('Crear una cuenta'), findsOneWidget);
    expect(find.text('Seguir sin cuenta'), findsOneWidget);
  });

  testWidgets('sin cuenta, el historial pasa por el mismo dialogo',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: PantallaInicio()));

    await tester.tap(find.text('Mi historial'));
    await tester.pumpAndSettle();

    expect(find.text('Todavía no\ntenés cuenta'), findsOneWidget);
  });

  testWidgets('seguir sin cuenta cierra el dialogo y deja usar la app',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: PantallaInicio()));

    await tester.tap(find.text('Mi cuenta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Seguir sin cuenta'));
    await tester.pumpAndSettle();

    // La accion principal sigue disponible: la cuenta nunca es una barrera.
    expect(find.text('Todavía no\ntenés cuenta'), findsNothing);
    expect(find.text('Escanear\nmedicamento'), findsOneWidget);
  });
}

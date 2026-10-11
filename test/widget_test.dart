import 'package:flutter_test/flutter_test.dart';

import 'package:alma_frontend/main.dart';
import 'package:alma_frontend/pantallas/inicio.dart';
import 'package:alma_frontend/pantallas/onboarding.dart';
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

  testWidgets('sin cuenta, mi cuenta abre el dialogo con sus tres salidas',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: PantallaInicio()));

    await tester.tap(find.text('Mi cuenta'));
    await tester.pumpAndSettle();

    // Nombra lo que se toco: la cuenta, no el historial.
    expect(find.text('Tu cuenta necesita una sesión'), findsOneWidget);
    expect(find.text('El historial necesita una cuenta'), findsNothing);
    expect(find.text('Crear una cuenta'), findsOneWidget);
    expect(find.text('Ya tengo cuenta'), findsOneWidget);
    expect(find.text('Volver al inicio'), findsOneWidget);
  });

  testWidgets('el logo se oculta detras del dialogo',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: PantallaInicio()));

    Visibility encabezado() => tester.widget<Visibility>(
          find
              .ancestor(
                of: find.text('ALMA'),
                matching: find.byType(Visibility),
              )
              .first,
        );

    expect(encabezado().visible, isTrue);

    await tester.tap(find.text('Mi cuenta'));
    await tester.pumpAndSettle();
    // El logo esta hecho para el fondo claro: sobre el velo azul queda como
    // una mancha y la palabra ALMA es ilegible.
    expect(encabezado().visible, isFalse);

    await tester.tap(find.text('Volver al inicio'));
    await tester.pumpAndSettle();
    expect(encabezado().visible, isTrue);
  });

  testWidgets('desde el dialogo se llega a iniciar sesion',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: PantallaInicio()));

    await tester.tap(find.text('Mi cuenta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya tengo cuenta'));
    await tester.pumpAndSettle();

    // Sin esto la pantalla de login queda construida pero inalcanzable.
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
  });

  testWidgets('sin cuenta, el historial pasa por el mismo dialogo',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: PantallaInicio()));

    await tester.tap(find.text('Mi historial'));
    await tester.pumpAndSettle();

    expect(find.text('El historial necesita una cuenta'), findsOneWidget);
  });

  // El rediseno trae medidas fijas sacadas del prototipo (360x760). En un
  // equipo mas bajo, o con la letra del sistema agrandada, esas medidas
  // desbordan y cortan texto. Paso una vez con Inicio y con el onboarding.
  group('las pantallas entran en un equipo chico', () {
    Future<void> abrir(WidgetTester tester, Widget pantalla) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: pantalla));
      await tester.pumpAndSettle();
    }

    testWidgets('el onboarding', (tester) async {
      // Un desborde de layout hace fallar la prueba por si solo.
      await abrir(tester, const PantallaOnboarding());
      expect(find.text('Entendí, seguir'), findsOneWidget);

      await tester.tap(find.text('Entendí, seguir'));
      await tester.pumpAndSettle();
      expect(find.text('Permitir y seguir'), findsOneWidget);
    });

    testWidgets('inicio', (tester) async {
      await abrir(tester, const PantallaInicio());
      expect(find.text('Escanear\nmedicamento'), findsOneWidget);
      expect(find.text('Mi historial'), findsOneWidget);
    });

    testWidgets('el dialogo con sus tres opciones', (tester) async {
      await abrir(tester, const PantallaInicio());
      await tester.tap(find.text('Mi cuenta'));
      await tester.pumpAndSettle();
      expect(find.text('Ya tengo cuenta'), findsOneWidget);
      expect(find.text('Escuchar opciones'), findsOneWidget);
    });
  });

  testWidgets('volver al inicio cierra el dialogo y deja usar la app',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: PantallaInicio()));

    await tester.tap(find.text('Mi cuenta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Volver al inicio'));
    await tester.pumpAndSettle();

    // La accion principal sigue disponible: la cuenta nunca es una barrera.
    expect(find.text('Tu cuenta necesita una sesión'), findsNothing);
    expect(find.text('Escanear\nmedicamento'), findsOneWidget);
  });
}

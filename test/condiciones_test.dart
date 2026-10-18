import 'package:alma_frontend/main.dart';
import 'package:alma_frontend/pantallas/condiciones.dart';
import 'package:alma_frontend/pantallas/crear_cuenta.dart';
import 'package:alma_frontend/pantallas/onboarding.dart';
import 'package:alma_frontend/servicios/voz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Condiciones de uso a mano sin cortar el camino para escanear.
void main() {
  late VozMuda muda;
  late LectorMudo talkback;

  setUp(() {
    SharedPreferences.setMockInitialValues({'alma_onboarding_visto': true});
    muda = VozMuda();
    voz = muda;
    talkback = LectorMudo();
    lector = talkback;
  });

  testWidgets('se abren desde el inicio y vuelven', (tester) async {
    await tester.pumpWidget(const AlmaApp(mostrarAvisos: false));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Condiciones de uso'));
    await tester.tap(find.text('Condiciones de uso'));
    await tester.pumpAndSettle();
    expect(find.text('Tus fotos no se guardan'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Volver'));
    await tester.pumpAndSettle();
    expect(find.text('Escanear\nmedicamento'), findsOneWidget);
  });

  testWidgets('cada parte es un encabezado para saltar con TalkBack', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    await tester.pumpWidget(const MaterialApp(home: PantallaCondiciones()));
    await tester.pumpAndSettle();

    expect(
      tester.getSemantics(find.text('Qué es ALMA')),
      matchesSemantics(label: 'Qué es ALMA', isHeader: true),
    );
    semantica.dispose();
  });

  testWidgets('escuchar lee todas las condiciones', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: PantallaCondiciones()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Escuchar las condiciones'));
    await tester.pumpAndSettle();
    expect(muda.dicho.last, textoCondiciones);
    for (final (titulo, _) in seccionesCondiciones) {
      expect(muda.dicho.last, contains(titulo));
    }
  });

  testWidgets('con TalkBack las lee solo el lector', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(const MaterialApp(home: PantallaCondiciones()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Escuchar las condiciones'));
    await tester.pumpAndSettle();
    expect(talkback.dicho.last, textoCondiciones);
    expect(muda.dicho, isEmpty);
  });

  testWidgets('crear la cuenta avisa que acepta las condiciones', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    await tester.pumpWidget(const MaterialApp(home: PantallaCrearCuenta()));
    await tester.pumpAndSettle();

    final enlace = find.byType(EnlaceCondiciones);
    await tester.scrollUntilVisible(
      enlace,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text(textoAceptarCondiciones, findRichText: true),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        RegExp(
          'Crear cuenta con los datos.*'
          '${RegExp.escape(textoAceptarCondiciones)}',
        ),
      ),
      findsOneWidget,
    );

    await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(enlace);
    await tester.pumpAndSettle();
    expect(find.byType(PantallaCondiciones), findsOneWidget);
    semantica.dispose();
  });

  testWidgets('el primer aviso dice que seguir es aceptar las condiciones', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final semantica = tester.ensureSemantics();
    await tester.pumpWidget(const AlmaApp());
    await tester.pumpAndSettle();

    expect(muda.dicho.first, contains(textoAceptarAlSeguir));
    expect(
      find.bySemanticsLabel('Entendí, seguir. $textoAceptarAlSeguir'),
      findsOneWidget,
    );

    await tester.tap(find.byType(EnlaceCondiciones));
    await tester.pumpAndSettle();
    expect(find.byType(PantallaCondiciones), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Volver'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Entendí, seguir'));
    await tester.pumpAndSettle();
    expect(find.byType(EnlaceCondiciones), findsNothing);
    semantica.dispose();
  });
}

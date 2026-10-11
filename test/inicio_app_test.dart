import 'package:alma_frontend/main.dart';
import 'package:alma_frontend/pantallas/onboarding.dart';
import 'package:alma_frontend/servicios/voz.dart';
import 'package:flutter/material.dart';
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

  testWidgets('avanzar en los avisos corta lo que se estaba leyendo',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final muda = VozMuda();
    voz = muda;
    await tester.pumpWidget(const AlmaApp());

    await tester.tap(find.text('Entendí, seguir'));
    await tester.pumpAndSettle();
    final alSegundoAviso = muda.callado;
    expect(alSegundoAviso, greaterThanOrEqualTo(1));

    await tester.tap(find.text('Permitir y seguir'));
    await tester.pumpAndSettle();
    // Al pasar al inicio tambien se corta: no sigue leyendo el aviso anterior.
    expect(muda.callado, greaterThan(alSegundoAviso));
  });

  testWidgets('los avisos se pueden volver a ver y vuelven al inicio',
      (tester) async {
    SharedPreferences.setMockInitialValues({'alma_onboarding_visto': true});
    voz = VozMuda();
    await tester.pumpWidget(const AlmaApp(mostrarAvisos: false));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ver los avisos de nuevo'));
    await tester.pumpAndSettle();
    expect(find.text('Entendí, seguir'), findsOneWidget);

    await tester.tap(find.text('Entendí, seguir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Permitir y seguir'));
    await tester.pumpAndSettle();
    expect(find.text('Escanear\nmedicamento'), findsOneWidget);
    expect(find.text('Ver los avisos de nuevo'), findsOneWidget);
  });

  testWidgets('salir de una pantalla corta la voz, salvo lo que se dice al salir',
      (tester) async {
    final muda = VozMuda();
    voz = muda;
    final navegador = GlobalKey<NavigatorState>();
    await tester.pumpWidget(MaterialApp(
      navigatorKey: navegador,
      navigatorObservers: [CortarVozAlNavegar()],
      home: const SizedBox(),
    ));
    navegador.currentState!.push(MaterialPageRoute<void>(
      builder: (contexto) => Builder(builder: (contexto) {
        return TextButton(
          onPressed: () {
            anunciar(contexto, 'Cerraste la sesión.');
            Navigator.of(contexto).pop();
          },
          child: const Text('salir avisando'),
        );
      }),
    ));
    await tester.pumpAndSettle();

    // Volver atras sin decir nada corta lo que estaba sonando.
    olvidarUltimaFrase();
    final antes = muda.callado;
    navegador.currentState!.pop();
    await tester.pumpAndSettle();
    expect(muda.callado, antes + 1);

    // Un aviso dicho justo al salir no se corta.
    navegador.currentState!.push(MaterialPageRoute<void>(
      builder: (contexto) => TextButton(
        onPressed: () {
          anunciar(contexto, 'Cerraste la sesión.');
          Navigator.of(contexto).pop();
        },
        child: const Text('salir avisando'),
      ),
    ));
    await tester.pumpAndSettle();
    final alSalir = muda.callado;
    await tester.tap(find.text('salir avisando'));
    await tester.pumpAndSettle();
    expect(muda.callado, alSalir);
    expect(muda.dicho.last, 'Cerraste la sesión.');
  });
}

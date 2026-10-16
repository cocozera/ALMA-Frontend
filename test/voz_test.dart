import 'package:alma_frontend/modelos/identificacion.dart';
import 'package:alma_frontend/pantallas/crear_cuenta.dart';
import 'package:alma_frontend/pantallas/login.dart';
import 'package:alma_frontend/pantallas/resultado.dart';
import 'package:alma_frontend/servicios/voz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Voz de la app junto con el lector de pantalla.
void main() {
  late VozMuda dicha;
  late LectorMudo talkback;

  setUp(() {
    dicha = VozMuda();
    voz = dicha;
    talkback = LectorMudo();
    lector = talkback;
  });

  Identificacion identificacion() => Identificacion(
    confiable: true,
    nivel: NivelLectura.completo,
    mensaje: 'Marca Ibuprofeno, dosis 600 miligramos.',
    marca: Campo(
      valor: 'Ibuprofeno',
      confianza: 1,
      textoOcr: '',
      verificado: true,
    ),
    droga: null,
    dosis: null,
    alertas: const [],
    advertencias: const [],
  );

  /// Abre el resultado con o sin lector de pantalla activo.
  Future<void> abrirResultado(
    WidgetTester tester, {
    required bool conLector,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (contexto) => MediaQuery(
            data: MediaQuery.of(
              contexto,
            ).copyWith(accessibleNavigation: conLector),
            child: PantallaResultado(identificacion: identificacion()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('sin lector de pantalla, el resultado se lee solo al abrirse', (
    tester,
  ) async {
    await abrirResultado(tester, conLector: false);

    expect(dicha.dicho, ['Marca Ibuprofeno, dosis 600 miligramos.']);
  });

  testWidgets('con TalkBack, el resultado entero lo dice TalkBack al abrir', (
    tester,
  ) async {
    await abrirResultado(tester, conLector: true);

    expect(dicha.dicho, isEmpty);
    expect(talkback.dicho, ['Marca Ibuprofeno, dosis 600 miligramos.']);
  });

  testWidgets('con TalkBack, "Escuchar otra vez" lo dice TalkBack, sin otra voz',
      (tester) async {
    await abrirResultado(tester, conLector: true);
    talkback.dicho.clear();

    await tester.tap(find.text('Escuchar otra vez'));
    await tester.pump();

    expect(dicha.dicho, isEmpty);
    expect(talkback.dicho, ['Marca Ibuprofeno, dosis 600 miligramos.']);
  });

  testWidgets('sin TalkBack nada va al lector', (tester) async {
    await abrirResultado(tester, conLector: false);
    await tester.tap(find.text('Escuchar otra vez'));
    await tester.pump();

    expect(talkback.dicho, isEmpty);
    expect(dicha.dicho.length, 2);
  });

  testWidgets('con TalkBack, los botones Escuchar de los formularios van a '
      'TalkBack y la presentación automática no se repite', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (contexto) => MediaQuery(
          data: MediaQuery.of(contexto).copyWith(accessibleNavigation: true),
          child: const PantallaLogin(),
        ),
      ),
    ));
    await tester.pump();
    expect(talkback.dicho, isEmpty);

    await tester.tap(find.text('Escuchar el formulario'));
    await tester.pump();

    expect(dicha.dicho, isEmpty);
    expect(talkback.dicho.single, startsWith('Iniciar sesión. Dos campos'));
  });

  testWidgets('iniciar sesión y crear cuenta se presentan al abrirse',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: PantallaLogin()));
    await tester.pump();
    expect(dicha.dicho.single, startsWith('Iniciar sesión. Completá'));

    await tester.pumpWidget(const MaterialApp(home: PantallaCrearCuenta()));
    await tester.pump();
    expect(dicha.dicho.last, startsWith('Crear cuenta. Completá'));
  });
}

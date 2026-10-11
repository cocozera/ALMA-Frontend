import 'package:alma_frontend/modelos/identificacion.dart';
import 'package:alma_frontend/pantallas/crear_cuenta.dart';
import 'package:alma_frontend/pantallas/login.dart';
import 'package:alma_frontend/pantallas/resultado.dart';
import 'package:alma_frontend/servicios/voz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Cubre la regla de convivencia entre la voz propia de ALMA y el lector de
/// pantalla: lo que la app decide decir sola se calla si hay lector, y lo que
/// la persona pide con "Escuchar" se dice siempre.
void main() {
  late VozMuda dicha;

  setUp(() {
    reiniciarAvisoLegal();
    dicha = VozMuda();
    voz = dicha;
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

  /// Abre el resultado con o sin lector de pantalla activo. El `MediaQuery` va
  /// adentro del `MaterialApp` porque el de afuera lo pisa el de la app.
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

    // El primer resultado de la apertura suma la salvedad legal.
    expect(dicha.dicho, ['Marca Ibuprofeno, dosis 600 miligramos. $avisoLegal']);
  });

  testWidgets('la salvedad legal suena una sola vez por apertura', (
    tester,
  ) async {
    await abrirResultado(tester, conLector: false);
    dicha.dicho.clear();
    // Otra pantalla de resultado, como en el segundo escaneo.
    await tester.pumpWidget(const SizedBox());
    await abrirResultado(tester, conLector: false);

    expect(dicha.dicho, ['Marca Ibuprofeno, dosis 600 miligramos.']);
    expect(find.textContaining('no reemplaza la consulta'), findsOneWidget);
  });

  testWidgets('con lector de pantalla, la app no se encima al abrir', (
    tester,
  ) async {
    await abrirResultado(tester, conLector: true);

    expect(dicha.dicho, isEmpty);
  });

  testWidgets('"Escuchar otra vez" habla igual con el lector prendido', (
    tester,
  ) async {
    await abrirResultado(tester, conLector: true);

    await tester.tap(find.text('Escuchar otra vez'));
    await tester.pump();

    expect(dicha.dicho, ['Marca Ibuprofeno, dosis 600 miligramos.']);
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

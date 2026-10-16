import 'package:alma_frontend/main.dart';
import 'package:alma_frontend/modelos/identificacion.dart';
import 'package:alma_frontend/pantallas/crear_cuenta.dart';
import 'package:alma_frontend/pantallas/login.dart';
import 'package:alma_frontend/pantallas/olvide_contrasena.dart';
import 'package:alma_frontend/pantallas/resultado.dart';
import 'package:alma_frontend/servicios/estado_servicio.dart';
import 'package:alma_frontend/servicios/voz.dart';
import 'package:alma_frontend/widgets/fuera_de_servicio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Reglas de accesibilidad de Flutter sobre las pantallas principales.
Future<void> cumpleGuias(WidgetTester tester) async {
  final manejador = tester.ensureSemantics();
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
  manejador.dispose();
}

void main() {
  setUp(() {
    voz = VozMuda();
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> abrir(WidgetTester tester, Widget pantalla) async {
    await tester.pumpWidget(MaterialApp(home: pantalla));
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('avisos del primer ingreso', (tester) async {
    await tester.pumpWidget(const AlmaApp());
    await tester.pumpAndSettle();
    await cumpleGuias(tester);
  });

  testWidgets('inicio', (tester) async {
    await tester.pumpWidget(const AlmaApp(mostrarAvisos: false));
    await tester.pumpAndSettle();
    await cumpleGuias(tester);
  });

  testWidgets('iniciar sesión', (tester) async {
    await abrir(tester, const PantallaLogin());
    await cumpleGuias(tester);
  });

  testWidgets('crear cuenta', (tester) async {
    await abrir(tester, const PantallaCrearCuenta());
    await cumpleGuias(tester);
  });

  testWidgets('olvidé mi contraseña', (tester) async {
    await abrir(tester, const PantallaOlvideContrasena());
    await cumpleGuias(tester);
  });

  testWidgets('resultado', (tester) async {
    await abrir(
      tester,
      PantallaResultado(
        identificacion: Identificacion(
          confiable: true,
          nivel: NivelLectura.completo,
          mensaje: 'Es IBUPIRAC, ibuprofeno 600 miligramos.',
          marca: const Campo(
              valor: 'IBUPIRAC', confianza: 1, textoOcr: '', verificado: true),
          droga: const Campo(
              valor: 'ibuprofeno', confianza: 1, textoOcr: '', verificado: true),
          dosis: const Campo(
              valor: '600 mg', confianza: 1, textoOcr: '', verificado: true),
          alertas: const [],
          advertencias: const [],
          escaneoId: 3,
        ),
      ),
    );
    await cumpleGuias(tester);
  });

  testWidgets('fuera de servicio', (tester) async {
    await abrir(tester, const FueraDeServicio());
    await cumpleGuias(tester);
  });

  testWidgets('con el servicio caido, TalkBack no llega a lo de abajo',
      (tester) async {
    final manejador = tester.ensureSemantics();
    var responde = false;
    final estado = EstadoServicio(
      comprobar: () async => responde,
      intervalo: const Duration(hours: 1),
    );
    await tester.pumpWidget(AlmaApp(estado: estado));
    await tester.pump();
    expect(find.semantics.byLabel(RegExp('Entendí, seguir')), findsOneWidget);

    await estado.verificar();
    await tester.pump();
    await tester.pump();
    expect(find.semantics.byLabel(RegExp('Entendí, seguir')), findsNothing);
    expect(find.semantics.byLabel(RegExp('fuera de servicio')), findsOneWidget);

    responde = true;
    await estado.verificar();
    await tester.pump();
    expect(find.semantics.byLabel(RegExp('Entendí, seguir')), findsOneWidget);
    estado.dispose();
    manejador.dispose();
  });

  testWidgets('el aviso nuevo del onboarding le llega a TalkBack',
      (tester) async {
    final manejador = tester.ensureSemantics();
    await tester.pumpWidget(const AlmaApp());
    await tester.pumpAndSettle();
    final primero = tester.getSemantics(find.bySemanticsLabel(RegExp('Paso 1 de 2')));
    expect(primero.flagsCollection.isLiveRegion, isTrue);

    await tester.tap(find.text('Entendí, seguir'));
    await tester.pumpAndSettle();
    final segundo = tester.getSemantics(find.bySemanticsLabel(RegExp('Paso 2 de 2')));
    expect(segundo.flagsCollection.isLiveRegion, isTrue);
    expect(segundo.label, contains('No graba video'));
    manejador.dispose();
  });
}

import 'package:alma_frontend/pantallas/captura.dart';
import 'package:alma_frontend/servicios/voz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    voz = VozMuda();
    reiniciarGuiaCamara();
  });

  test('la guía completa la primera vez, después solo "Cámara lista"', () {
    expect(textoAperturaCamara(primeraVez: true),
        contains('Apuntá al frente de la caja'));
    expect(textoAperturaCamara(primeraVez: true), contains('Sacar la foto'));
    expect(textoAperturaCamara(primeraVez: false), 'Cámara lista.');
  });

  test('con encuadre automático la apertura dice que la foto sale sola', () {
    final texto = textoAperturaCamara(primeraVez: true, automatico: true);
    expect(texto, contains('se saca sola'));
    expect(texto, isNot(contains('Sacar la foto')));
    expect(textoAperturaCamara(primeraVez: false, automatico: true),
        'Cámara lista.');
  });

  test('el zoom se dice en palabras', () {
    expect(textoZoom(1), 'Sin zoom');
    expect(textoZoom(1.5), 'Zoom de 1,5 veces');
    expect(textoZoom(2, minimo: 2), 'Sin zoom');
  });

  testWidgets('la pantalla cumple las guías de accesibilidad', (tester) async {
    final manejador = tester.ensureSemantics();
    await tester.pumpWidget(const MaterialApp(home: PantallaCaptura()));
    await tester.pump(const Duration(milliseconds: 100));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    manejador.dispose();
  });

  testWidgets('el visor ya no saca la foto y explica sus gestos a TalkBack',
      (tester) async {
    final manejador = tester.ensureSemantics();
    await tester.pumpWidget(const MaterialApp(home: PantallaCaptura()));
    await tester.pump(const Duration(milliseconds: 100));

    final visor = find.semantics.byLabel(RegExp('Visor de la cámara'));
    expect(visor, findsOne);
    final nodo = visor.evaluate().single;
    expect(nodo.label, contains('enfocar'));
    expect(nodo.label, contains('acercar o alejar'));
    // La foto se saca solo con el botón: el visor no se presenta como tal.
    expect(nodo.label, isNot(startsWith('Sacar la foto')));
    expect(find.semantics.byLabel(RegExp('^Sacar la foto')), findsOne);
    // Sin cámara (como en las pruebas) la linterna no se ofrece.
    expect(find.semantics.byLabel(RegExp('^Linterna')), findsNothing);
    manejador.dispose();
  });

  for (final tam in const [Size(800, 600), Size(360, 640), Size(320, 568)]) {
    testWidgets('entra sin cortarse en ${tam.width.toInt()} x ${tam.height.toInt()}',
        (tester) async {
      tester.view.physicalSize = tam;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: PantallaCaptura()));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      expect(find.text('Sacar la foto'), findsOneWidget);
    });
  }
}

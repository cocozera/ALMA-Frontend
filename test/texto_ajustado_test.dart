import 'package:alma_frontend/diseno/tema.dart';
import 'package:alma_frontend/widgets/texto_ajustado.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Los nombres largos no se parten al medio de una palabra.
void main() {
  setUpAll(() async {
    final lexend = FontLoader('Lexend');
    for (final peso in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      lexend.addFont(rootBundle.load('assets/fuentes/Lexend-$peso.ttf'));
    }
    await lexend.load();
  });

  Future<Text> dibujar(WidgetTester tester, String texto, TextStyle estilo,
      {double ancho = 260, double escala = 1}) async {
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(escala)),
        child: Center(
          child: SizedBox(width: ancho, child: TextoAjustado(texto, estilo: estilo)),
        ),
      ),
    ));
    return tester.widget<Text>(find.text(texto));
  }

  int renglones(WidgetTester tester, String texto, TextStyle estilo) {
    final alto = tester.getSize(find.text(texto)).height;
    final linea = estilo.fontSize! * 1.25;
    return (alto / linea).round();
  }

  testWidgets('una palabra que no entra se achica y queda en un renglón',
      (tester) async {
    final texto =
        await dibujar(tester, 'MICROSONA', EstilosAlma.valorGrande, ancho: 180);
    expect(texto.style!.fontSize, lessThan(EstilosAlma.valorGrande.fontSize!));
    expect(renglones(tester, 'MICROSONA', texto.style!), 1);
  });

  testWidgets('si entra, no se toca', (tester) async {
    final texto = await dibujar(tester, '1%', EstilosAlma.valorGrande);
    expect(texto.style!.fontSize, EstilosAlma.valorGrande.fontSize);
  });

  testWidgets('varias palabras se parten entre palabras, sin achicar',
      (tester) async {
    final texto = await dibujar(
        tester, 'dexketoprofeno trometamina', EstilosAlma.valorMedio);
    expect(texto.style!.fontSize, EstilosAlma.valorMedio.fontSize);
    expect(renglones(tester, 'dexketoprofeno trometamina', texto.style!), 2);
  });

  testWidgets('con letra grande del teléfono también entra', (tester) async {
    final texto = await dibujar(tester, 'MICROSONA', EstilosAlma.valorGrande,
        escala: 1.5);
    final alto = tester.getSize(find.text('MICROSONA')).height;
    expect(alto, lessThan(texto.style!.fontSize! * 1.5 * 1.6));
  });
}

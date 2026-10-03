import 'package:alma_frontend/servicios/voz.dart';
import 'package:flutter_test/flutter_test.dart';

/// Los mismos casos que `TestDosisHablada` del backend: la app y el backend
/// tienen que decir una dosis de la misma manera.
void main() {
  test('expande la unidad', () {
    expect(dosisHablada('500 mg'), '500 miligramos');
    expect(dosisHablada('1 g'), '1 gramo');
    expect(dosisHablada('2%'), '2 por ciento');
    expect(dosisHablada('25.000 UI'), '25.000 unidades internacionales');
    expect(dosisHablada('5 mg/ml'), '5 miligramos por mililitro');
    expect(dosisHablada('2 g/100 ml'), '2 gramos por 100 mililitros');
  });

  test('nunca altera el numero', () {
    // La verbalizacion solo puede tocar la unidad.
    for (final dosis in ['500 mg', '0,5 mg', '25.000 UI', '2 g/100 ml']) {
      final numero = dosis.split(' ').first;
      expect(dosisHablada(dosis), startsWith('$numero '), reason: dosis);
    }
  });

  test('una dosis combinada se dice sin la barra', () {
    expect(dosisHablada('160/4.5 mcg'), '160 y 4.5 microgramos');
    expect(dosisHablada('50/4 mg'), '50 y 4 miligramos');
    expect(dosisHablada('100/40/10 mg'), '100, 40 y 10 miligramos');
  });

  test('una forma desconocida queda intacta', () {
    expect(dosisHablada('3 comp'), '3 comp');
  });
}

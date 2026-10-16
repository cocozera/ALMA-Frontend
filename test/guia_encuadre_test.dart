import 'dart:ui';

import 'package:alma_frontend/servicios/guia_encuadre.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const imagen = Size(1000, 1000);
  (Rect, String) bloque(double l, double t, double r, double b,
          [String texto = 'IBUPIRAC 600 mg']) =>
      (Rect.fromLTRB(l, t, r, b), texto);

  group('evaluar el encuadre', () {
    test('sin texto, o solo unas letras sueltas', () {
      expect(evaluarEncuadre([], imagen), Encuadre.sinTexto);
      expect(evaluarEncuadre([bloque(400, 400, 600, 600, 'a b')], imagen),
          Encuadre.sinTexto);
    });

    test('texto chico en el cuadro: está lejos', () {
      expect(evaluarEncuadre([bloque(450, 450, 550, 520)], imagen),
          Encuadre.lejos);
    });

    test('texto que se corta en dos bordes: está demasiado cerca', () {
      expect(evaluarEncuadre([bloque(0, 0, 700, 600)], imagen),
          Encuadre.cerca);
    });

    test('texto que ocupa casi todo: está demasiado cerca', () {
      expect(evaluarEncuadre([bloque(50, 50, 950, 950)], imagen),
          Encuadre.cerca);
    });

    test('texto suficiente y centrado: bien', () {
      expect(
          evaluarEncuadre(
              [bloque(200, 300, 800, 450), bloque(250, 500, 700, 650)], imagen),
          Encuadre.bien);
    });
  });

  group('caja girada', () {
    final centrado = [bloque(200, 300, 800, 450), bloque(250, 500, 700, 650)];

    test('derecha o apenas inclinada sigue bien', () {
      expect(evaluarEncuadre(centrado, imagen, angulos: [0, 3, -8]),
          Encuadre.bien);
      expect(evaluarEncuadre(centrado, imagen, angulos: [30, 25]),
          Encuadre.bien);
    });

    test('de costado, para cualquier lado', () {
      expect(evaluarEncuadre(centrado, imagen, angulos: [90, 88, 92]),
          Encuadre.costado);
      expect(evaluarEncuadre(centrado, imagen, angulos: [-90, -85]),
          Encuadre.costado);
    });

    test('al revés', () {
      expect(evaluarEncuadre(centrado, imagen, angulos: [180, 178, -179]),
          Encuadre.alReves);
    });

    test('manda la mayoría de las líneas', () {
      expect(evaluarEncuadre(centrado, imagen, angulos: [0, 0, 90]),
          Encuadre.bien);
    });

    test('girada no saca la foto y pide girarla', () {
      final guia = GuiaEncuadre();
      for (var i = 0; i < 5; i++) {
        expect(guia.mirar(Encuadre.costado).sacarFoto, isFalse);
      }
      expect(GuiaEncuadre().mirar(Encuadre.costado).decir, fraseCostado);
      expect(GuiaEncuadre().mirar(Encuadre.alReves).decir, fraseAlReves);
    });
  });

  group('la guía en el tiempo', () {
    late DateTime ahora;
    late GuiaEncuadre guia;
    void pasar(int ms) => ahora = ahora.add(Duration(milliseconds: ms));

    setUp(() {
      ahora = DateTime(2026, 10, 13, 12);
      guia = GuiaEncuadre(reloj: () => ahora);
    });

    test('no avisa "no veo la caja" antes de 3 segundos', () {
      expect(guia.mirar(Encuadre.sinTexto).decir, isNull);
      pasar(3100);
      expect(guia.mirar(Encuadre.sinTexto).decir, fraseSinTexto);
    });

    test('vibra una vez cuando aparece texto', () {
      expect(guia.mirar(Encuadre.sinTexto).vibrar, 0);
      pasar(300);
      expect(guia.mirar(Encuadre.lejos).vibrar, 1);
      pasar(300);
      expect(guia.mirar(Encuadre.lejos).vibrar, 0);
    });

    test('no repite indicaciones antes de 4 segundos', () {
      expect(guia.mirar(Encuadre.lejos).decir, fraseLejos);
      pasar(1000);
      expect(guia.mirar(Encuadre.cerca).decir, isNull);
      pasar(3100);
      expect(guia.mirar(Encuadre.cerca).decir, fraseCerca);
    });

    test('bien y quieto: doble vibración, avisa y saca la foto una sola vez',
        () {
      guia.mirar(Encuadre.bien);
      pasar(330);
      guia.mirar(Encuadre.bien);
      pasar(330);
      final foto = guia.mirar(Encuadre.bien);
      expect(foto.sacarFoto, isTrue);
      expect(foto.vibrar, 2);
      expect(foto.decir, fraseBien);
      pasar(330);
      expect(guia.mirar(Encuadre.bien).sacarFoto, isFalse);
    });

    test('si se mueve antes de quedar quieto, no saca la foto', () {
      guia.mirar(Encuadre.bien);
      guia.mirar(Encuadre.bien);
      guia.mirar(Encuadre.lejos);
      expect(guia.mirar(Encuadre.bien).sacarFoto, isFalse);
    });

    test('no pisa la voz del zoom o la linterna', () {
      guia.callarPor(const Duration(seconds: 3));
      expect(guia.mirar(Encuadre.lejos).decir, isNull);
      pasar(3100);
      expect(guia.mirar(Encuadre.lejos).decir, fraseLejos);
    });

    test('después de la foto vuelve a empezar', () {
      for (var i = 0; i < GuiaEncuadre.cuadrosQuietos; i++) {
        guia.mirar(Encuadre.bien);
      }
      guia.reiniciar();
      for (var i = 0; i < GuiaEncuadre.cuadrosQuietos - 1; i++) {
        expect(guia.mirar(Encuadre.bien).sacarFoto, isFalse);
      }
      expect(guia.mirar(Encuadre.bien).sacarFoto, isTrue);
    });
  });
}

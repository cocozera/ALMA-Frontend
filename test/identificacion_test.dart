import 'dart:convert';

import 'package:alma_frontend/modelos/identificacion.dart';
import 'package:alma_frontend/servicios/voz.dart';
import 'package:flutter_test/flutter_test.dart';

/// Los JSON de estos casos son respuestas reales del backend documentadas en
/// la guia de la API: sirven de contrato verificable entre los dos repos.
void main() {
  Identificacion desde(String json) =>
      Identificacion.desdeJson(jsonDecode(json) as Map<String, dynamic>);

  test('completo y confirmado', () {
    final id = desde('''
    {
      "confiable": true,
      "nivel": "completo",
      "mensaje": "Es ENANTYUM, dexketoprofeno trometamina 25 miligramos.",
      "marca": {"valor": "ENANTYUM", "confianza": 0.856, "verificado": true},
      "droga": {"valor": "dexketoprofeno trometamina", "confianza": 0.685,
                "verificado": true},
      "dosis": {"valor": "25 mg", "confianza": 1.0, "verificado": true},
      "alertas": [], "advertencias": [], "confianza_ocr": 84.2
    }''');

    expect(id.nivel, NivelLectura.completo);
    expect(id.confiable, isTrue);
    expect(id.hayDatos, isTrue);
    expect(id.dosis!.verificado, isTrue);
    expect(textoDeResultado(id), contains('25 miligramos'));
  });

  test('completo pero sin confirmar la dosis', () {
    final id = desde('''
    {
      "confiable": false,
      "nivel": "completo",
      "mensaje": "Es TAFIROL FORTE, paracetamol 650 miligramos. No pude confirmar la dosis en el registro oficial.",
      "marca": {"valor": "TAFIROL FORTE", "verificado": true},
      "droga": {"valor": "paracetamol", "verificado": true},
      "dosis": {"valor": "650 mg", "verificado": false},
      "alertas": [],
      "advertencias": ["La dosis leída no figura en el registro oficial para este medicamento: se informa sin poder confirmarla"]
    }''');

    // El dato se comunica igual: la salvedad no lo reemplaza.
    expect(id.dosis!.valor, '650 mg');
    expect(id.dosis!.verificado, isFalse);
    expect(id.alertas, isEmpty);
    expect(id.advertencias, hasLength(1));
    expect(textoDeResultado(id), contains('No pude confirmar la dosis'));
    // En el historial la salvedad sigue viajando pegada al dato.
    expect(textoDeHistorial(id), contains('sin poder confirmarla'));
  });

  test('parcial: falta la marca y no se muestra su texto_ocr', () {
    final id = desde('''
    {
      "confiable": false,
      "nivel": "parcial",
      "mensaje": "Es mupirocina 2 por ciento. No pude leer la marca. Probá otra foto más cerca.",
      "marca": {"valor": null, "confianza": 0.0, "texto_ocr": "Dr."},
      "droga": {"valor": "mupirocina", "verificado": true},
      "dosis": {"valor": "2%", "verificado": true},
      "alertas": ["No se pudo leer la marca con claridad, volvé a intentar"]
    }''');

    expect(id.nivel, NivelLectura.parcial);
    expect(id.marca!.valor, isNull);
    expect(id.hayDatos, isTrue);
    // El pedido de repetir la foto no tiene sentido sobre un escaneo guardado.
    expect(textoDeHistorial(id), isNot(contains('otra foto')));
    expect(textoDeHistorial(id), isNot(contains('Dr.')));
  });

  test('insuficiente: no hay dato para comunicar', () {
    final id = desde('''
    {
      "confiable": false,
      "nivel": "insuficiente",
      "mensaje": "No pude leer el envase. Probá de nuevo enfocando el frente de la caja.",
      "marca": null, "droga": null, "dosis": null,
      "alertas": ["No se encontró marca en el texto"],
      "confianza_ocr": 12.0
    }''');

    expect(id.nivel, NivelLectura.insuficiente);
    expect(id.hayDatos, isFalse);
    expect(textoDeResultado(id), contains('No pude leer el envase'));
  });

  test('respuesta del backend anterior: sin nivel, mensaje ni advertencias', () {
    final id = desde('''
    {
      "confiable": true,
      "marca": {"valor": "IBUPIRAC", "confianza": 0.9, "texto_ocr": "IBUPIRAC"},
      "droga": {"valor": "ibuprofeno", "confianza": 0.82, "texto_ocr": "ibuprofeno"},
      "dosis": {"valor": "600 mg", "confianza": 0.71, "texto_ocr": "600 mg"},
      "alertas": [], "confianza_ocr": 79.0
    }''');

    // Sin `verificado` no se inventa una salvedad, y el texto se arma local.
    expect(id.dosis!.verificado, isTrue);
    expect(id.nivel, NivelLectura.parcial);
    expect(textoDeResultado(id), 'Marca IBUPIRAC, droga ibuprofeno, dosis 600 mg.');
  });
}

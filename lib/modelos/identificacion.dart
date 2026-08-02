/// Modelos del resultado de identificacion de un medicamento.
///
/// Reflejan el contrato de la respuesta del backend (POST /identificar): cada
/// campo trae el valor a comunicar, su confianza y el texto crudo que leyo el
/// OCR. Se usan tanto para los datos simulados de la maqueta como, mas adelante,
/// para la respuesta real de la API.
library;

/// Un campo identificado (marca, droga o dosis).
class Campo {
  const Campo({
    required this.valor,
    required this.confianza,
    required this.textoOcr,
  });

  /// Texto a comunicar. Es `null` cuando el backend no lo leyo con confianza.
  final String? valor;

  /// Confianza del campo, entre 0 y 1.
  final double confianza;

  /// Texto crudo que leyo el OCR, para trazabilidad.
  final String textoOcr;

  factory Campo.desdeJson(Map<String, dynamic> json) {
    return Campo(
      valor: json['valor'] as String?,
      confianza: (json['confianza'] as num).toDouble(),
      textoOcr: json['texto_ocr'] as String? ?? '',
    );
  }
}

/// Resultado completo de una identificacion.
class Identificacion {
  const Identificacion({
    required this.confiable,
    required this.marca,
    required this.droga,
    required this.dosis,
    required this.alertas,
    this.textoOcr = '',
    this.confianzaOcr = 0,
  });

  /// `false` si hubo alguna alerta de relectura.
  final bool confiable;

  final Campo? marca;
  final Campo? droga;
  final Campo? dosis;

  /// Mensajes de relectura para el usuario ("volve a intentar").
  final List<String> alertas;

  /// Texto crudo completo que leyo el OCR (trazabilidad / diagnostico).
  final String textoOcr;

  /// Calidad de lectura de Tesseract, 0 a 100.
  final double confianzaOcr;

  factory Identificacion.desdeJson(Map<String, dynamic> json) {
    Campo? campo(String clave) {
      final valor = json[clave];
      return valor == null ? null : Campo.desdeJson(valor as Map<String, dynamic>);
    }

    return Identificacion(
      confiable: json['confiable'] as bool,
      marca: campo('marca'),
      droga: campo('droga'),
      dosis: campo('dosis'),
      alertas: (json['alertas'] as List<dynamic>).cast<String>(),
      textoOcr: json['texto_ocr'] as String? ?? '',
      confianzaOcr: (json['confianza_ocr'] as num?)?.toDouble() ?? 0,
    );
  }
}

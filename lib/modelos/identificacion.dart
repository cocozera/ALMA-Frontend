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
}

/// Resultado completo de una identificacion.
class Identificacion {
  const Identificacion({
    required this.confiable,
    required this.marca,
    required this.droga,
    required this.dosis,
    required this.alertas,
  });

  /// `false` si hubo alguna alerta de relectura.
  final bool confiable;

  final Campo? marca;
  final Campo? droga;
  final Campo? dosis;

  /// Mensajes de relectura para el usuario ("volve a intentar").
  final List<String> alertas;
}

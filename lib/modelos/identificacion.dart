/// Respuesta de POST /identificar: nivel de lectura, mensaje hablado y campos.
library;

/// Cuanto se pudo leer del envase. Es independiente de la confiabilidad.
enum NivelLectura {
  /// Se leyeron los tres datos.
  completo,

  /// Falta alguno, pero lo que se leyo sirve. Es el caso mas frecuente.
  parcial,

  /// No se pudo leer nada utilizable.
  insuficiente;

  /// Un nivel desconocido se trata como parcial: se muestra lo que haya.
  static NivelLectura desde(String? texto) => NivelLectura.values.firstWhere(
        (nivel) => nivel.name == texto,
        orElse: () => NivelLectura.parcial,
      );
}

/// Un campo identificado (marca, droga o dosis).
class Campo {
  const Campo({
    required this.valor,
    required this.confianza,
    required this.textoOcr,
    required this.verificado,
  });

  /// Texto a comunicar. Es `null` cuando el backend no lo leyo con confianza.
  final String? valor;

  /// Confianza del campo, entre 0 y 1.
  final double confianza;

  /// Texto crudo que leyo el OCR. Solo diagnostico: nunca se le muestra.
  final String textoOcr;

  /// `false` si el dato se leyo bien pero no figura en el registro oficial.
  final bool verificado;

  factory Campo.desdeJson(Map<String, dynamic> json) {
    return Campo(
      valor: json['valor'] as String?,
      confianza: (json['confianza'] as num?)?.toDouble() ?? 0,
      textoOcr: json['texto_ocr'] as String? ?? '',
      // Marca y droga vienen siempre verificadas; solo la dosis puede no estarlo.
      verificado: json['verificado'] as bool? ?? true,
    );
  }
}

/// Resultado completo de una identificacion.
class Identificacion {
  const Identificacion({
    required this.confiable,
    required this.nivel,
    required this.mensaje,
    required this.marca,
    required this.droga,
    required this.dosis,
    required this.alertas,
    required this.advertencias,
    this.textoOcr = '',
    this.confianzaOcr = 0,
  });

  /// `false` si hubo alguna alerta o advertencia.
  final bool confiable;

  /// Cuanto se llego a leer del envase.
  final NivelLectura nivel;

  /// Texto listo para verbalizar, ya con las salvedades y las unidades
  /// expandidas. Lo arma el backend para que la salvedad viaje con el dato.
  final String mensaje;

  final Campo? marca;
  final Campo? droga;
  final Campo? dosis;

  /// Falta un dato: la accion que corresponde es sacar otra foto.
  final List<String> alertas;

  /// El dato esta pero sin confirmar: se comunica con la salvedad, sin repetir.
  final List<String> advertencias;

  /// Texto crudo completo que leyo el OCR (trazabilidad / diagnostico).
  final String textoOcr;

  /// Calidad de lectura del OCR, 0 a 100.
  final double confianzaOcr;

  /// Hay al menos un dato comunicable. Un campo sin valor no cuenta.
  bool get hayDatos =>
      marca?.valor != null || droga?.valor != null || dosis?.valor != null;

  factory Identificacion.desdeJson(Map<String, dynamic> json) {
    Campo? campo(String clave) {
      final valor = json[clave];
      return valor == null
          ? null
          : Campo.desdeJson(valor as Map<String, dynamic>);
    }

    List<String> textos(String clave) =>
        (json[clave] as List<dynamic>? ?? const []).cast<String>();

    return Identificacion(
      // Ante un campo ausente se asume lo conservador: no confiable.
      confiable: json['confiable'] as bool? ?? false,
      nivel: NivelLectura.desde(json['nivel'] as String?),
      mensaje: json['mensaje'] as String? ?? '',
      marca: campo('marca'),
      droga: campo('droga'),
      dosis: campo('dosis'),
      alertas: textos('alertas'),
      advertencias: textos('advertencias'),
      textoOcr: json['texto_ocr'] as String? ?? '',
      confianzaOcr: (json['confianza_ocr'] as num?)?.toDouble() ?? 0,
    );
  }
}

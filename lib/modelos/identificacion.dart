library;

/// Cuanto se pudo leer del envase.
enum NivelLectura {
  completo,

  parcial,

  insuficiente;

  /// Si el nivel no se conoce se toma como parcial.
  static NivelLectura desde(String? texto) => NivelLectura.values.firstWhere(
        (nivel) => nivel.name == texto,
        orElse: () => NivelLectura.parcial,
      );
}

/// Como salio la lectura.
enum EstadoLectura {
  reconocido,

  sinConfirmar,

  incompleto,

  ilegible;

  String get clave => switch (this) {
        EstadoLectura.reconocido => 'reconocido',
        EstadoLectura.sinConfirmar => 'sin_confirmar',
        EstadoLectura.incompleto => 'incompleto',
        EstadoLectura.ilegible => 'ilegible',
      };

  /// Lee el estado o lo deduce si el backend no lo manda.
  static EstadoLectura desde(
    String? texto, {
    required NivelLectura nivel,
    required bool confiable,
  }) {
    for (final estado in EstadoLectura.values) {
      if (estado.clave == texto) return estado;
    }
    return switch (nivel) {
      NivelLectura.insuficiente => EstadoLectura.ilegible,
      NivelLectura.parcial => EstadoLectura.incompleto,
      NivelLectura.completo =>
        confiable ? EstadoLectura.reconocido : EstadoLectura.sinConfirmar,
    };
  }
}

/// Titulo de respaldo si el backend no lo manda.
String _tituloPorDefecto(EstadoLectura estado) => switch (estado) {
      EstadoLectura.reconocido => 'Medicamento reconocido',
      EstadoLectura.sinConfirmar => 'Reconocido, sin confirmar',
      EstadoLectura.incompleto => 'Lectura incompleta',
      EstadoLectura.ilegible => 'No pude leer el envase',
    };

/// Marca, droga o dosis leida.
class Campo {
  const Campo({
    required this.valor,
    required this.confianza,
    required this.textoOcr,
    required this.verificado,
  });

  final String? valor;

  final double confianza;

  final String textoOcr;

  final bool verificado;

  factory Campo.desdeJson(Map<String, dynamic> json) {
    return Campo(
      valor: json['valor'] as String?,
      confianza: (json['confianza'] as num?)?.toDouble() ?? 0,
      textoOcr: json['texto_ocr'] as String? ?? '',
      verificado: json['verificado'] as bool? ?? true,
    );
  }
}

class Identificacion {
  const Identificacion({
    required this.confiable,
    required this.nivel,
    EstadoLectura? estado,
    String? tituloEstado,
    required this.mensaje,
    required this.marca,
    required this.droga,
    required this.dosis,
    required this.alertas,
    required this.advertencias,
    this.textoOcr = '',
    this.confianzaOcr = 0,
    this.escaneoId,
  })  : _estadoRecibido = estado,
        _tituloRecibido = tituloEstado;

  final bool confiable;

  final NivelLectura nivel;

  final EstadoLectura? _estadoRecibido;
  final String? _tituloRecibido;

  EstadoLectura get estado =>
      _estadoRecibido ??
      EstadoLectura.desde(null, nivel: nivel, confiable: confiable);

  String get tituloEstado => _tituloRecibido ?? _tituloPorDefecto(estado);

  final String mensaje;

  final Campo? marca;
  final Campo? droga;
  final Campo? dosis;

  final List<String> alertas;

  final List<String> advertencias;

  final String textoOcr;

  final double confianzaOcr;

  final int? escaneoId;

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

    final confiable = json['confiable'] as bool? ?? false;
    final nivel = NivelLectura.desde(json['nivel'] as String?);
    final estado = EstadoLectura.desde(
      json['estado'] as String?,
      nivel: nivel,
      confiable: confiable,
    );

    return Identificacion(
      confiable: confiable,
      nivel: nivel,
      estado: estado,
      tituloEstado: json['titulo_estado'] as String?,
      mensaje: json['mensaje'] as String? ?? '',
      marca: campo('marca'),
      droga: campo('droga'),
      dosis: campo('dosis'),
      alertas: textos('alertas'),
      advertencias: textos('advertencias'),
      textoOcr: json['texto_ocr'] as String? ?? '',
      confianzaOcr: (json['confianza_ocr'] as num?)?.toDouble() ?? 0,
      escaneoId: json['escaneo_id'] as int?,
    );
  }
}

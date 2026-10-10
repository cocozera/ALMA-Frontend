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

/// Como salio la lectura, con los dos ejes del backend ya combinados.
///
/// Es la clave que decide como se presenta el resultado. El titulo escrito
/// viaja aparte en `tituloEstado`, porque la redaccion la define el backend.
enum EstadoLectura {
  /// Los tres datos, todos confirmados contra el registro oficial.
  reconocido,

  /// Los tres datos, pero alguno sin poder confirmarse. Se comunica igual.
  sinConfirmar,

  /// Falta algun dato. Corresponde ofrecer otra captura sin tirar lo leido.
  incompleto,

  /// No se pudo leer nada utilizable.
  ilegible;

  /// Clave tal como la manda el backend.
  String get clave => switch (this) {
        EstadoLectura.reconocido => 'reconocido',
        EstadoLectura.sinConfirmar => 'sin_confirmar',
        EstadoLectura.incompleto => 'incompleto',
        EstadoLectura.ilegible => 'ilegible',
      };

  /// Lee el estado de la respuesta y, si no viene, lo deduce de los dos ejes.
  ///
  /// El respaldo importa contra un backend viejo que todavia no manda `estado`:
  /// sin el, la pantalla no sabria si puede afirmar lo que muestra.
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

/// Titulo de respaldo si el backend no lo manda. El backend es la fuente:
/// esto solo evita una pantalla sin encabezado contra una version vieja.
String _tituloPorDefecto(EstadoLectura estado) => switch (estado) {
      EstadoLectura.reconocido => 'Medicamento reconocido',
      EstadoLectura.sinConfirmar => 'Reconocido, sin confirmar',
      EstadoLectura.incompleto => 'Lectura incompleta',
      EstadoLectura.ilegible => 'No pude leer el envase',
    };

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

  /// `false` si hubo alguna alerta o advertencia.
  final bool confiable;

  /// Cuanto se llego a leer del envase.
  final NivelLectura nivel;

  // Lo que mando el backend, o null si esa version todavia no lo manda.
  final EstadoLectura? _estadoRecibido;
  final String? _tituloRecibido;

  /// Los dos ejes combinados: es lo que decide como se presenta el resultado.
  ///
  /// Lo manda el backend. Si no viene se deduce de [nivel] y [confiable], que
  /// es la misma regla: sirve contra una version vieja del backend.
  EstadoLectura get estado =>
      _estadoRecibido ??
      EstadoLectura.desde(null, nivel: nivel, confiable: confiable);

  /// Rotulo corto que encabeza la pantalla de resultado, escrito por el backend.
  String get tituloEstado => _tituloRecibido ?? _tituloPorDefecto(estado);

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

  /// Id del escaneo en el historial, para poder reportarlo desde el resultado.
  ///
  /// Es `null` cuando no quedo guardado: consulta sin sesion, backend sin base
  /// de datos o falla al guardar. En esos casos no hay nada que reportar.
  final int? escaneoId;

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

    // Ante un campo ausente se asume lo conservador: no confiable.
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

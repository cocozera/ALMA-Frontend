/// Lo que devuelven los endpoints con sesion: perfil, historial y guardados.
///
/// Un escaneo del historial NO es una [Identificacion]: el backend no persiste
/// la imagen ni el texto crudo del OCR (son datos de salud, Ley 25.326), asi
/// que lo que vuelve es el resultado estructurado y nada mas.
library;

import 'identificacion.dart';

/// Datos de la cuenta, de GET /usuario/perfil.
class Perfil {
  const Perfil({
    required this.id,
    required this.email,
    required this.nombre,
    required this.apellido,
  });

  final int id;
  final String email;
  final String nombre;
  final String apellido;

  /// Nombre y apellido para mostrar, sin espacios de mas si falta alguno.
  String get nombreCompleto => [nombre, apellido]
      .where((parte) => parte.isNotEmpty)
      .join(' ');

  factory Perfil.desdeJson(Map<String, dynamic> json) {
    return Perfil(
      id: json['id'] as int,
      email: json['email'] as String? ?? '',
      nombre: json['nombre'] as String? ?? '',
      apellido: json['apellido'] as String? ?? '',
    );
  }
}

/// El detalle por campo de un escaneo guardado: confianza y verificacion.
class CampoEscaneo {
  const CampoEscaneo({
    required this.tipo,
    required this.valor,
    required this.confianza,
    required this.verificado,
  });

  /// "marca", "droga" o "dosis".
  final String tipo;

  final String? valor;
  final double confianza;

  /// `false` si el dato se leyo bien pero no figura en el registro oficial.
  final bool verificado;

  factory CampoEscaneo.desdeJson(Map<String, dynamic> json) {
    return CampoEscaneo(
      tipo: json['tipo'] as String? ?? '',
      valor: json['valor'] as String?,
      confianza: (json['confianza'] as num?)?.toDouble() ?? 0,
      // Marca y droga vienen siempre verificadas; solo la dosis puede no estarlo.
      verificado: json['verificado'] as bool? ?? true,
    );
  }
}

/// Una identificacion ya guardada, de GET /usuario/escaneos.
class Escaneo {
  const Escaneo({
    required this.id,
    required this.fecha,
    required this.nivel,
    required this.confiable,
    required this.marca,
    required this.droga,
    required this.dosis,
    this.campos = const [],
  });

  final int id;

  /// Cuando se hizo la identificacion. `null` si el backend no la informa.
  final DateTime? fecha;

  final NivelLectura nivel;
  final bool confiable;

  /// Los tres datos, planos. Un campo que no se leyo viene en `null`.
  final String? marca;
  final String? droga;
  final String? dosis;

  /// Detalle por campo. Puede venir vacio: la lista plana es la fuente.
  final List<CampoEscaneo> campos;

  /// Hay al menos un dato comunicable.
  bool get hayDatos => marca != null || droga != null || dosis != null;

  /// Si ese campo se pudo contrastar contra el registro oficial. Ante la duda
  /// se contesta `true`: no hay que inventar una salvedad que el backend no dio.
  bool verificado(String tipo) {
    for (final campo in campos) {
      if (campo.tipo == tipo) return campo.verificado;
    }
    return true;
  }

  factory Escaneo.desdeJson(Map<String, dynamic> json) {
    final detalle = (json['campos'] as List<dynamic>? ?? const [])
        .map((campo) => CampoEscaneo.desdeJson(campo as Map<String, dynamic>))
        .toList();
    return Escaneo(
      id: json['id'] as int,
      fecha: DateTime.tryParse(json['fecha'] as String? ?? ''),
      nivel: NivelLectura.desde(json['nivel'] as String?),
      // Ante un campo ausente se asume lo conservador: no confiable.
      confiable: json['confiable'] as bool? ?? false,
      marca: json['marca'] as String?,
      droga: json['droga'] as String?,
      dosis: json['dosis'] as String?,
      campos: detalle,
    );
  }
}

/// Un medicamento de "mis medicamentos", de GET /usuario/guardados.
class Guardado {
  const Guardado({
    required this.id,
    required this.marca,
    required this.droga,
    required this.dosis,
    required this.creadoEn,
  });

  final int id;
  final String? marca;
  final String? droga;
  final String? dosis;

  /// Cuando se guardo. `null` si el backend no lo informa.
  final DateTime? creadoEn;

  factory Guardado.desdeJson(Map<String, dynamic> json) {
    return Guardado(
      id: json['id'] as int,
      marca: json['marca'] as String?,
      droga: json['droga'] as String?,
      dosis: json['dosis'] as String?,
      creadoEn: DateTime.tryParse(json['creado_en'] as String? ?? ''),
    );
  }
}

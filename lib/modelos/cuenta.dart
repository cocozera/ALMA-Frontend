/// Lo que devuelven los endpoints con sesion: perfil e historial.
///
/// Un escaneo del historial NO es una [Identificacion]: el backend no persiste
/// la imagen ni el texto crudo del OCR (son datos de salud, Ley 25.326), asi
/// que lo que vuelve es el resultado estructurado y nada mas.
library;

import 'identificacion.dart';
import 'reporte.dart';

/// Datos de la cuenta, de GET /usuario/perfil.
class Perfil {
  const Perfil({
    required this.id,
    required this.email,
    required this.nombre,
    required this.apellido,
    this.rol = 'usuario',
  });

  final int id;
  final String email;
  final String nombre;
  final String apellido;

  /// `usuario` o `admin`. Lo asigna el servidor; la app solo lo lee.
  final String rol;

  /// Solo un admin ve el apartado de metricas.
  bool get esAdmin => rol == 'admin';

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
      rol: json['rol'] as String? ?? 'usuario',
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
    this.reporte,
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

  /// Que dato se reporto como incorrecto, o `null` si no se reporto.
  final CampoReporte? reporte;

  /// El mismo escaneo con otro estado de reporte, tras reportarlo o retirarlo.
  Escaneo conReporte(CampoReporte? nuevo) => Escaneo(
        id: id,
        fecha: fecha,
        nivel: nivel,
        confiable: confiable,
        marca: marca,
        droga: droga,
        dosis: dosis,
        campos: campos,
        reporte: nuevo,
      );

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
      reporte: CampoReporte.desde(json['reporte_campo'] as String?),
    );
  }
}

// No hay modelo de "mis medicamentos": el backend eliminó esa tabla y sus
// endpoints por no corresponder a ningún requerimiento del proyecto.

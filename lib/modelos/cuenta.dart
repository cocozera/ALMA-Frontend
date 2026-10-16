library;

import 'identificacion.dart';
import 'reporte.dart';

/// El backend no acepta contraseñas de mas de 72 bytes.
const int largoMaximoContrasena = 72;

class Perfil {
  const Perfil({
    required this.id,
    required this.email,
    required this.nombre,
    required this.apellido,
    this.rol = 'usuario',
    this.emailConfirmado = true,
  });

  final int id;
  final String email;
  final String nombre;
  final String apellido;

  final String rol;

  /// Si el backend no lo informa se da por confirmado, para no avisar de mas.
  final bool emailConfirmado;

  bool get esAdmin => rol == 'admin';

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
      emailConfirmado: json['email_confirmado'] as bool? ?? true,
    );
  }
}

/// Confianza y verificacion de cada campo de un escaneo guardado.
class CampoEscaneo {
  const CampoEscaneo({
    required this.tipo,
    required this.valor,
    required this.confianza,
    required this.verificado,
  });

  final String tipo;

  final String? valor;
  final double confianza;

  final bool verificado;

  factory CampoEscaneo.desdeJson(Map<String, dynamic> json) {
    return CampoEscaneo(
      tipo: json['tipo'] as String? ?? '',
      valor: json['valor'] as String?,
      confianza: (json['confianza'] as num?)?.toDouble() ?? 0,
      verificado: json['verificado'] as bool? ?? true,
    );
  }
}

/// Escaneo guardado en el historial.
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

  final DateTime? fecha;

  final NivelLectura nivel;
  final bool confiable;

  final String? marca;
  final String? droga;
  final String? dosis;

  final List<CampoEscaneo> campos;

  final CampoReporte? reporte;

  /// Copia del escaneo con el reporte cambiado.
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

  bool get hayDatos => marca != null || droga != null || dosis != null;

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
      confiable: json['confiable'] as bool? ?? false,
      marca: json['marca'] as String?,
      droga: json['droga'] as String?,
      dosis: json['dosis'] as String?,
      campos: detalle,
      reporte: CampoReporte.desde(json['reporte_campo'] as String?),
    );
  }
}


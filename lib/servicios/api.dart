import 'dart:convert';

import 'package:http/http.dart' as http;

/// Cliente HTTP del backend de ALMA.
///
/// Centraliza toda la comunicacion con la API FastAPI. Por ahora expone solo el
/// chequeo de estado (GET /salud); las llamadas de identificacion de
/// medicamentos y de cuenta de usuario se agregan en iteraciones posteriores
/// sobre esta misma clase.
class AlmaApi {
  AlmaApi({String? baseUrl}) : baseUrl = baseUrl ?? _baseUrlPorDefecto;

  /// URL base del backend.
  ///
  /// En web y en escritorio se alcanza por `localhost`. En el emulador de
  /// Android `localhost` apunta al propio telefono: el host se alcanza por
  /// `10.0.2.2`. Se deja configurable para poder apuntar al servidor real.
  final String baseUrl;

  static const String _baseUrlPorDefecto = 'http://localhost:8000';

  /// Consulta GET /salud: estado del servicio y modelos cargados.
  ///
  /// Lanza una excepcion si el servicio no responde con codigo 200.
  Future<Salud> salud() async {
    final resp = await http.get(Uri.parse('$baseUrl/salud'));
    if (resp.statusCode != 200) {
      throw Exception('El servicio respondio ${resp.statusCode}.');
    }
    return Salud.desdeJson(jsonDecode(resp.body) as Map<String, dynamic>);
  }
}

/// Respuesta de GET /salud.
class Salud {
  const Salud({
    required this.estado,
    required this.clasesClasificador,
    required this.umbralDefault,
  });

  /// Estado del servicio (por ejemplo, "ok").
  final String estado;

  /// Cantidad de clases del clasificador de lexico cargado.
  final int clasesClasificador;

  /// Umbral de confianza por defecto que aplica el backend.
  final double umbralDefault;

  factory Salud.desdeJson(Map<String, dynamic> json) {
    return Salud(
      estado: json['estado'] as String,
      clasesClasificador: json['clases_clasificador'] as int,
      umbralDefault: (json['umbral_default'] as num).toDouble(),
    );
  }
}

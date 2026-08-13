import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../modelos/identificacion.dart';

/// Cliente HTTP del backend: /salud, /identificar y mas adelante la cuenta.
class AlmaApi {
  AlmaApi({
    String? baseUrl,
    this.timeout = const Duration(seconds: 60),
  }) : baseUrl = baseUrl ?? _baseUrlPorDefecto;

  /// URL base. En el emulador de Android el host es `10.0.2.2`, no `localhost`.
  final String baseUrl;

  /// Espera maxima: identificar corre OCR y modelos, tarda varios segundos.
  final Duration timeout;

  // Se sobreescribe al correr con --dart-define=ALMA_API_URL=..., sin tocar codigo.
  static const String _baseUrlPorDefecto = String.fromEnvironment(
    'ALMA_API_URL',
    defaultValue: 'http://localhost:8000',
  );

  /// GET /salud: estado y modelos cargados. Lanza excepcion si no responde 200.
  Future<Salud> salud() async {
    final resp = await http.get(Uri.parse('$baseUrl/salud'));
    if (resp.statusCode != 200) {
      throw Exception('El servicio respondio ${resp.statusCode}.');
    }
    return Salud.desdeJson(jsonDecode(resp.body) as Map<String, dynamic>);
  }

  /// POST /identificar: manda la foto como multipart en el campo `imagen`.
  Future<Identificacion> identificar(
    Uint8List imagen, {
    String nombreArchivo = 'captura.jpg',
    String tipo = 'image/jpeg',
  }) async {
    final partes = tipo.split('/');
    final subtipo = partes.length > 1 ? partes[1] : 'jpeg';
    final peticion =
        http.MultipartRequest('POST', Uri.parse('$baseUrl/identificar'))
          ..files.add(http.MultipartFile.fromBytes(
            'imagen',
            imagen,
            filename: nombreArchivo,
            contentType: MediaType(partes.first, subtipo),
          ));
    final http.StreamedResponse flujo;
    try {
      flujo = await peticion.send().timeout(timeout);
    } on TimeoutException {
      throw Exception('El servicio tardo demasiado en responder.');
    }
    final respuesta = await http.Response.fromStream(flujo);
    if (respuesta.statusCode != 200) {
      throw Exception('El servicio respondio ${respuesta.statusCode}.');
    }
    return Identificacion.desdeJson(
        jsonDecode(respuesta.body) as Map<String, dynamic>);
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

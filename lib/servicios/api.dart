import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../modelos/identificacion.dart';

/// Cliente HTTP del backend de ALMA.
///
/// Centraliza toda la comunicacion con la API FastAPI: el chequeo de estado
/// (GET /salud) y la identificacion de un medicamento a partir de la foto de su
/// caja (POST /identificar). Las llamadas de cuenta de usuario se agregan mas
/// adelante sobre esta misma clase.
class AlmaApi {
  AlmaApi({
    String? baseUrl,
    this.timeout = const Duration(seconds: 60),
  }) : baseUrl = baseUrl ?? _baseUrlPorDefecto;

  /// URL base del backend.
  ///
  /// En web y en escritorio se alcanza por `localhost`. En el emulador de
  /// Android `localhost` apunta al propio telefono: el host se alcanza por
  /// `10.0.2.2`. Se deja configurable para poder apuntar al servidor real.
  final String baseUrl;

  /// Tiempo máximo de espera de la respuesta del backend. La identificación
  /// corre OCR y los modelos, por lo que puede tardar varios segundos.
  final Duration timeout;

  // URL por defecto. Se puede sobreescribir al compilar/correr sin tocar código:
  //   flutter run --dart-define=ALMA_API_URL=http://192.168.0.211:8000
  // (necesario en el celular, que no llega a `localhost`; usa la IP de la Mac).
  static const String _baseUrlPorDefecto = String.fromEnvironment(
    'ALMA_API_URL',
    defaultValue: 'http://localhost:8000',
  );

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

  /// Envia la foto de la caja a POST /identificar y devuelve la identificacion.
  ///
  /// La imagen viaja como multipart en el campo `imagen`. [tipo] es su tipo MIME
  /// (por ejemplo `image/jpeg`); debe ser uno de los aceptados por el backend
  /// (JPEG, PNG o WebP). Lanza una excepcion si el servicio no responde 200.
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

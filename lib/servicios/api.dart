import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../modelos/identificacion.dart';

/// Una foto lista para enviar: bytes ya corregidos, nombre y tipo MIME.
class ImagenCaptura {
  const ImagenCaptura(
    this.bytes, {
    this.nombre = 'captura.jpg',
    this.tipo = 'image/jpeg',
  });

  final Uint8List bytes;
  final String nombre;
  final String tipo;
}

/// Cliente HTTP del backend: /salud, /identificar y mas adelante la cuenta.
class AlmaApi {
  AlmaApi({
    String? baseUrl,
    this.timeout = const Duration(seconds: 60),
  }) : baseUrl = baseUrl ?? _baseUrlPorDefecto;

  /// URL base. En el emulador de Android el host es `10.0.2.2`, no `localhost`.
  final String baseUrl;

  /// Espera maxima para una foto: el OCR y los modelos tardan varios segundos.
  final Duration timeout;

  /// Lo que se estira la espera por cada foto extra de la misma identificacion.
  static const Duration esperaPorFotoExtra = Duration(seconds: 30);

  /// Tope de fotos por identificacion que acepta el backend.
  static const int maxImagenes = 3;

  // Se sobreescribe con --dart-define=ALMA_API_URL=..., sin tocar codigo.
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

  /// POST /identificar: manda las fotos repitiendo el campo `imagen`.
  ///
  /// Con varias tomas del mismo envase el backend combina la mejor lectura de
  /// cada dato; con una sola se comporta igual que antes.
  Future<Identificacion> identificar(List<ImagenCaptura> imagenes) async {
    if (imagenes.isEmpty) {
      throw ArgumentError('Hace falta al menos una imagen.');
    }
    if (imagenes.length > maxImagenes) {
      throw ArgumentError('El backend acepta hasta $maxImagenes imagenes.');
    }
    final peticion =
        http.MultipartRequest('POST', Uri.parse('$baseUrl/identificar'));
    for (final imagen in imagenes) {
      peticion.files.add(http.MultipartFile.fromBytes(
        'imagen',
        imagen.bytes,
        filename: imagen.nombre,
        contentType: _tipoMedia(imagen.tipo),
      ));
    }
    // Cada foto agrega proceso: se estira la espera en vez de cortar una
    // lectura que el backend todavia esta resolviendo.
    final espera = timeout + esperaPorFotoExtra * (imagenes.length - 1);
    final http.StreamedResponse flujo;
    try {
      flujo = await peticion.send().timeout(espera);
    } on TimeoutException {
      throw Exception('El servicio tardo demasiado en responder.');
    }
    final respuesta = await http.Response.fromStream(flujo);
    if (respuesta.statusCode != 200) {
      throw Exception(_motivo(respuesta.statusCode));
    }
    return Identificacion.desdeJson(
        jsonDecode(respuesta.body) as Map<String, dynamic>);
  }

  /// Parte el tipo MIME en la forma que espera el paquete http.
  MediaType _tipoMedia(String tipo) {
    final partes = tipo.split('/');
    return MediaType(partes.first, partes.length > 1 ? partes[1] : 'jpeg');
  }

  /// Traduce el codigo de error del backend a algo que se pueda comunicar.
  String _motivo(int codigo) {
    switch (codigo) {
      case 400:
        return 'No se pudo leer la imagen. Volve a sacar la foto.';
      case 413:
        return 'La imagen supera el tamano permitido.';
      case 415:
        return 'El formato de la imagen no esta soportado.';
      default:
        return 'El servicio respondio $codigo.';
    }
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

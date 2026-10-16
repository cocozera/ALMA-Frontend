import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../modelos/cuenta.dart';
import '../modelos/identificacion.dart';
import '../modelos/metricas.dart';
import '../modelos/reporte.dart';

/// Foto lista para enviar.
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

/// Error de una llamada al backend.
class ErrorApi implements Exception {
  const ErrorApi(this.codigo, this.mensaje);

  final int codigo;

  final String mensaje;

  bool get sesionVencida => codigo == 401;

  bool get yaExiste => codigo == 409;

  bool get sinPersistencia => codigo == 503;

  @override
  String toString() => mensaje;
}

class AlmaApi {
  AlmaApi({
    String? baseUrl,
    this.timeout = const Duration(seconds: 60),
  }) : baseUrl = baseUrl ?? _baseUrlPorDefecto;

  final String baseUrl;

  final Duration timeout;

  String? token;

  static void Function()? alFallarConexion;

  /// 502 y 504 los responde el proxy cuando la API no esta levantada.
  static bool _sinBackend(int codigo) => codigo == 502 || codigo == 504;

  static const Duration esperaCuenta = Duration(seconds: 15);

  static const Duration esperaPorFotoExtra = Duration(seconds: 30);

  static const int maxImagenes = 3;

  // Se cambia con dart-define ALMA_API_URL.
  static const String _baseUrlPorDefecto = String.fromEnvironment(
    'ALMA_API_URL',
    defaultValue: 'http://localhost:8000',
  );

  /// Estado del servicio.
  Future<Salud> salud() async {
    final cuerpo = await _pedir('GET', '/salud', conToken: false);
    return Salud.desdeJson(cuerpo as Map<String, dynamic>);
  }

  /// Manda las fotos a identificar.
  Future<Identificacion> identificar(List<ImagenCaptura> imagenes) async {
    if (imagenes.isEmpty) {
      throw ArgumentError('Hace falta al menos una imagen.');
    }
    if (imagenes.length > maxImagenes) {
      throw ArgumentError('El backend acepta hasta $maxImagenes imagenes.');
    }
    final peticion =
        http.MultipartRequest('POST', Uri.parse('$baseUrl/identificar'))
          ..headers.addAll(_cabeceras());
    for (final imagen in imagenes) {
      peticion.files.add(http.MultipartFile.fromBytes(
        'imagen',
        imagen.bytes,
        filename: imagen.nombre,
        contentType: _tipoMedia(imagen.tipo),
      ));
    }
    final espera = timeout + esperaPorFotoExtra * (imagenes.length - 1);
    final http.StreamedResponse flujo;
    try {
      flujo = await peticion.send().timeout(espera);
    } on TimeoutException {
      alFallarConexion?.call();
      throw const ErrorApi(0, 'El servicio tardó demasiado en responder.');
    } catch (_) {
      alFallarConexion?.call();
      throw const ErrorApi(0, 'No se pudo conectar con el servicio.');
    }
    final respuesta = await http.Response.fromStream(flujo);
    if (_sinBackend(respuesta.statusCode)) alFallarConexion?.call();
    if (respuesta.statusCode != 200) {
      throw ErrorApi(respuesta.statusCode, _motivoImagen(respuesta.statusCode));
    }
    return Identificacion.desdeJson(
        jsonDecode(respuesta.body) as Map<String, dynamic>);
  }

  /// Crea la cuenta y devuelve el token.
  Future<String> registrar({
    required String email,
    required String password,
    required String nombre,
    required String apellido,
  }) async {
    final cuerpo =
        await _pedir('POST', '/auth/registro', conToken: false, json: {
      'email': email,
      'password': password,
      'nombre': nombre,
      'apellido': apellido,
    });
    return _tokenDe(cuerpo);
  }

  /// Inicia sesion y devuelve el token.
  Future<String> iniciarSesion({
    required String email,
    required String password,
  }) async {
    final cuerpo = await _pedir('POST', '/auth/login', conToken: false, json: {
      'email': email,
      'password': password,
    });
    return _tokenDe(cuerpo);
  }

  /// Pide el mail para cambiar la contraseña.
  Future<void> olvideContrasena(String email) => _pedir(
        'POST',
        '/auth/olvide',
        conToken: false,
        json: {'email': email},
      );

  /// Confirma el email con el enlace del mail.
  Future<void> confirmarEmail(String token) => _pedir(
        'POST',
        '/auth/confirmar',
        conToken: false,
        json: {'token': token},
      );

  /// Devuelve el email de la cuenta si el enlace todavia sirve.
  Future<String> enlaceContrasenaVigente(String token) async {
    final cuerpo = await _pedir(
      'POST',
      '/auth/contrasena/vigente',
      conToken: false,
      json: {'token': token},
    );
    return (cuerpo as Map<String, dynamic>)['email'] as String? ?? '';
  }

  /// Guarda la contraseña nueva elegida desde el enlace del mail.
  Future<void> nuevaContrasena(String token, String password) => _pedir(
        'POST',
        '/auth/contrasena',
        conToken: false,
        json: {'token': token, 'password': password},
      );

  /// Vuelve a mandar el mail para confirmar el email.
  Future<void> reenviarConfirmacion() =>
      _pedir('POST', '/usuario/confirmacion');

  /// Devuelve un token nuevo para que la sesion no venza.
  Future<String> renovar() async =>
      _tokenDe(await _pedir('POST', '/auth/renovar'));

  Future<Perfil> perfil() async {
    final cuerpo = await _pedir('GET', '/usuario/perfil');
    return Perfil.desdeJson(cuerpo as Map<String, dynamic>);
  }

  /// Borra la cuenta y todos sus datos.
  Future<void> eliminarCuenta() => _pedir('DELETE', '/usuario/cuenta');

  /// Historial, del mas reciente al mas viejo.
  Future<List<Escaneo>> escaneos({int limite = 50}) async {
    final cuerpo = await _pedir('GET', '/usuario/escaneos?limite=$limite');
    return (cuerpo as List<dynamic>)
        .map((item) => Escaneo.desdeJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> borrarEscaneo(int id) =>
      _pedir('DELETE', '/usuario/escaneos/$id');

  Future<void> vaciarHistorial() => _pedir('DELETE', '/usuario/escaneos');

  /// Avisa que la lectura estuvo mal.
  Future<void> reportarEscaneo(int id) => _pedir(
        'POST',
        '/usuario/escaneos/$id/reporte',
        json: {'campo': CampoReporte.todo.clave},
      );

  /// Retira un reporte hecho por error.
  Future<void> retirarReporte(int id) =>
      _pedir('DELETE', '/usuario/escaneos/$id/reporte');

  Future<Metricas> metricas({DateTime? desde, DateTime? hasta}) async {
    final cuerpo = await _pedir('GET', '/metricas${_periodo(desde, hasta)}');
    return Metricas.desdeJson(cuerpo as Map<String, dynamic>);
  }

  Future<List<ReporteAdmin>> reportesAdmin({
    DateTime? desde,
    DateTime? hasta,
  }) async {
    final cuerpo =
        await _pedir('GET', '/metricas/reportes${_periodo(desde, hasta)}');
    return [
      for (final item in cuerpo as List<dynamic>)
        ReporteAdmin.desdeJson(item as Map<String, dynamic>),
    ];
  }

  /// Arma el filtro de fechas.
  String _periodo(DateTime? desde, DateTime? hasta) {
    String dia(DateTime d) => d.toIso8601String().substring(0, 10);
    final partes = [
      if (desde != null) 'desde=${dia(desde)}',
      if (hasta != null) 'hasta=${dia(hasta)}',
    ];
    return partes.isEmpty ? '' : '?${partes.join('&')}';
  }

  /// Cabeceras, con token si hay sesion.
  Map<String, String> _cabeceras({bool conToken = true}) {
    final actual = token;
    return {
      if (conToken && actual != null) 'Authorization': 'Bearer $actual',
    };
  }

  /// Hace la llamada y devuelve el JSON.
  Future<dynamic> _pedir(
    String metodo,
    String ruta, {
    bool conToken = true,
    Map<String, dynamic>? json,
  }) async {
    final uri = Uri.parse('$baseUrl$ruta');
    final http.Response respuesta;
    try {
      final peticion = http.Request(metodo, uri)
        ..headers.addAll(_cabeceras(conToken: conToken));
      if (json != null) {
        peticion.headers['Content-Type'] = 'application/json';
        peticion.body = jsonEncode(json);
      }
      final flujo = await peticion.send().timeout(esperaCuenta);
      respuesta = await http.Response.fromStream(flujo);
    } on TimeoutException {
      alFallarConexion?.call();
      throw const ErrorApi(0, 'El servicio tardó demasiado en responder.');
    } catch (_) {
      alFallarConexion?.call();
      throw const ErrorApi(0, 'No se pudo conectar con el servicio.');
    }
    if (_sinBackend(respuesta.statusCode)) alFallarConexion?.call();
    if (respuesta.statusCode >= 400) {
      throw ErrorApi(respuesta.statusCode, _motivoCuenta(respuesta));
    }
    if (respuesta.statusCode == 204 || respuesta.body.isEmpty) return null;
    return jsonDecode(respuesta.body);
  }

  /// Saca el token de la respuesta.
  String _tokenDe(dynamic cuerpo) {
    final token = cuerpo is Map<String, dynamic>
        ? cuerpo['access_token'] as String?
        : null;
    if (token == null || token.isEmpty) {
      throw const ErrorApi(0, 'El servicio no devolvió una sesión válida.');
    }
    return token;
  }

  MediaType _tipoMedia(String tipo) {
    final partes = tipo.split('/');
    return MediaType(partes.first, partes.length > 1 ? partes[1] : 'jpeg');
  }

  /// Pasa el error de identificar a un mensaje entendible.
  String _motivoImagen(int codigo) {
    switch (codigo) {
      case 400:
        return 'No se pudo leer la imagen. Volvé a sacar la foto.';
      case 413:
        return 'La imagen supera el tamaño permitido.';
      case 415:
        return 'El formato de la imagen no está soportado.';
      case 429:
        return 'Hiciste muchos escaneos seguidos. Esperá un minuto y volvé a '
            'probar.';
      case 503:
        return 'El servicio está ocupado con otros escaneos. Probá de nuevo en '
            'unos segundos.';
      default:
        return 'El servicio respondió $codigo.';
    }
  }

  /// Lo mismo para los errores de cuenta.
  String _motivoCuenta(http.Response respuesta) {
    switch (respuesta.statusCode) {
      case 401:
        return 'Tu sesión venció. Volvé a iniciar sesión.';
      case 403:
        return 'No tenés permiso para hacer eso.';
      case 404:
        return 'No se encontró lo que buscabas.';
      case 409:
        return 'Ya existe.';
      case 422:
        return _detalle(respuesta) ?? 'Revisá los datos ingresados.';
      case 429:
        return 'Demasiados intentos seguidos. Esperá un minuto y volvé a '
            'probar.';
      case 503:
        return 'El servicio de cuentas no está disponible en este momento.';
      default:
        return _detalle(respuesta) ??
            'El servicio respondió ${respuesta.statusCode}.';
    }
  }

  /// Detalle del error si viene como texto.
  String? _detalle(http.Response respuesta) {
    try {
      final cuerpo = jsonDecode(respuesta.body);
      if (cuerpo is Map<String, dynamic>) {
        final detalle = cuerpo['detail'];
        if (detalle is String && detalle.isNotEmpty) return detalle;
      }
    } catch (_) {
    }
    return null;
  }
}

class Salud {
  const Salud({
    required this.estado,
    required this.clasesClasificador,
    required this.umbralDefault,
    required this.persistencia,
  });

  final String estado;

  final int clasesClasificador;

  final double umbralDefault;

  final bool persistencia;

  factory Salud.desdeJson(Map<String, dynamic> json) {
    return Salud(
      estado: json['estado'] as String? ?? '',
      clasesClasificador: (json['clases_clasificador'] as num?)?.toInt() ?? 0,
      umbralDefault: (json['umbral_default'] as num?)?.toDouble() ?? 0,
      persistencia: json['persistencia'] as bool? ?? true,
    );
  }
}

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../modelos/cuenta.dart';
import '../modelos/identificacion.dart';
import '../modelos/metricas.dart';
import '../modelos/reporte.dart';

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

/// Fallo de una llamada al backend, con el codigo para poder distinguirlos:
/// un 409 al guardar ("ya lo tenes") no se comunica igual que un 401.
class ErrorApi implements Exception {
  const ErrorApi(this.codigo, this.mensaje);

  /// Codigo HTTP. `0` cuando no se llego a hablar con el servicio.
  final int codigo;

  /// Texto ya comunicable: se puede mostrar y verbalizar tal cual.
  final String mensaje;

  /// El token vencio o no sirve: hay que volver a iniciar sesion.
  bool get sesionVencida => codigo == 401;

  /// El recurso ya existia: hoy solo pasa al registrar un email ya usado.
  bool get yaExiste => codigo == 409;

  /// El backend corre sin base de datos: cuenta e historial no funcionan.
  bool get sinPersistencia => codigo == 503;

  @override
  String toString() => mensaje;
}

/// Cliente HTTP del backend: identificacion, cuenta e historial.
class AlmaApi {
  AlmaApi({
    String? baseUrl,
    this.timeout = const Duration(seconds: 60),
  }) : baseUrl = baseUrl ?? _baseUrlPorDefecto;

  /// URL base. En el emulador de Android el host es `10.0.2.2`, no `localhost`.
  final String baseUrl;

  /// Espera maxima para una foto: el OCR y los modelos tardan varios segundos.
  final Duration timeout;

  /// Token de la sesion. Lo mantiene `Sesion`; en `null` la app es anonima.
  ///
  /// Sin token /identificar responde igual, pero el escaneo no queda en el
  /// historial: el login no puede ser una barrera para la funcion principal.
  String? token;

  /// Se llama cuando una consulta no llega al backend (sin red, sin respuesta,
  /// o el proxy contesta que la API no esta). Lo usa [EstadoServicio].
  static void Function()? alFallarConexion;

  /// 502 y 504 los responde el proxy cuando la API no esta levantada.
  static bool _sinBackend(int codigo) => codigo == 502 || codigo == 504;

  /// Espera de las llamadas de cuenta: son JSON chico, no corren modelos.
  static const Duration esperaCuenta = Duration(seconds: 15);

  /// Lo que se estira la espera por cada foto extra de la misma identificacion.
  static const Duration esperaPorFotoExtra = Duration(seconds: 30);

  /// Tope de fotos por identificacion que acepta el backend.
  static const int maxImagenes = 3;

  // Se sobreescribe con --dart-define=ALMA_API_URL=..., sin tocar codigo.
  static const String _baseUrlPorDefecto = String.fromEnvironment(
    'ALMA_API_URL',
    defaultValue: 'http://localhost:8000',
  );

  // --- Identificacion -------------------------------------------------------

  /// GET /salud: estado del servicio y si la persistencia esta encendida.
  Future<Salud> salud() async {
    final cuerpo = await _pedir('GET', '/salud', conToken: false);
    return Salud.desdeJson(cuerpo as Map<String, dynamic>);
  }

  /// POST /identificar: manda las fotos repitiendo el campo `imagen`.
  ///
  /// Con varias tomas del mismo envase el backend combina la mejor lectura de
  /// cada dato; con una sola se comporta igual que antes. Si hay sesion viaja
  /// el token y el backend guarda el resultado en el historial.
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
    // Cada foto agrega proceso: se estira la espera en vez de cortar una
    // lectura que el backend todavia esta resolviendo.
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

  // --- Autenticacion --------------------------------------------------------

  /// POST /auth/registro: crea la cuenta y devuelve el token.
  ///
  /// El `apellido` es obligatorio desde la conexion con la base de datos.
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

  /// POST /auth/login: devuelve el token. El email no distingue mayusculas.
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

  /// GET /usuario/perfil: datos de la cuenta, con apellido.
  Future<Perfil> perfil() async {
    final cuerpo = await _pedir('GET', '/usuario/perfil');
    return Perfil.desdeJson(cuerpo as Map<String, dynamic>);
  }

  /// DELETE /usuario/cuenta: borra la cuenta y todos sus datos.
  ///
  /// Es irreversible y el backend no vuelve a pedir la contrasena: la
  /// confirmacion es responsabilidad de la app.
  Future<void> eliminarCuenta() => _pedir('DELETE', '/usuario/cuenta');

  // --- Historial ------------------------------------------------------------

  /// GET /usuario/escaneos: identificaciones pasadas, de la mas reciente atras.
  Future<List<Escaneo>> escaneos({int limite = 50}) async {
    final cuerpo = await _pedir('GET', '/usuario/escaneos?limite=$limite');
    return (cuerpo as List<dynamic>)
        .map((item) => Escaneo.desdeJson(item as Map<String, dynamic>))
        .toList();
  }

  /// DELETE /usuario/escaneos/{id}: borra una entrada del historial.
  Future<void> borrarEscaneo(int id) =>
      _pedir('DELETE', '/usuario/escaneos/$id');

  /// DELETE /usuario/escaneos: vacia el historial entero.
  Future<void> vaciarHistorial() => _pedir('DELETE', '/usuario/escaneos');

  /// POST /usuario/escaneos/{id}/reporte: avisa que la lectura estuvo mal.
  /// Siempre como "todo": la app no pregunta que dato fallo. Es idempotente.
  Future<void> reportarEscaneo(int id) => _pedir(
        'POST',
        '/usuario/escaneos/$id/reporte',
        json: {'campo': CampoReporte.todo.clave},
      );

  /// DELETE /usuario/escaneos/{id}/reporte: retira un reporte hecho por error.
  /// Un reporte falso ensucia la metrica igual que uno que falta.
  Future<void> retirarReporte(int id) =>
      _pedir('DELETE', '/usuario/escaneos/$id/reporte');

  // --- Metricas (solo admin) -----------------------------------------------

  /// GET /metricas: el tablero de uso real. [desde] y [hasta] son dias
  /// incluidos; sin ellos, todo el periodo. Un usuario comun recibe 403.
  Future<Metricas> metricas({DateTime? desde, DateTime? hasta}) async {
    final cuerpo = await _pedir('GET', '/metricas${_periodo(desde, hasta)}');
    return Metricas.desdeJson(cuerpo as Map<String, dynamic>);
  }

  /// GET /metricas/reportes: los escaneos reportados, del mas reciente atras.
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

  /// Arma `?desde=AAAA-MM-DD&hasta=AAAA-MM-DD` con lo que haya.
  String _periodo(DateTime? desde, DateTime? hasta) {
    String dia(DateTime d) => d.toIso8601String().substring(0, 10);
    final partes = [
      if (desde != null) 'desde=${dia(desde)}',
      if (hasta != null) 'hasta=${dia(hasta)}',
    ];
    return partes.isEmpty ? '' : '?${partes.join('&')}';
  }

  // "Mis medicamentos" (/usuario/guardados) no existe: el backend eliminó la
  // tabla y los endpoints porque no correspondían a ningún requerimiento.

  // --- Interno --------------------------------------------------------------

  /// Cabeceras comunes: el token solo si hay sesion.
  Map<String, String> _cabeceras({bool conToken = true}) {
    final actual = token;
    return {
      if (conToken && actual != null) 'Authorization': 'Bearer $actual',
    };
  }

  /// Hace la llamada y devuelve el JSON ya decodificado, o `null` si la
  /// respuesta no trae cuerpo (204). Traduce cualquier fallo a [ErrorApi].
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

  /// Saca el `access_token` de la respuesta de registro o login.
  String _tokenDe(dynamic cuerpo) {
    final token = cuerpo is Map<String, dynamic>
        ? cuerpo['access_token'] as String?
        : null;
    if (token == null || token.isEmpty) {
      throw const ErrorApi(0, 'El servicio no devolvió una sesión válida.');
    }
    return token;
  }

  /// Parte el tipo MIME en la forma que espera el paquete http.
  MediaType _tipoMedia(String tipo) {
    final partes = tipo.split('/');
    return MediaType(partes.first, partes.length > 1 ? partes[1] : 'jpeg');
  }

  /// Traduce el codigo de error de /identificar a algo que se pueda comunicar.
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

  /// Idem para los endpoints de cuenta. El 409 lo interpreta la pantalla de
  /// registro, que es la unica que puede recibirlo: el email ya esta en uso.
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

  /// El `detail` de FastAPI, solo cuando es un texto. En los errores de
  /// validacion es una lista de objetos que no se le puede mostrar a nadie.
  String? _detalle(http.Response respuesta) {
    try {
      final cuerpo = jsonDecode(respuesta.body);
      if (cuerpo is Map<String, dynamic>) {
        final detalle = cuerpo['detail'];
        if (detalle is String && detalle.isNotEmpty) return detalle;
      }
    } catch (_) {
      // Cuerpo no-JSON: se cae al mensaje generico del caso.
    }
    return null;
  }
}

/// Respuesta de GET /salud.
class Salud {
  const Salud({
    required this.estado,
    required this.clasesClasificador,
    required this.umbralDefault,
    required this.persistencia,
  });

  /// Estado del servicio (por ejemplo, "ok").
  final String estado;

  /// Cantidad de clases del clasificador de lexico cargado.
  final int clasesClasificador;

  /// Umbral de confianza por defecto que aplica el backend.
  final double umbralDefault;

  /// `false` si el backend corre sin base de datos: identificar funciona, pero
  /// cuenta e historial responden 503. Conviene no ofrecer esas pantallas.
  final bool persistencia;

  factory Salud.desdeJson(Map<String, dynamic> json) {
    return Salud(
      estado: json['estado'] as String? ?? '',
      clasesClasificador: (json['clases_clasificador'] as num?)?.toInt() ?? 0,
      umbralDefault: (json['umbral_default'] as num?)?.toDouble() ?? 0,
      // Ausente es el backend viejo, que siempre persistia.
      persistencia: json['persistencia'] as bool? ?? true,
    );
  }
}

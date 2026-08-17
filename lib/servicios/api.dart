import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../modelos/cuenta.dart';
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

  /// El recurso ya existia (email registrado, medicamento ya guardado).
  bool get yaExiste => codigo == 409;

  /// El backend corre sin base de datos: cuenta e historial no funcionan.
  bool get sinPersistencia => codigo == 503;

  @override
  String toString() => mensaje;
}

/// Cliente HTTP del backend: identificacion, cuenta, historial y guardados.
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
      throw const ErrorApi(0, 'El servicio tardó demasiado en responder.');
    } catch (_) {
      throw const ErrorApi(0, 'No se pudo conectar con el servicio.');
    }
    final respuesta = await http.Response.fromStream(flujo);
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

  // --- Guardados ------------------------------------------------------------

  /// GET /usuario/guardados: "mis medicamentos".
  Future<List<Guardado>> guardados() async {
    final cuerpo = await _pedir('GET', '/usuario/guardados');
    return (cuerpo as List<dynamic>)
        .map((item) => Guardado.desdeJson(item as Map<String, dynamic>))
        .toList();
  }

  /// POST /usuario/guardados: guarda un medicamento.
  ///
  /// Lanza un [ErrorApi] con `yaExiste` si esa combinacion ya estaba guardada.
  Future<Guardado> guardar({
    String? marca,
    String? droga,
    String? dosis,
  }) async {
    final cuerpo = await _pedir('POST', '/usuario/guardados', json: {
      'marca': marca,
      'droga': droga,
      'dosis': dosis,
    });
    return Guardado.desdeJson(cuerpo as Map<String, dynamic>);
  }

  /// DELETE /usuario/guardados/{id}: saca un medicamento de la lista.
  Future<void> borrarGuardado(int id) =>
      _pedir('DELETE', '/usuario/guardados/$id');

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
      throw const ErrorApi(0, 'El servicio tardó demasiado en responder.');
    } catch (_) {
      throw const ErrorApi(0, 'No se pudo conectar con el servicio.');
    }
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
      default:
        return 'El servicio respondió $codigo.';
    }
  }

  /// Idem para los endpoints de cuenta. El 409 lo interpreta cada pantalla:
  /// significa "email ya registrado" o "ya lo tenes guardado" segun el caso.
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

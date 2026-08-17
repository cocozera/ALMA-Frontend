import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:alma_frontend/modelos/cuenta.dart';
import 'package:alma_frontend/modelos/identificacion.dart';
import 'package:alma_frontend/modelos/sesion.dart';
import 'package:alma_frontend/pantallas/resultado.dart';
import 'package:alma_frontend/servicios/api.dart';
import 'package:alma_frontend/servicios/voz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Contrato con los endpoints que tocan la base de datos. Los JSON son los
/// ejemplos reales de `BD-FRONTEND.md`: si el backend cambia la forma, esto
/// salta aca en vez de en el telefono.
///
/// En vez de simular el cliente HTTP se levanta un servidor de verdad en un
/// puerto libre: asi tambien queda cubierto lo que la app manda (la cabecera
/// con el token, el apellido en el registro), no solo lo que recibe.
void main() {
  // Hace falta para shared_preferences, que va por un canal de plataforma.
  TestWidgetsFlutterBinding.ensureInitialized();
  // Ese mismo binding intercepta las consultas HTTP y contesta 400 a todas.
  // Aca se necesita la pila de verdad: el backend falso es un servidor real.
  setUpAll(() => HttpOverrides.global = null);

  group('parseo de las respuestas', () {
    test('un escaneo del historial', () {
      final escaneo = Escaneo.desdeJson(jsonDecode('''
      {
        "id": 3,
        "fecha": "2026-08-16T17:13:29.455989-03:00",
        "nivel": "parcial",
        "confiable": false,
        "cantidad_imagenes": 1,
        "marca": "ALERCAS",
        "droga": "fexofenadina",
        "dosis": null,
        "campos": [
          {"tipo": "marca", "valor": "ALERCAS", "confianza": 0.977,
           "verificado": true},
          {"tipo": "droga", "valor": "fexofenadina", "confianza": 0.945,
           "verificado": true}
        ]
      }''') as Map<String, dynamic>);

      expect(escaneo.id, 3);
      expect(escaneo.nivel, NivelLectura.parcial);
      expect(escaneo.marca, 'ALERCAS');
      expect(escaneo.dosis, isNull);
      expect(escaneo.hayDatos, isTrue);
      expect(escaneo.fecha?.year, 2026);
      // La dosis no vino en `campos`: no hay motivo para inventar una salvedad.
      expect(escaneo.verificado('dosis'), isTrue);
    });

    test('una dosis leida pero ausente del registro oficial', () {
      final escaneo = Escaneo.desdeJson(jsonDecode('''
      {
        "id": 4, "fecha": "2026-08-16T18:00:00-03:00",
        "nivel": "completo", "confiable": false, "cantidad_imagenes": 1,
        "marca": "TAFIROL FORTE", "droga": "paracetamol", "dosis": "650 mg",
        "campos": [
          {"tipo": "dosis", "valor": "650 mg", "confianza": 1.0,
           "verificado": false}
        ]
      }''') as Map<String, dynamic>);

      expect(escaneo.verificado('dosis'), isFalse);
      // El dato se comunica igual, con la salvedad pegada.
      final texto = textoDeEscaneo(escaneo);
      expect(texto, contains('650 mg'));
      expect(texto, contains('no se pudo confirmar'));
    });

    test('el texto del historial no pide repetir una foto que ya no existe',
        () {
      final escaneo = Escaneo.desdeJson(jsonDecode('''
      {
        "id": 5, "fecha": "2026-08-16T18:05:00-03:00",
        "nivel": "parcial", "confiable": false, "cantidad_imagenes": 1,
        "marca": null, "droga": "mupirocina", "dosis": "2%", "campos": []
      }''') as Map<String, dynamic>);

      final texto = textoDeEscaneo(escaneo);
      expect(texto, contains('mupirocina'));
      expect(texto, isNot(contains('foto')));
      expect(texto, isNot(contains('intentar')));
    });

    test('un guardado y un perfil', () {
      final guardado = Guardado.desdeJson(jsonDecode('''
      {"id": 5, "marca": "IBUPIRAC", "droga": "ibuprofeno", "dosis": "600 mg",
       "creado_en": "2026-08-16T17:20:00-03:00"}''') as Map<String, dynamic>);
      expect(guardado.id, 5);
      expect(textoDeGuardado(guardado), contains('IBUPIRAC'));

      final perfil = Perfil.desdeJson(jsonDecode('''
      {"id": 1, "email": "ramiro@uade.edu.ar", "nombre": "Ramiro",
       "apellido": "Lanci"}''') as Map<String, dynamic>);
      expect(perfil.apellido, 'Lanci');
      expect(perfil.nombreCompleto, 'Ramiro Lanci');
    });

    test('salud avisa si el backend corre sin persistencia', () {
      final apagada = Salud.desdeJson(jsonDecode(
          '{"estado": "ok", "persistencia": false}') as Map<String, dynamic>);
      expect(apagada.persistencia, isFalse);

      // El backend anterior no informaba el campo, y siempre persistia.
      final vieja = Salud.desdeJson(jsonDecode(
          '{"estado": "ok", "clases_clasificador": 12, "umbral_default": 0.5}')
          as Map<String, dynamic>);
      expect(vieja.persistencia, isTrue);
      expect(vieja.clasesClasificador, 12);
    });
  });

  group('lo que la app le manda al backend', () {
    late _Backend backend;

    setUp(() async => backend = await _Backend.arrancar());
    tearDown(() async => backend.cerrar());

    test('con sesion, identificar manda el token: por eso se guarda', () async {
      backend.responder = (_) => _Respuesta(200, {
            'confiable': true,
            'nivel': 'completo',
            'mensaje': 'Es IBUPIRAC, ibuprofeno 600 miligramos.',
            'marca': {'valor': 'IBUPIRAC', 'verificado': true},
            'droga': {'valor': 'ibuprofeno', 'verificado': true},
            'dosis': {'valor': '600 mg', 'verificado': true},
            'alertas': <String>[],
            'advertencias': <String>[],
          });
      final api = AlmaApi(baseUrl: backend.url)..token = 'un-token';

      final resultado =
          await api.identificar([ImagenCaptura(Uint8List.fromList([1, 2, 3]))]);

      expect(resultado.marca?.valor, 'IBUPIRAC');
      expect(backend.autorizacion, 'Bearer un-token');
    });

    test('sin sesion identifica igual, pero sin cabecera', () async {
      backend.responder = (_) => _Respuesta(200, {
            'confiable': false,
            'nivel': 'insuficiente',
            'mensaje': 'No pude leer el envase.',
            'marca': null,
            'droga': null,
            'dosis': null,
            'alertas': <String>[],
            'advertencias': <String>[],
          });
      final api = AlmaApi(baseUrl: backend.url);

      final resultado =
          await api.identificar([ImagenCaptura(Uint8List.fromList([1, 2, 3]))]);

      expect(resultado.hayDatos, isFalse);
      expect(backend.autorizacion, isNull);
    });

    test('el registro manda el apellido, ahora obligatorio', () async {
      backend.responder = (_) => _Respuesta(200, {'access_token': 'abc'});
      final api = AlmaApi(baseUrl: backend.url);

      await api.registrar(
        email: 'ramiro@uade.edu.ar',
        password: 'secreta123',
        nombre: 'Ramiro',
        apellido: 'Lanci',
      );

      expect(backend.cuerpo?['apellido'], 'Lanci');
      expect(backend.cuerpo?['nombre'], 'Ramiro');
    });

    test('guardar dos veces lo mismo se distingue del resto de los errores',
        () async {
      backend.responder = (_) => _Respuesta(409, {'detail': 'ya existe'});
      final api = AlmaApi(baseUrl: backend.url)..token = 'un-token';

      await expectLater(
        api.guardar(marca: 'IBUPIRAC', droga: 'ibuprofeno', dosis: '600 mg'),
        throwsA(isA<ErrorApi>()
            .having((e) => e.yaExiste, 'yaExiste', isTrue)
            .having((e) => e.sesionVencida, 'sesionVencida', isFalse)),
      );
    });

    test('un backend sin base de datos se reconoce por el 503', () async {
      backend.responder = (_) => _Respuesta(503, {'detail': 'sin persistencia'});
      final api = AlmaApi(baseUrl: backend.url)..token = 'un-token';

      await expectLater(
        api.escaneos(),
        throwsA(isA<ErrorApi>()
            .having((e) => e.sinPersistencia, 'sinPersistencia', isTrue)),
      );
    });

    test('un borrado sin cuerpo (204) no se toma como error', () async {
      backend.responder = (_) => _Respuesta(204, null);
      final api = AlmaApi(baseUrl: backend.url)..token = 'un-token';

      await api.vaciarHistorial();
      await api.borrarEscaneo(3);
      expect(backend.autorizacion, 'Bearer un-token');
    });
  });

  group('recordar la sesion', () {
    late _Backend backend;

    setUp(() async {
      backend = await _Backend.arrancar();
      SharedPreferences.setMockInitialValues({});
      Sesion.actual.api = AlmaApi(baseUrl: backend.url);
      await Sesion.actual.cerrar();
    });

    tearDown(() async {
      await Sesion.actual.cerrar();
      backend.cerrar();
    });

    /// Contesta el token al login y el perfil a la consulta siguiente.
    void backendConCuenta() {
      backend.responder = (peticion) => peticion.uri.path == '/usuario/perfil'
          ? _Respuesta(200, {
              'id': 1,
              'email': 'ramiro@uade.edu.ar',
              'nombre': 'Ramiro',
              'apellido': 'Lanci',
            })
          : _Respuesta(200, {'access_token': 'token-de-prueba'});
    }

    test('sin recordar, el token no queda en el dispositivo', () async {
      backendConCuenta();

      await Sesion.actual.iniciar(
        email: 'ramiro@uade.edu.ar',
        password: 'secreta123',
      );

      expect(Sesion.actual.hayCuenta, isTrue);
      expect(Sesion.actual.nombre, 'Ramiro Lanci');
      // La sesion vive mientras la app este abierta, y nada mas.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('alma_token'), isNull);
    });

    test('con recordar, la sesion sobrevive al cierre de la app', () async {
      backendConCuenta();

      await Sesion.actual.iniciar(
        email: 'ramiro@uade.edu.ar',
        password: 'secreta123',
        recordar: true,
      );
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('alma_token'), 'token-de-prueba');

      // Como si se hubiera cerrado y vuelto a abrir la app.
      Sesion.actual.api = AlmaApi(baseUrl: backend.url);
      await Sesion.actual.restaurar();

      expect(Sesion.actual.hayCuenta, isTrue);
      expect(Sesion.actual.api.token, 'token-de-prueba');
    });

    test('cerrar sesion olvida el token recordado', () async {
      backendConCuenta();
      await Sesion.actual.iniciar(
        email: 'ramiro@uade.edu.ar',
        password: 'secreta123',
        recordar: true,
      );

      await Sesion.actual.cerrar();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('alma_token'), isNull);
      expect(Sesion.actual.hayCuenta, isFalse);
      expect(Sesion.actual.api.token, isNull);
    });

    test('un token vencido se descarta sin romper el arranque', () async {
      SharedPreferences.setMockInitialValues({'alma_token': 'token-viejo'});
      backend.responder = (_) => _Respuesta(401, {'detail': 'token vencido'});

      await Sesion.actual.restaurar();

      expect(Sesion.actual.hayCuenta, isFalse);
      expect(Sesion.actual.api.token, isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('alma_token'), isNull);
    });
  });

  group('guardar desde el resultado', () {
    late _Backend backend;

    /// Un resultado completo, que es cuando tiene sentido guardarlo.
    const id = Identificacion(
      confiable: true,
      nivel: NivelLectura.completo,
      mensaje: 'Es IBUPIRAC, ibuprofeno 600 miligramos.',
      marca: Campo(
          valor: 'IBUPIRAC', confianza: 1, textoOcr: '', verificado: true),
      droga: Campo(
          valor: 'ibuprofeno', confianza: 1, textoOcr: '', verificado: true),
      dosis:
          Campo(valor: '600 mg', confianza: 1, textoOcr: '', verificado: true),
      alertas: [],
      advertencias: [],
    );

    setUp(() async {
      backend = await _Backend.arrancar();
      SharedPreferences.setMockInitialValues({});
      Sesion.actual.api = AlmaApi(baseUrl: backend.url);
      await Sesion.actual.cerrar();
    });

    tearDown(() async {
      await Sesion.actual.cerrar();
      backend.cerrar();
    });

    /// Deja la sesion iniciada antes de construir la pantalla.
    ///
    /// Va dentro de `runAsync` a proposito: en un `testWidgets` el reloj es
    /// simulado, y una consulta HTTP de verdad no completaria nunca.
    Future<void> conSesion(WidgetTester tester) async {
      backend.responder = (peticion) => peticion.uri.path == '/usuario/perfil'
          ? _Respuesta(200, {
              'id': 1,
              'email': 'ramiro@uade.edu.ar',
              'nombre': 'Ramiro',
              'apellido': 'Lanci',
            })
          : _Respuesta(200, {'access_token': 'token-de-prueba'});
      await tester.runAsync(() => Sesion.actual
          .iniciar(email: 'ramiro@uade.edu.ar', password: 'secreta123'));
    }

    Future<void> abrir(WidgetTester tester, {bool puedeAgregarFoto = false}) {
      return tester.pumpWidget(MaterialApp(
        home: PantallaResultado(
          identificacion: id,
          puedeAgregarFoto: puedeAgregarFoto,
        ),
      ));
    }

    testWidgets('sin cuenta no se ofrece guardar: no hay donde', (tester) async {
      await abrir(tester);
      await tester.pumpAndSettle();

      expect(find.text('GUARDAR'), findsNothing);
    });

    testWidgets('con cuenta se ofrece guardar', (tester) async {
      await conSesion(tester);
      await abrir(tester);
      await tester.pumpAndSettle();

      expect(find.text('GUARDAR'), findsOneWidget);
    });

    testWidgets('los cinco botones entran en una pantalla chica',
        (tester) async {
      // El caso peor: sesion iniciada, resultado parcial y multi-toma activa.
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await conSesion(tester);

      await abrir(tester, puedeAgregarFoto: true);
      await tester.pumpAndSettle();

      // Un desborde de layout falla el test por si solo; esto fija que ademas
      // las cinco acciones sigan alcanzables.
      expect(find.text('ESCUCHAR DE NUEVO'), findsOneWidget);
      expect(find.text('GUARDAR'), findsOneWidget);
      expect(find.text('AGREGAR OTRA FOTO'), findsOneWidget);
      expect(find.text('VOLVER A ESCANEAR'), findsOneWidget);
      expect(find.text('REPORTAR RESULTADO'), findsOneWidget);
    });
  });
}

/// Lo que el backend falso contesta a una consulta.
class _Respuesta {
  _Respuesta(this.codigo, this.cuerpo);

  final int codigo;

  /// `null` para una respuesta sin cuerpo, como el 204 de los borrados.
  final Object? cuerpo;
}

/// Backend de mentira sobre un puerto libre: registra lo que le llega para
/// poder afirmar sobre lo que la app manda, no solo sobre lo que recibe.
class _Backend {
  _Backend(this._servidor) {
    _servidor.listen(_atender);
  }

  final HttpServer _servidor;

  /// Que contestar. Recibe la peticion para poder responder segun la ruta.
  _Respuesta Function(HttpRequest) responder = (_) => _Respuesta(200, {});

  /// Cabecera Authorization de la ultima consulta, o `null` si no vino.
  String? autorizacion;

  /// Cuerpo JSON de la ultima consulta, si lo tenia.
  Map<String, dynamic>? cuerpo;

  String get url => 'http://${_servidor.address.host}:${_servidor.port}';

  static Future<_Backend> arrancar() async =>
      _Backend(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  Future<void> _atender(HttpRequest peticion) async {
    autorizacion = peticion.headers.value('authorization');
    final bytes = await peticion.fold<List<int>>(
      <int>[],
      (acumulado, trozo) => acumulado..addAll(trozo),
    );
    cuerpo = null;
    if (bytes.isNotEmpty) {
      try {
        // El multipart de /identificar trae binario: se lee tolerante y el
        // jsonDecode se encarga de descartarlo.
        final decodificado = jsonDecode(utf8.decode(bytes, allowMalformed: true));
        if (decodificado is Map<String, dynamic>) cuerpo = decodificado;
      } catch (_) {
        // No era JSON, y para el caso de la foto no hace falta mirarlo.
      }
    }
    final respuesta = responder(peticion);
    peticion.response.statusCode = respuesta.codigo;
    if (respuesta.cuerpo != null) {
      peticion.response.headers.contentType = ContentType.json;
      peticion.response.write(jsonEncode(respuesta.cuerpo));
    }
    await peticion.response.close();
  }

  void cerrar() => _servidor.close(force: true);
}

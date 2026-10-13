import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:alma_frontend/modelos/cuenta.dart';
import 'package:alma_frontend/modelos/identificacion.dart';
import 'package:alma_frontend/modelos/metricas.dart';
import 'package:alma_frontend/modelos/reporte.dart';
import 'package:alma_frontend/modelos/sesion.dart';
import 'package:alma_frontend/pantallas/cuenta.dart';
import 'package:alma_frontend/pantallas/inicio.dart';
import 'package:alma_frontend/pantallas/metricas.dart';
import 'package:alma_frontend/pantallas/reporte.dart';
import 'package:alma_frontend/pantallas/resultado.dart';
import 'package:alma_frontend/servicios/api.dart';
import 'package:alma_frontend/servicios/voz.dart';
import 'package:alma_frontend/widgets/fila_interruptor.dart';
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
      // La unidad se dice entera: un lector leeria "mg" como dos letras.
      expect(texto, contains('650 miligramos'));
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

    test('un escaneo reportado y la identificacion con su id', () {
      final escaneo = Escaneo.desdeJson(jsonDecode('''
      {
        "id": 6, "fecha": "2026-10-01T18:00:00-03:00",
        "nivel": "completo", "confiable": true, "cantidad_imagenes": 1,
        "marca": "IBUPIRAC", "droga": "ibuprofeno", "dosis": "600 mg",
        "campos": [], "texto_ocr": null,
        "reportado_en": "2026-10-01T18:02:00-03:00", "reporte_campo": "dosis"
      }''') as Map<String, dynamic>);
      expect(escaneo.reporte, CampoReporte.dosis);
      expect(escaneo.conReporte(null).reporte, isNull);

      final id = Identificacion.desdeJson(jsonDecode('''
      {"confiable": true, "nivel": "completo", "mensaje": "",
       "alertas": [], "advertencias": [], "escaneo_id": 6}''')
          as Map<String, dynamic>);
      expect(id.escaneoId, 6);

      // Un backend anterior no manda el id: no hay nada que reportar.
      final vieja = Identificacion.desdeJson(jsonDecode('''
      {"confiable": true, "nivel": "completo", "mensaje": "",
       "alertas": [], "advertencias": []}''') as Map<String, dynamic>);
      expect(vieja.escaneoId, isNull);
    });

    test('un perfil', () {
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

    test('un email ya registrado se distingue del resto de los errores',
        () async {
      backend.responder = (_) => _Respuesta(409, {'detail': 'ya existe'});
      final api = AlmaApi(baseUrl: backend.url);

      await expectLater(
        api.registrar(
          email: 'ramiro@uade.edu.ar',
          password: 'secreta123',
          nombre: 'Ramiro',
          apellido: 'Lanci',
        ),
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

    test('el reporte es de un solo toque: siempre "todo"', () async {
      backend.responder = (_) => _Respuesta(204, null);
      final api = AlmaApi(baseUrl: backend.url)..token = 'un-token';

      await api.reportarEscaneo(7);
      expect(backend.metodo, 'POST');
      expect(backend.ruta, '/usuario/escaneos/7/reporte');
      expect(backend.cuerpo, {'campo': 'todo'});

      await api.retirarReporte(7);
      expect(backend.metodo, 'DELETE');
      expect(backend.ruta, '/usuario/escaneos/7/reporte');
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

    void backendConRol(String rol) {
      backend.responder = (peticion) => peticion.uri.path == '/usuario/perfil'
          ? _Respuesta(200, {
              'id': 1,
              'email': 'ramiro@uade.edu.ar',
              'nombre': 'Ramiro',
              'apellido': 'Lanci',
              'rol': rol,
            })
          : _Respuesta(200, {'access_token': 'token-de-prueba'});
    }

    testWidgets('un admin no escucha la voz automática, salvo que la prenda',
        (tester) async {
      final muda = VozMuda();
      voz = muda;
      backendConRol('admin');
      await tester.runAsync(() => Sesion.actual.iniciar(
            email: 'ramiro@uade.edu.ar',
            password: 'secreta123',
          ));
      expect(Sesion.actual.vozAutomatica, isFalse);

      await tester.pumpWidget(MaterialApp(home: Builder(builder: (contexto) {
        return Column(children: [
          TextButton(
            onPressed: () => anunciar(contexto, 'automática', automatico: true),
            child: const Text('auto'),
          ),
          TextButton(
            onPressed: () => anunciar(contexto, 'pedida'),
            child: const Text('escuchar'),
          ),
        ]);
      })));
      await tester.tap(find.text('auto'));
      await tester.tap(find.text('escuchar'));
      // Lo automatico se calla; lo que se pide con "Escuchar" suena igual.
      expect(muda.dicho, ['pedida']);

      await tester.runAsync(
          () => Sesion.actual.cambiarVozAutomatica(prendida: true));
      await tester.tap(find.text('auto'));
      expect(muda.dicho.last, 'automática');
      // Queda recordado para la próxima vez que abra la app.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('alma_voz_automatica_admin'), isTrue);
    });

    testWidgets('la guía de encuadre se ofrece a cualquier cuenta y se recuerda',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      voz = VozMuda();
      backendConRol('usuario');
      await tester.runAsync(() => Sesion.actual.iniciar(
            email: 'ramiro@uade.edu.ar',
            password: 'secreta123',
          ));
      await tester.pumpWidget(const MaterialApp(home: PantallaCuenta()));
      await tester.pumpAndSettle();
      expect(find.text('Guía de encuadre'), findsOneWidget);
      expect(Sesion.actual.guiaEncuadre, isFalse);

      await tester.tap(find.descendant(
        of: find.widgetWithText(FilaInterruptor, 'Guía de encuadre'),
        matching: find.byType(Switch),
      ));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();
      expect(Sesion.actual.guiaEncuadre, isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('alma_guia_encuadre'), isTrue);
      await tester.runAsync(
          () => Sesion.actual.cambiarGuiaEncuadre(prendida: false));
    });

    testWidgets('el interruptor de voz solo aparece para un admin',
        (tester) async {
      // Alta, para que toda la pantalla de cuenta quede a la vista.
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      voz = VozMuda();
      backendConRol('usuario');
      await tester.runAsync(() => Sesion.actual.iniciar(
            email: 'ramiro@uade.edu.ar',
            password: 'secreta123',
          ));
      expect(Sesion.actual.vozAutomatica, isTrue);
      await tester.pumpWidget(const MaterialApp(home: PantallaCuenta()));
      await tester.pumpAndSettle();
      expect(find.text('Voz automática'), findsNothing);

      await tester.runAsync(() => Sesion.actual.cerrar());
      backendConRol('admin');
      await tester.runAsync(() => Sesion.actual.iniciar(
            email: 'ramiro@uade.edu.ar',
            password: 'secreta123',
          ));
      await tester.pumpWidget(const MaterialApp(home: PantallaCuenta()));
      await tester.pumpAndSettle();
      expect(find.text('Voz automática'), findsOneWidget);

      // Tocar el texto no cambia nada: solo responde el interruptor.
      await tester.tap(find.text('Voz automática'));
      await tester.pumpAndSettle();
      expect(Sesion.actual.vozAutomatica, isFalse);

      await tester.tap(find.descendant(
        of: find.widgetWithText(FilaInterruptor, 'Voz automática'),
        matching: find.byType(Switch),
      ));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();
      expect(Sesion.actual.vozAutomatica, isTrue);

      // Al cerrar sesión vuelve a hablar como para cualquier persona.
      await tester.runAsync(() => Sesion.actual.cerrar());
      expect(Sesion.actual.vozAutomatica, isTrue);
    });

    testWidgets('con sesión, Mi cuenta y Mi historial entran sin cartel',
        (tester) async {
      backendConCuenta();
      await tester.runAsync(() => Sesion.actual.iniciar(
            email: 'ramiro@uade.edu.ar',
            password: 'secreta123',
          ));
      await tester.pumpWidget(const MaterialApp(home: PantallaInicio()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mi cuenta'));
      await tester.pumpAndSettle();
      expect(find.text('Tu cuenta necesita una sesión'), findsNothing);
      expect(find.text('El historial necesita una cuenta'), findsNothing);
      expect(find.text('Cerrar sesión'), findsOneWidget);
    });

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

  group('el resultado no ofrece guardar', () {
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

    testWidgets('"mis medicamentos" ya no existe en ningun estado',
        (tester) async {
      await tester.pumpWidget(
          const MaterialApp(home: PantallaResultado(identificacion: id)));
      await tester.pumpAndSettle();

      // El backend eliminó /usuario/guardados: no hay donde guardar nada, ni
      // con sesion iniciada. Este caso evita que el boton vuelva por descuido.
      expect(find.text('GUARDAR'), findsNothing);
      expect(find.text('GUARDADO'), findsNothing);
    });
  });

  group('reportar desde el resultado', () {
    late _Backend backend;

    Identificacion resultado({int? escaneoId}) => Identificacion(
          confiable: true,
          nivel: NivelLectura.completo,
          mensaje: 'Es IBUPIRAC, ibuprofeno 600 miligramos.',
          marca: const Campo(
              valor: 'IBUPIRAC', confianza: 1, textoOcr: '', verificado: true),
          droga: null,
          dosis: null,
          alertas: const [],
          advertencias: const [],
          escaneoId: escaneoId,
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

    testWidgets('sin escaneo guardado explica por que no se puede',
        (tester) async {
      await tester.pumpWidget(
          MaterialApp(home: PantallaResultado(identificacion: resultado())));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reportar'));
      await tester.pumpAndSettle();

      // No abre el dialogo: no habria a que escaneo dirigir el reporte.
      expect(find.text('¿Qué dato estuvo mal?'), findsNothing);
      expect(find.textContaining('hace falta una cuenta'), findsOneWidget);
    });

    testWidgets('un solo toque reporta y aparece el cartel', (tester) async {
      backend.responder = (_) => _Respuesta(204, null);
      Sesion.actual.api.token = 'un-token';
      await tester.pumpWidget(MaterialApp(
          home: PantallaResultado(identificacion: resultado(escaneoId: 9))));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reportar'));
      await _esperarBackend(tester);

      // No se pregunta que dato fallo: se reporta todo de una.
      expect(backend.ruta, '/usuario/escaneos/9/reporte');
      expect(backend.cuerpo, {'campo': 'todo'});
      expect(find.text('Reporte enviado'), findsOneWidget);
      expect(find.text(textoReportado), findsOneWidget);

      await tester.tap(find.text('Aceptar'));
      await tester.pumpAndSettle();
      expect(find.text('Reportado'), findsOneWidget);

      // Al volver a tocarlo se puede retirar.
      await tester.tap(find.text('Reportado'));
      await tester.pumpAndSettle();
      expect(find.text('Ya reportaste este resultado'), findsOneWidget);
      await tester.tap(find.text('Quitar el reporte'));
      await _esperarBackend(tester);

      expect(backend.metodo, 'DELETE');
      expect(find.text('Reportar'), findsOneWidget);
    });

    testWidgets('"Fue sin querer" deshace el reporte', (tester) async {
      backend.responder = (_) => _Respuesta(204, null);
      Sesion.actual.api.token = 'un-token';
      await tester.pumpWidget(MaterialApp(
          home: PantallaResultado(identificacion: resultado(escaneoId: 9))));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reportar'));
      await _esperarBackend(tester);
      await tester.tap(find.text('Fue sin querer'));
      await _esperarBackend(tester);

      expect(backend.metodo, 'DELETE');
      expect(find.text('Reportar'), findsOneWidget);
    });
  });

  group('metricas (solo admin)', () {
    test('el perfil trae el rol', () {
      Perfil perfil(String json) =>
          Perfil.desdeJson(jsonDecode(json) as Map<String, dynamic>);
      const base = '"id": 1, "email": "a@b.com", "nombre": "A", "apellido": "B"';
      expect(perfil('{$base, "rol": "admin"}').esAdmin, isTrue);
      expect(perfil('{$base, "rol": "usuario"}').esAdmin, isFalse);
      // Un backend viejo sin el campo: nadie es admin.
      expect(perfil('{$base}').esAdmin, isFalse);
    });

    test('parsea el tablero', () {
      final m = Metricas.desdeJson(jsonDecode('''
      {
        "periodo": {"desde": null, "hasta": null},
        "total_escaneos": 3,
        "resumen": {"completos_sin_reporte": {"cantidad": 1, "pct": 33.3},
                    "con_reporte": {"cantidad": 1, "pct": 33.3}},
        "lectura": {"por_nivel": {"completo": {"cantidad": 2, "pct": 66.7},
                                  "parcial": {"cantidad": 0, "pct": 0.0},
                                  "insuficiente": {"cantidad": 1, "pct": 33.3}},
                    "confiables_pct": 66.7},
        "por_campo": {"dosis": {"cobertura_pct": 66.7, "confianza_media": 0.91,
                                "verificados_pct": 100.0,
                                "leidos_sin_reporte": {"cantidad": 1, "pct": 33.3}}},
        "reportes": {"total": 1, "pct_sobre_escaneos": 33.3,
                     "por_campo": {"marca": 0, "droga": 0, "dosis": 0, "todo": 1},
                     "por_nivel": {"completo": 1, "parcial": 0, "insuficiente": 0}},
        "confianza_media": {"sin_reporte": 0.95, "con_reporte": null},
        "marcas_mas_reportadas": [{"marca": "IBUPIRAC", "reportes": 1,
                                   "escaneos": 2, "pct": 50.0}],
        "multicaptura": {"imagenes_por_escaneo": 1.33,
                         "imagenes_por_escaneo_completo": 1.5},
        "evolucion_semanal": [{"semana": "2026-10-05", "escaneos": 3,
                               "completos_pct": 66.7, "reportados_pct": 33.3}],
        "advertencia": "Sin reporte no es correcto."
      }''') as Map<String, dynamic>);
      expect(m.totalEscaneos, 3);
      expect(m.completosSinReporte.cantidad, 1);
      expect(m.porNivel['insuficiente']!.cantidad, 1);
      expect(m.porCampo['dosis']!.leidosSinReporte.pct, 33.3);
      expect(m.reportesPorCampo['todo'], 1);
      expect(m.confianzaConReporte, isNull);
      expect(m.marcasMasReportadas.single.marca, 'IBUPIRAC');
      expect(m.evolucionSemanal.single.semana, DateTime(2026, 10, 5));
    });

    test('pide el periodo y el listado de reportes', () async {
      final backend = await _Backend.arrancar();
      addTearDown(backend.cerrar);
      backend.responder = (peticion) => peticion.uri.path == '/metricas'
          ? _Respuesta(200, {'total_escaneos': 0})
          : _Respuesta(200, [
              {
                'id': 4,
                'fecha': '2026-10-09T10:00:00-03:00',
                'reportado_en': '2026-10-09T10:01:00-03:00',
                'reporte_campo': 'todo',
                'nivel': 'completo',
                'confiable': true,
                'cantidad_imagenes': 1,
                'campos': {
                  'marca': {
                    'valor': 'IBUPIRAC',
                    'confianza': 0.9,
                    'verificado': true,
                  },
                },
              },
            ]);
      final api = AlmaApi(baseUrl: backend.url)..token = 'un-token';

      await api.metricas(desde: DateTime(2026, 10, 3));
      expect(backend.ruta, '/metricas');
      expect(backend.consulta, 'desde=2026-10-03');

      final lista = await api.reportesAdmin();
      expect(backend.ruta, '/metricas/reportes');
      expect(backend.consulta, isEmpty);
      expect(lista.single.valores['marca'], 'IBUPIRAC');
    });

    testWidgets('la pantalla muestra el tablero en un equipo chico',
        (tester) async {
      tester.view.physicalSize = const Size(360, 690);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final backend = await tester.runAsync(_Backend.arrancar);
      addTearDown(backend!.cerrar);
      backend.responder = (peticion) => peticion.uri.path == '/metricas'
          ? _Respuesta(200, {
              'total_escaneos': 3,
              'resumen': {
                'completos_sin_reporte': {'cantidad': 1, 'pct': 33.3},
                'con_reporte': {'cantidad': 1, 'pct': 33.3},
              },
              'por_campo': {
                'dosis': {
                  'cobertura_pct': 66.7,
                  'confianza_media': 0.91,
                  'verificados_pct': 100.0,
                  'leidos_sin_reporte': {'cantidad': 1, 'pct': 33.3},
                },
              },
              'marcas_mas_reportadas': [
                {'marca': 'IBUPIRAC', 'reportes': 1, 'escaneos': 2, 'pct': 50.0},
              ],
              'advertencia': 'Sin reporte no es correcto.',
            })
          : _Respuesta(200, []);
      Sesion.actual.api = AlmaApi(baseUrl: backend.url)..token = 'un-token';

      await tester.pumpWidget(const MaterialApp(home: PantallaMetricas()));
      await _esperarBackend(tester);

      expect(find.text('Completos y sin reporte'), findsOneWidget);
      expect(find.text('1 (33.3 %)'), findsWidgets);
      await tester.scrollUntilVisible(find.text('IBUPIRAC'), 200);
      expect(find.text('1 de 2 (50 %)'), findsOneWidget);
    });
  });
}

/// Da tiempo real a la consulta en curso: en las pruebas de pantalla el reloj
/// es simulado, y un servidor de verdad no contesta en tiempo simulado.
Future<void> _esperarBackend(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 60)));
    await tester.pump();
  }
  await tester.pumpAndSettle();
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

  /// Metodo y ruta de la ultima consulta.
  String? metodo;
  String? ruta;

  /// Parametros de la URL de la ultima consulta (`desde=...`).
  String? consulta;

  String get url => 'http://${_servidor.address.host}:${_servidor.port}';

  static Future<_Backend> arrancar() async =>
      _Backend(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  Future<void> _atender(HttpRequest peticion) async {
    autorizacion = peticion.headers.value('authorization');
    metodo = peticion.method;
    ruta = peticion.uri.path;
    consulta = peticion.uri.query;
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

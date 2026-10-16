import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:alma_frontend/modelos/sesion.dart';
import 'package:alma_frontend/pantallas/confirmar_email.dart';
import 'package:alma_frontend/pantallas/crear_cuenta.dart';
import 'package:alma_frontend/servicios/api.dart';
import 'package:alma_frontend/servicios/enlaces_mail.dart';
import 'package:alma_frontend/servicios/voz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Confirmar el email antes de entrar con la cuenta.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => HttpOverrides.global = null);

  late _Backend backend;
  late VozMuda muda;
  late LectorMudo talkback;
  var confirmado = false;

  setUp(() async {
    backend = await _Backend.arrancar();
    confirmado = false;
    backend.responder = (peticion) => switch (peticion.uri.path) {
          '/usuario/perfil' => _Respuesta(200, {
              'id': 1,
              'email': 'ana@example.com',
              'nombre': 'Ana',
              'apellido': 'Pérez',
              'email_confirmado': confirmado,
            }),
          '/auth/registro' ||
          '/auth/login' ||
          '/auth/renovar' =>
            _Respuesta(200, {'access_token': 'token'}),
          _ => _Respuesta(204, null),
        };
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    Sesion.actual.api = AlmaApi(baseUrl: backend.url);
    await Sesion.actual.cerrar();
    muda = VozMuda();
    voz = muda;
    talkback = LectorMudo();
    lector = talkback;
  });

  tearDown(() async {
    await Sesion.actual.cerrar();
    backend.cerrar();
  });

  Future<void> conSesion(WidgetTester tester) => tester.runAsync(() =>
      Sesion.actual.iniciar(email: 'ana@example.com', password: 'secreta123'));

  /// Abre la confirmacion y devuelve como termino.
  Future<Future<bool>> abrir(WidgetTester tester,
      {bool talkBack = false}) async {
    late Future<bool> resultado;
    if (talkBack) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    }
    await tester.pumpWidget(MaterialApp(
      navigatorKey: navegador,
      home: Builder(
        builder: (contexto) => Scaffold(
          body: TextButton(
            onPressed: () => resultado = pedirConfirmacion(contexto),
            child: const Text('abrir'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    return resultado;
  }

  testWidgets('pide confirmar, y al confirmar sigue sola', (tester) async {
    await conSesion(tester);
    expect(Sesion.actual.faltaConfirmar, isTrue);
    final resultado = await abrir(tester);
    expect(find.text('Confirmá tu email'), findsOneWidget);
    expect(find.textContaining('ana@example.com'), findsOneWidget);
    expect(muda.dicho.last, fraseConfirmarEmail('ana@example.com'));
    expect(find.text('Corregir el email'), findsNothing);
    expect(find.textContaining('más tarde'), findsNothing);

    confirmado = true;
    await tester.runAsync(() => Sesion.actual.refrescarPerfil());
    await tester.pumpAndSettle();
    expect(find.text(fraseEmailListo), findsOneWidget);
    expect(muda.dicho.last, fraseEmailListo);

    await tester.tap(find.text('Empezar'));
    await tester.pumpAndSettle();
    expect(await resultado, isTrue);
    expect(Sesion.actual.hayCuenta, isTrue);
  });

  testWidgets('el enlace del mail la confirma sin aviso repetido',
      (tester) async {
    await conSesion(tester);
    final enlaces = StreamController<Uri>();
    escucharEnlaces(enlaces: enlaces.stream);
    addTearDown(enlaces.close);
    await abrir(tester);

    confirmado = true;
    enlaces.add(Uri.parse('https://alma-app.com.ar/cuenta/confirmar?token=t'));
    await _esperarBackend(tester);
    expect(find.text(fraseEmailListo), findsOneWidget);
    expect(find.text(fraseEmailConfirmado), findsNothing);
  });

  testWidgets('reenviar el mail', (tester) async {
    await conSesion(tester);
    await abrir(tester);
    await tester.tap(find.text('Reenviar el mail'));
    await _esperarBackend(tester);
    expect(backend.ruta, '/usuario/confirmacion');
    expect(find.textContaining('te mandamos el mail de nuevo'), findsOneWidget);
  });

  testWidgets('cerrar sale sin cuenta', (tester) async {
    await conSesion(tester);
    final resultado = await abrir(tester);
    await tester.tap(find.bySemanticsLabel(RegExp('^Cerrar. Sale sin cuenta')));
    await _esperarBackend(tester);
    expect(await resultado, isFalse);
    expect(Sesion.actual.hayCuenta, isFalse);
  });

  testWidgets('con TalkBack habla solo TalkBack y el cambio es región viva',
      (tester) async {
    await conSesion(tester);
    await abrir(tester, talkBack: true);
    expect(muda.dicho, isEmpty);
    confirmado = true;
    await tester.runAsync(() => Sesion.actual.refrescarPerfil());
    await tester.pumpAndSettle();
    expect(muda.dicho, isEmpty);
    expect(
      find.ancestor(
        of: find.text(fraseEmailListo),
        matching: find.byWidgetPredicate(
            (w) => w is Semantics && (w.properties.liveRegion ?? false)),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Escuchar la pantalla'));
    await tester.pump();
    expect(talkback.dicho, [fraseEmailListo]);
  });

  testWidgets('cumple las guías de accesibilidad', (tester) async {
    await conSesion(tester);
    await abrir(tester);
    final manejador = tester.ensureSemantics();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    manejador.dispose();
  });

  testWidgets('al crear la cuenta se puede corregir el email', (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: PantallaCrearCuenta()));
    await tester.pumpAndSettle();
    final campos = find.byType(TextField);
    await tester.enterText(campos.at(0), 'Ana');
    await tester.enterText(campos.at(1), 'Pérez');
    await tester.enterText(campos.at(2), 'ana@exmaple.com');
    await tester.enterText(campos.at(3), 'secreta123');
    await tester.tap(find.text('Crear cuenta').last);
    await _esperarBackend(tester);
    expect(find.byType(PantallaConfirmarEmail), findsOneWidget);

    await tester.tap(find.text('Corregir el email'));
    await _esperarBackend(tester);
    expect(backend.ruta, '/usuario/cuenta');
    expect(find.byType(PantallaConfirmarEmail), findsNothing);
    expect(find.text('ana@exmaple.com'), findsOneWidget);
    expect(find.text(textoCorregirEmail), findsOneWidget);
    expect(Sesion.actual.hayCuenta, isFalse);
  });
}

Future<void> _esperarBackend(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 60)));
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

class _Respuesta {
  _Respuesta(this.codigo, this.cuerpo);

  final int codigo;

  final Object? cuerpo;
}

/// Backend falso que registra lo que la app le manda.
class _Backend {
  _Backend(this._servidor) {
    _servidor.listen(_atender);
  }

  final HttpServer _servidor;

  _Respuesta Function(HttpRequest) responder = (_) => _Respuesta(200, {});

  String? ruta;

  String get url => 'http://${_servidor.address.host}:${_servidor.port}';

  static Future<_Backend> arrancar() async =>
      _Backend(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  Future<void> _atender(HttpRequest peticion) async {
    ruta = peticion.uri.path;
    await utf8.decoder.bind(peticion).join();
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

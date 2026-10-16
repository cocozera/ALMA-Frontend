import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:alma_frontend/modelos/sesion.dart';
import 'package:alma_frontend/pantallas/login.dart';
import 'package:alma_frontend/pantallas/nueva_contrasena.dart';
import 'package:alma_frontend/servicios/api.dart';
import 'package:alma_frontend/servicios/enlaces_mail.dart';
import 'package:alma_frontend/servicios/voz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Enlaces de los mails abiertos directo en la app.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => HttpOverrides.global = null);

  test('reconoce solo los enlaces de los mails de ALMA', () {
    final confirmar =
        EnlaceMail.desde(Uri.parse('https://alma-app.com.ar/cuenta/confirmar?token=abc'));
    expect(confirmar?.tipo, TipoEnlace.confirmar);
    expect(confirmar?.token, 'abc');
    final contrasena = EnlaceMail.desde(
        Uri.parse('https://alma-app.com.ar/cuenta/contrasena?token=x-y_z'));
    expect(contrasena?.tipo, TipoEnlace.contrasena);
    expect(contrasena?.token, 'x-y_z');
    expect(EnlaceMail.desde(Uri.parse('https://alma-app.com.ar/cuenta/confirmar')),
        isNull);
    expect(EnlaceMail.desde(Uri.parse('https://alma-app.com.ar/salud?token=a')),
        isNull);
  });

  group('al tocar el enlace del mail', () {
    late _Backend backend;
    late StreamController<Uri> enlaces;
    late VozMuda muda;

    setUp(() async {
      backend = await _Backend.arrancar();
      SharedPreferences.setMockInitialValues({});
      Sesion.actual.api = AlmaApi(baseUrl: backend.url);
      enlaces = StreamController<Uri>();
      escucharEnlaces(enlaces: enlaces.stream);
      muda = VozMuda();
      voz = muda;
    });

    tearDown(() async {
      await enlaces.close();
      backend.cerrar();
    });

    Future<void> abrirApp(WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(
        navigatorKey: navegador,
        home: const Scaffold(body: Text('Inicio')),
      ));
    }

    Future<void> tocar(WidgetTester tester, String ruta) async {
      enlaces.add(Uri.parse('https://alma-app.com.ar$ruta'));
      await _esperarBackend(tester);
    }

    testWidgets('confirmar el email lo hace solo y lo dice', (tester) async {
      backend.responder = (_) => _Respuesta(204, null);
      await abrirApp(tester);
      await tocar(tester, '/cuenta/confirmar?token=abc');
      expect(backend.ruta, '/auth/confirmar');
      expect(backend.cuerpo, {'token': 'abc'});
      expect(find.text(fraseEmailConfirmado), findsOneWidget);
      expect(muda.dicho.last, fraseEmailConfirmado);
    });

    testWidgets('un enlace de confirmar ya usado lo explica', (tester) async {
      backend.responder = (_) => _Respuesta(410, {'detail': 'vencido'});
      await abrirApp(tester);
      await tocar(tester, '/cuenta/confirmar?token=viejo');
      expect(find.text(fraseConfirmacionVencida), findsOneWidget);
    });

    testWidgets('cambiar la contraseña sin salir de la app', (tester) async {
      backend.responder = (peticion) => peticion.uri.path ==
              '/auth/contrasena/vigente'
          ? _Respuesta(200, {'email': 'ana@example.com'})
          : _Respuesta(204, null);
      await abrirApp(tester);
      await tocar(tester, '/cuenta/contrasena?token=abc');
      expect(find.byType(PantallaNuevaContrasena), findsOneWidget);
      expect(muda.dicho.last, startsWith('Nueva contraseña.'));

      await tester.tap(find.text('Guardar la contraseña'));
      await tester.pumpAndSettle();
      expect(backend.ruta, '/auth/contrasena/vigente');
      expect(find.text('La contraseña necesita al menos 6 caracteres.'),
          findsOneWidget);

      await tester.enterText(find.byType(TextField), 'nueva456');
      await tester.tap(find.text('Guardar la contraseña'));
      await _esperarBackend(tester);
      expect(backend.ruta, '/auth/contrasena');
      expect(backend.cuerpo, {'token': 'abc', 'password': 'nueva456'});
      expect(find.text(fraseContrasenaCambiada), findsOneWidget);
      expect(muda.dicho.last, fraseContrasenaCambiada);

      await tester.tap(find.text('Iniciar sesión'));
      await tester.pumpAndSettle();
      expect(find.byType(PantallaLogin), findsOneWidget);
      expect(find.text('ana@example.com'), findsOneWidget);
    });

    testWidgets('un enlace vencido ofrece pedir otro mail', (tester) async {
      backend.responder = (_) => _Respuesta(410, {'detail': 'vencido'});
      await abrirApp(tester);
      await tocar(tester, '/cuenta/contrasena?token=viejo');
      expect(find.text(fraseEnlaceVencido), findsOneWidget);
      expect(find.text('Pedir otro mail'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('con TalkBack lo leen las regiones vivas, sin voz encimada',
        (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      backend.responder = (peticion) => peticion.uri.path ==
              '/auth/contrasena/vigente'
          ? _Respuesta(200, {'email': 'ana@example.com'})
          : _Respuesta(204, null);
      await abrirApp(tester);
      await tocar(tester, '/cuenta/contrasena?token=abc');
      await tester.enterText(find.byType(TextField), 'nueva456');
      await tester.tap(find.text('Guardar la contraseña'));
      await _esperarBackend(tester);
      expect(muda.dicho, isEmpty);
      expect(
        find.ancestor(
          of: find.text(fraseContrasenaCambiada),
          matching: find.byWidgetPredicate(
              (w) => w is Semantics && (w.properties.liveRegion ?? false)),
        ),
        findsOneWidget,
      );
    });

    testWidgets('la pantalla cumple las guías de accesibilidad',
        (tester) async {
      backend.responder = (_) => _Respuesta(200, {'email': 'ana@example.com'});
      await abrirApp(tester);
      await tocar(tester, '/cuenta/contrasena?token=abc');
      final manejador = tester.ensureSemantics();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      manejador.dispose();
    });
  });
}

Future<void> _esperarBackend(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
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

  Map<String, dynamic>? cuerpo;

  String? ruta;

  String get url => 'http://${_servidor.address.host}:${_servidor.port}';

  static Future<_Backend> arrancar() async =>
      _Backend(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  Future<void> _atender(HttpRequest peticion) async {
    ruta = peticion.uri.path;
    final texto = await utf8.decoder.bind(peticion).join();
    cuerpo = texto.isEmpty ? null : jsonDecode(texto) as Map<String, dynamic>;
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

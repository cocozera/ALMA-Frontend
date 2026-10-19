import 'dart:io';

import 'package:alma_frontend/modelos/sesion.dart';
import 'package:alma_frontend/pantallas/confirmar_email.dart';
import 'package:alma_frontend/pantallas/crear_cuenta.dart';
import 'package:alma_frontend/pantallas/cuenta.dart';
import 'package:alma_frontend/pantallas/historial.dart';
import 'package:alma_frontend/pantallas/login.dart';
import 'package:alma_frontend/pantallas/metricas.dart';
import 'package:alma_frontend/pantallas/olvide_contrasena.dart';
import 'package:alma_frontend/servicios/api.dart';
import 'package:alma_frontend/servicios/voz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'apoyo/backend_falso.dart';
import 'apoyo/encima.dart';

/// Mi cuenta e iniciar sesion, con el backend simulado.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => HttpOverrides.global = null);

  late BackendFalso backend;
  late VozMuda muda;
  // Lo que responde cada ruta; lo que falta, 204.
  late Map<String, Respuesta> rutas;

  Map<String, Object?> perfil({String rol = 'usuario', bool confirmado = true}) =>
      {
        'id': 1,
        'email': 'ramiro@uade.edu.ar',
        'nombre': 'Ramiro',
        'apellido': 'Lanci',
        'rol': rol,
        'email_confirmado': confirmado,
      };

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    backend = await BackendFalso.arrancar();
    rutas = {
      'POST /auth/login': Respuesta(200, {'access_token': 'token'}),
      'GET /usuario/perfil': Respuesta(200, perfil()),
      'GET /usuario/escaneos': Respuesta(200, []),
      'GET /metricas': Respuesta(200, {'total_escaneos': 0}),
      'GET /metricas/reportes': Respuesta(200, []),
    };
    backend.responder =
        (p) => rutas['${p.method} ${p.uri.path}'] ?? Respuesta(204);
    Sesion.actual.api = AlmaApi(baseUrl: backend.url);
    await Sesion.actual.cerrar();
    muda = VozMuda();
    voz = muda;
    lector = LectorMudo();
  });

  tearDown(() async {
    await Sesion.actual.cerrar();
    backend.cerrar();
  });

  group('Mi cuenta', () {
    Future<Salida<void>> abrir(WidgetTester tester,
        {String rol = 'usuario'}) async {
      rutas['GET /usuario/perfil'] = Respuesta(200, perfil(rol: rol));
      await tester.runAsync(() => Sesion.actual
          .iniciar(email: 'ramiro@uade.edu.ar', password: 'secreta123'));
      return abrirEncima<void>(tester, const PantallaCuenta());
    }

    testWidgets('muestra los datos del perfil', (tester) async {
      await abrir(tester);
      expect(find.text('Ramiro'), findsOneWidget);
      expect(find.text('Lanci'), findsOneWidget);
      expect(find.text('ramiro@uade.edu.ar'), findsOneWidget);
      expect(find.text('Métricas'), findsNothing);
    });

    testWidgets('cerrar sesión olvida la cuenta y vuelve', (tester) async {
      final salida = await abrir(tester);
      await tester.tap(find.text('Cerrar sesión'));
      await esperarBackend(tester);

      expect(salida.cerrada, isTrue);
      expect(Sesion.actual.hayCuenta, isFalse);
      expect(find.text('Cerraste la sesión.'), findsOneWidget);
      expect(muda.dicho.last, 'Cerraste la sesión.');
    });

    testWidgets('eliminar la cuenta pide confirmación: cancelar no borra',
        (tester) async {
      final salida = await abrir(tester);
      await tester.tap(find.text('Eliminar cuenta'));
      await tester.pumpAndSettle();
      expect(find.text('¿Eliminar la cuenta?'), findsOneWidget);

      await tester.tap(find.text('Cancelar'));
      await esperarBackend(tester);

      expect(backend.pedidos, isNot(contains('DELETE /usuario/cuenta')));
      expect(salida.cerrada, isFalse);
      expect(Sesion.actual.hayCuenta, isTrue);
    });

    testWidgets('eliminar la cuenta la borra, cierra la sesión y vuelve',
        (tester) async {
      final salida = await abrir(tester);
      await tester.tap(find.text('Eliminar cuenta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Eliminar'));
      await esperarBackend(tester);

      expect(backend.pedidos, contains('DELETE /usuario/cuenta'));
      expect(salida.cerrada, isTrue);
      expect(Sesion.actual.hayCuenta, isFalse);
      expect(find.text('Se eliminó tu cuenta y todos tus datos.'),
          findsOneWidget);
    });

    testWidgets('si eliminar falla avisa y la cuenta sigue', (tester) async {
      rutas['DELETE /usuario/cuenta'] =
          Respuesta(500, {'detail': 'No se pudo borrar.'});
      final salida = await abrir(tester);
      await tester.tap(find.text('Eliminar cuenta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Eliminar'));
      await esperarBackend(tester);

      expect(find.text('No se pudo borrar.'), findsOneWidget);
      expect(salida.cerrada, isFalse);
      expect(Sesion.actual.hayCuenta, isTrue);
      // Los botones vuelven a estar habilitados; el aviso tapa el boton.
      tester
          .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
          .removeCurrentSnackBar();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Eliminar cuenta'));
      await tester.pumpAndSettle();
      expect(find.text('¿Eliminar la cuenta?'), findsOneWidget);
    });

    testWidgets('si la sesión ya había vencido lo dice y vuelve',
        (tester) async {
      rutas['DELETE /usuario/cuenta'] = Respuesta(401);
      final salida = await abrir(tester);
      await tester.tap(find.text('Eliminar cuenta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Eliminar'));
      await esperarBackend(tester);

      expect(find.text('Tu sesión ya había vencido.'), findsOneWidget);
      expect(salida.cerrada, isTrue);
      expect(Sesion.actual.hayCuenta, isFalse);
    });

    testWidgets('Mi historial abre el historial', (tester) async {
      await abrir(tester);
      await tester.tap(find.text('Mi historial'));
      await esperarBackend(tester);
      expect(find.byType(PantallaHistorial), findsOneWidget);
      expect(backend.pedidos, contains('GET /usuario/escaneos'));
    });

    testWidgets('un admin ve y abre las métricas', (tester) async {
      await abrir(tester, rol: 'admin');
      await tester.tap(find.text('Métricas'));
      await esperarBackend(tester);
      expect(find.byType(PantallaMetricas), findsOneWidget);
      expect(backend.pedidos, contains('GET /metricas'));
    });

    testWidgets('el botón de volver cierra Mi cuenta', (tester) async {
      final salida = await abrir(tester);
      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();
      expect(salida.cerrada, isTrue);
      expect(Sesion.actual.hayCuenta, isTrue);
    });
  });

  group('Iniciar sesión', () {
    Future<Salida<bool>> abrir(WidgetTester tester, {String email = ''}) =>
        abrirEncima<bool>(tester, PantallaLogin(email: email));

    Future<void> completar(WidgetTester tester, String email, String clave) async {
      await tester.enterText(find.byType(TextField).at(0), email);
      await tester.enterText(find.byType(TextField).at(1), clave);
    }

    testWidgets('sin contraseña avisa y no manda nada', (tester) async {
      await abrir(tester, email: 'ramiro@uade.edu.ar');
      await tester.tap(find.text('Entrar'));
      await tester.pumpAndSettle();

      expect(find.text('Escribí tu contraseña.'), findsOneWidget);
      expect(backend.pedidos, isEmpty);
    });

    testWidgets('Escuchar el formulario dice lo que falta', (tester) async {
      await abrir(tester);
      await completar(tester, 'ramiro@uade.edu.ar', '');
      await tester.tap(find.text('Escuchar el formulario'));
      await tester.pump();
      expect(muda.dicho.last, endsWith('Escribí tu contraseña.'));
    });

    testWidgets('con los datos bien entra, saluda y vuelve con la cuenta',
        (tester) async {
      final salida = await abrir(tester);
      await completar(tester, ' ramiro@uade.edu.ar ', 'secreta123');
      await tester.tap(find.text('Entrar'));
      await esperarBackend(tester);

      expect(backend.pedidos.first, 'POST /auth/login');
      expect(salida.cerrada, isTrue);
      expect(salida.valor, isTrue);
      expect(Sesion.actual.hayCuenta, isTrue);
      expect(muda.dicho, contains('Sesión iniciada. Hola Ramiro Lanci.'));
      // Recuerda la sesion.
      expect(await const FlutterSecureStorage().read(key: 'alma_token'),
          'token');
    });

    testWidgets('el teclado también envía el formulario', (tester) async {
      final salida = await abrir(tester);
      await completar(tester, 'ramiro@uade.edu.ar', 'secreta123');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await esperarBackend(tester);

      expect(salida.valor, isTrue);
    });

    testWidgets('un 401 se explica como datos que no coinciden',
        (tester) async {
      rutas['POST /auth/login'] = Respuesta(401);
      final salida = await abrir(tester);
      await completar(tester, 'ramiro@uade.edu.ar', 'otra');
      await tester.tap(find.text('Entrar'));
      await esperarBackend(tester);

      expect(find.text('El email o la contraseña no coinciden.'),
          findsOneWidget);
      expect(salida.cerrada, isFalse);
      expect(find.text('Entrar'), findsOneWidget);
    });

    testWidgets('otros errores muestran el mensaje del servicio',
        (tester) async {
      rutas['POST /auth/login'] = Respuesta(429);
      await abrir(tester);
      await completar(tester, 'ramiro@uade.edu.ar', 'secreta123');
      await tester.tap(find.text('Entrar'));
      await esperarBackend(tester);

      expect(
          find.text('Demasiados intentos seguidos. Esperá un minuto y volvé a '
              'probar.'),
          findsOneWidget);
    });

    testWidgets('con el email sin confirmar pide confirmarlo', (tester) async {
      rutas['GET /usuario/perfil'] = Respuesta(200, perfil(confirmado: false));
      final salida = await abrir(tester);
      await completar(tester, 'ramiro@uade.edu.ar', 'secreta123');
      await tester.tap(find.text('Entrar'));
      await esperarBackend(tester);

      expect(find.byType(PantallaConfirmarEmail), findsOneWidget);
      expect(salida.cerrada, isFalse);
      expect(muda.dicho, isNot(contains(startsWith('Sesión iniciada'))));
    });

    testWidgets('Olvidé mi contraseña lleva el email escrito', (tester) async {
      await abrir(tester);
      await completar(tester, ' ana@example.com ', '');
      await tester.tap(find.text('Olvidé mi contraseña'));
      await tester.pumpAndSettle();

      final pantalla = tester.widget<PantallaOlvideContrasena>(
          find.byType(PantallaOlvideContrasena));
      expect(pantalla.email, 'ana@example.com');
    });

    testWidgets('Crear una cuenta abre el registro', (tester) async {
      final salida = await abrir(tester);
      await tester.tap(find.text('Crear una cuenta'));
      await tester.pumpAndSettle();
      expect(find.byType(PantallaCrearCuenta), findsOneWidget);

      // Si vuelve sin crearla, el login sigue abierto.
      Navigator.of(tester.element(find.byType(PantallaCrearCuenta))).pop();
      await tester.pumpAndSettle();
      expect(find.byType(PantallaLogin), findsOneWidget);
      expect(salida.cerrada, isFalse);
    });

    testWidgets('si se creó la cuenta, el login se cierra con ella',
        (tester) async {
      final salida = await abrir(tester);
      await tester.tap(find.text('Crear una cuenta'));
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(PantallaCrearCuenta)))
          .pop(true);
      await tester.pumpAndSettle();

      expect(salida.cerrada, isTrue);
      expect(salida.valor, isTrue);
    });
  });
}

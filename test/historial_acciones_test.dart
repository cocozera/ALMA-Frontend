import 'dart:io';

import 'package:alma_frontend/modelos/sesion.dart';
import 'package:alma_frontend/pantallas/historial.dart';
import 'package:alma_frontend/servicios/api.dart';
import 'package:alma_frontend/servicios/estado_servicio.dart';
import 'package:alma_frontend/servicios/voz.dart';
import 'package:alma_frontend/widgets/tarjeta.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'apoyo/backend_falso.dart';

/// Lo que se puede hacer desde el historial: borrar, vaciar, reportar.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => HttpOverrides.global = null);

  test('un dia de este año no repite el año', () {
    expect(diaDe(DateTime(DateTime.now().year, 1, 1, 10)), '1 de enero');
    // El 1 y el 2 de enero se dicen Hoy y Ayer.
  }, skip: DateTime.now().month == 1 && DateTime.now().day <= 2);

  late BackendFalso backend;
  late List<Map<String, Object?>> escaneos;
  late VozMuda muda;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final hoy = DateTime.now().toUtc().toIso8601String();
    escaneos = [
      {'id': 3, 'fecha': hoy, 'nivel': 'completo', 'confiable': true,
       'marca': 'IBUPIRAC', 'droga': 'ibuprofeno', 'dosis': '600 mg',
       'campos': []},
      {'id': 1, 'fecha': hoy, 'nivel': 'completo', 'confiable': true,
       'marca': 'TAFIROL', 'droga': 'paracetamol', 'dosis': '500 mg',
       'reporte_campo': 'todo', 'reportado_en': hoy, 'campos': []},
    ];
    backend = await BackendFalso.arrancar();
    backend.responder = (p) =>
        p.method == 'GET' ? Respuesta(200, escaneos) : Respuesta(204);
    Sesion.actual.api = AlmaApi(baseUrl: backend.url)..token = 'token';
    muda = VozMuda();
    voz = muda;
    lector = LectorMudo();
  });

  tearDown(() => backend.cerrar());

  /// Abre el historial encima de otra pantalla, para poder volver.
  Future<void> abrir(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (contexto) => TextButton(
          onPressed: () => Navigator.of(contexto).push(MaterialPageRoute<void>(
              builder: (_) => const PantallaHistorial())),
          child: const Text('abajo'),
        ),
      ),
    ));
    await tester.tap(find.text('abajo'));
    await esperarBackend(tester);
  }

  Future<void> opcionesDe(WidgetTester tester, String marca) async {
    final tarjeta = find.ancestor(
        of: find.text(marca), matching: find.byType(TarjetaAlma)).first;
    await tester.tap(
        find.descendant(of: tarjeta, matching: find.text('Opciones')));
    await tester.pumpAndSettle();
  }

  testWidgets('al abrir dice cuantos medicamentos hay', (tester) async {
    await abrir(tester);
    expect(muda.dicho, contains('Tenés 2 medicamentos en el historial.'));
  });

  testWidgets('con uno solo lo dice en singular', (tester) async {
    escaneos.removeLast();
    await abrir(tester);
    expect(muda.dicho, contains('Tenés 1 medicamento en el historial.'));
  });

  testWidgets('vacío lo dice y lo muestra', (tester) async {
    escaneos.clear();
    await abrir(tester);
    expect(muda.dicho, contains('Tu historial está vacío.'));
    expect(find.text('Todavía no escaneaste ningún medicamento.'),
        findsOneWidget);
    expect(find.text('Borrar todo el historial'), findsNothing);
  });

  testWidgets('borrar un escaneo pide confirmación y lo saca', (tester) async {
    await abrir(tester);
    await opcionesDe(tester, 'IBUPIRAC');
    expect(find.text('Reportar un error'), findsOneWidget);
    await tester.tap(find.text('Borrar del historial'));
    await tester.pumpAndSettle();
    expect(find.text('¿Borrar IBUPIRAC?'), findsOneWidget);

    await tester.tap(find.text('Borrar'));
    await esperarBackend(tester);

    expect(backend.pedidos, contains('DELETE /usuario/escaneos/3'));
    expect(find.text('IBUPIRAC'), findsNothing);
    expect(find.text('TAFIROL'), findsOneWidget);
    expect(find.text('Se borró IBUPIRAC del historial.'), findsOneWidget);
  });

  testWidgets('cancelar la confirmación no borra nada', (tester) async {
    await abrir(tester);
    await opcionesDe(tester, 'IBUPIRAC');
    await tester.tap(find.text('Borrar del historial'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await esperarBackend(tester);

    expect(backend.pedidos.where((p) => p.startsWith('DELETE')), isEmpty);
    expect(find.text('IBUPIRAC'), findsOneWidget);
  });

  testWidgets('cancelar las opciones no hace nada', (tester) async {
    await abrir(tester);
    await opcionesDe(tester, 'IBUPIRAC');
    await tester.tap(find.text('Cancelar'));
    await esperarBackend(tester);

    expect(backend.pedidos, ['GET /usuario/escaneos']);
    expect(find.text('Reportar un error'), findsNothing);
  });

  testWidgets('vaciar el historial deja la lista vacía', (tester) async {
    await abrir(tester);
    await tester.tap(find.text('Borrar todo el historial'));
    await tester.pumpAndSettle();
    expect(find.text('¿Borrar todo el historial?'), findsOneWidget);
    await tester.tap(find.text('Borrar'));
    await esperarBackend(tester);

    expect(backend.pedidos.last, 'DELETE /usuario/escaneos');
    expect(find.text('Todavía no escaneaste ningún medicamento.'),
        findsOneWidget);
    expect(find.text('Se borró todo tu historial.'), findsOneWidget);
  });

  testWidgets('si el borrado falla avisa y el escaneo queda', (tester) async {
    backend.responder = (p) => p.method == 'GET'
        ? Respuesta(200, escaneos)
        : Respuesta(500, {'detail': 'Falló la base de datos.'});
    await abrir(tester);
    await opcionesDe(tester, 'IBUPIRAC');
    await tester.tap(find.text('Borrar del historial'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Borrar'));
    await esperarBackend(tester);

    expect(find.text('Falló la base de datos.'), findsOneWidget);
    expect(find.text('IBUPIRAC'), findsOneWidget);
  });

  testWidgets('si la sesión venció al borrar, la cierra y lo dice',
      (tester) async {
    backend.responder = (p) =>
        p.method == 'GET' ? Respuesta(200, escaneos) : Respuesta(401);
    await abrir(tester);
    await tester.tap(find.text('Borrar todo el historial'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Borrar'));
    await esperarBackend(tester);

    expect(find.text('Tu sesión venció. Volvé a iniciar sesión.'),
        findsOneWidget);
    expect(Sesion.actual.api.token, isNull);
  });

  testWidgets('reportar marca la tarjeta como reportada', (tester) async {
    await abrir(tester);
    expect(find.text('Reportado como error'), findsOneWidget);
    await opcionesDe(tester, 'IBUPIRAC');
    await tester.tap(find.text('Reportar un error'));
    await esperarBackend(tester);
    expect(find.text('Reporte enviado'), findsOneWidget);
    await tester.tap(find.text('Aceptar'));
    await tester.pumpAndSettle();

    expect(backend.pedidos, contains('POST /usuario/escaneos/3/reporte'));
    expect(find.text('Reportado como error'), findsNWidgets(2));
  });

  testWidgets('en uno reportado, la opción es quitar el reporte',
      (tester) async {
    await abrir(tester);
    await opcionesDe(tester, 'TAFIROL');
    await tester.tap(find.text('Quitar el reporte'));
    await esperarBackend(tester);

    expect(backend.pedidos, contains('DELETE /usuario/escaneos/1/reporte'));
    expect(find.text('Reportado como error'), findsNothing);
    expect(find.text('Se quitó el reporte.'), findsOneWidget);
  });

  testWidgets('si quitar el reporte falla, la tarjeta sigue reportada',
      (tester) async {
    backend.responder = (p) => p.method == 'GET'
        ? Respuesta(200, escaneos)
        : Respuesta(404);
    await abrir(tester);
    await opcionesDe(tester, 'TAFIROL');
    await tester.tap(find.text('Quitar el reporte'));
    await esperarBackend(tester);

    expect(find.text('No se encontró lo que buscabas.'), findsOneWidget);
    expect(find.text('Reportado como error'), findsOneWidget);
  });

  testWidgets('si no carga muestra el error y Reintentar lo vuelve a pedir',
      (tester) async {
    backend.responder = (_) => Respuesta(503);
    await abrir(tester);
    expect(
        find.text('El servicio de cuentas no está disponible en este momento.'),
        findsOneWidget);

    backend.responder = (_) => Respuesta(200, escaneos);
    await tester.tap(find.text('Reintentar'));
    await esperarBackend(tester);

    expect(find.text('IBUPIRAC'), findsOneWidget);
    expect(backend.pedidos, hasLength(2));
  });

  testWidgets('con la sesión vencida lo dice y la cierra', (tester) async {
    backend.responder = (_) => Respuesta(401);
    await abrir(tester);

    expect(find.text('Tu sesión venció. Volvé a iniciar sesión.'),
        findsOneWidget);
    expect(Sesion.actual.api.token, isNull);
  });

  testWidgets('cuando vuelve el servicio recarga solo', (tester) async {
    var responde = false;
    final estado = EstadoServicio(comprobar: () async => responde);
    EstadoServicio.actual = estado;
    addTearDown(() {
      EstadoServicio.actual = null;
      estado.dispose();
    });
    backend.responder = (_) => Respuesta(502);
    await abrir(tester);
    await tester.runAsync(estado.verificar);
    expect(estado.caido, isTrue);
    expect(find.text('Reintentar'), findsOneWidget);

    backend.responder = (_) => Respuesta(200, escaneos);
    responde = true;
    await tester.runAsync(estado.verificar);
    await esperarBackend(tester);

    expect(find.text('IBUPIRAC'), findsOneWidget);
  });

  testWidgets('el botón de volver cierra el historial', (tester) async {
    await abrir(tester);
    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    expect(find.byType(PantallaHistorial), findsNothing);
    expect(find.text('abajo'), findsOneWidget);
  });
}

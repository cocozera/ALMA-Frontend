import 'dart:io';

import 'package:alma_frontend/modelos/sesion.dart';
import 'package:alma_frontend/pantallas/metricas.dart';
import 'package:alma_frontend/servicios/api.dart';
import 'package:alma_frontend/servicios/estado_servicio.dart';
import 'package:alma_frontend/servicios/voz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'apoyo/backend_falso.dart';
import 'apoyo/encima.dart';

/// Tablero de metricas del admin.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => HttpOverrides.global = null);

  late BackendFalso backend;
  late VozMuda muda;
  late Respuesta metricas;
  late Respuesta reportes;
  final consultas = <String>[];

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    consultas.clear();
    metricas = Respuesta(200, {
      'total_escaneos': 4,
      'resumen': {
        'completos_sin_reporte': {'cantidad': 2, 'pct': 50.0},
        'con_reporte': {'cantidad': 2, 'pct': 50.0},
      },
      'reportes': {
        'total': 2,
        'por_campo': {'marca': 0, 'droga': 0, 'dosis': 1, 'todo': 1},
      },
      'evolucion_semanal': [
        {'semana': '2026-09-28', 'escaneos': 1, 'completos_pct': 100.0,
         'reportados_pct': 0.0},
        {'semana': '2026-10-05', 'escaneos': 3, 'completos_pct': 33.3,
         'reportados_pct': 66.7},
      ],
    });
    reportes = Respuesta(200, [
      {
        'id': 4,
        'fecha': '2026-10-09T10:05:00',
        'nivel': 'parcial',
        'campos': {
          'marca': {'valor': 'IBUPIRAC', 'confianza': 0.9},
          'dosis': {'valor': '600 mg', 'confianza': 0.8},
        },
      },
      {'id': 5, 'fecha': '2026-10-08T09:00:00', 'nivel': 'insuficiente',
       'campos': {}},
    ]);
    backend = await BackendFalso.arrancar();
    backend.responder = (p) {
      if (p.uri.path == '/metricas') consultas.add(p.uri.query);
      return p.uri.path == '/metricas' ? metricas : reportes;
    };
    Sesion.actual.api = AlmaApi(baseUrl: backend.url)..token = 'token';
    muda = VozMuda();
    voz = muda;
    lector = LectorMudo();
  });

  tearDown(() => backend.cerrar());

  Future<Salida<void>> abrir(WidgetTester tester) async {
    return abrirEncima<void>(tester, const PantallaMetricas());
  }

  testWidgets('al abrir resume el tablero en voz', (tester) async {
    await abrir(tester);
    expect(muda.dicho.last,
        '4 escaneos. 50 % completos y sin reporte. 50 % con reporte.');
  });

  testWidgets('sin escaneos en el período lo dice', (tester) async {
    metricas = Respuesta(200, {'total_escaneos': 0});
    reportes = Respuesta(200, []);
    await abrir(tester);
    expect(muda.dicho.last, 'No hay escaneos en este período.');
    expect(find.text('Escaneos reportados'), findsNothing);
    expect(find.text('Por semana'), findsNothing);
  });

  testWidgets('muestra los reportes por dato, por semana y cada escaneo',
      (tester) async {
    await abrir(tester);
    // Solo los datos con algun reporte.
    expect(find.text('Sin detalle (un toque)'), findsOneWidget);
    expect(find.text('Marca'), findsNothing);

    await tester.scrollUntilVisible(find.text('Por semana'), 200);
    // La semana mas nueva primero.
    final nueva = tester.getTopLeft(find.text('Semana del 05/10')).dy;
    final vieja = tester.getTopLeft(find.text('Semana del 28/09')).dy;
    expect(nueva, lessThan(vieja));
    expect(find.text('3 · completos 33.3 % · reportados 66.7 %'),
        findsOneWidget);

    await tester.scrollUntilVisible(find.text('Escaneos reportados'), 200);
    await tester.scrollUntilVisible(find.text('Sin datos leídos'), 200);
    expect(find.text('09/10 10:05 · Parcial'), findsOneWidget);
    expect(find.text('IBUPIRAC · 600 mg'), findsOneWidget);
    expect(find.text('08/10 09:00 · Insuficiente'), findsOneWidget);
  });

  testWidgets('elegir 7 días pide desde hace una semana', (tester) async {
    await abrir(tester);
    expect(consultas.single, isEmpty);

    await tester.tap(find.text('7 días'));
    await esperarBackend(tester);

    final desde = DateTime.now().subtract(const Duration(days: 6));
    final dia = desde.toIso8601String().substring(0, 10);
    expect(consultas.last, 'desde=$dia');
    expect(find.bySemanticsLabel('Período: 7 días. Seleccionado.'),
        findsOneWidget);

    // Tocar el mismo período no vuelve a pedir.
    await tester.tap(find.text('7 días'));
    await esperarBackend(tester);
    expect(consultas, hasLength(2));
  });

  testWidgets('si falla muestra el error y Reintentar lo vuelve a pedir',
      (tester) async {
    metricas = Respuesta(403);
    await abrir(tester);
    expect(find.text('No tenés permiso para hacer eso.'), findsOneWidget);

    metricas = Respuesta(200, {'total_escaneos': 1});
    await tester.tap(find.text('Reintentar'));
    await esperarBackend(tester);

    expect(find.text('Resumen'), findsOneWidget);
    expect(find.text('Reintentar'), findsNothing);
  });

  testWidgets('con la sesión vencida lo dice y la cierra', (tester) async {
    metricas = Respuesta(401);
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
    metricas = Respuesta(504);
    await abrir(tester);
    await tester.runAsync(estado.verificar);
    expect(find.text('Reintentar'), findsOneWidget);

    metricas = Respuesta(200, {'total_escaneos': 2});
    responde = true;
    await tester.runAsync(estado.verificar);
    await esperarBackend(tester);

    expect(find.text('Resumen'), findsOneWidget);
  });

  testWidgets('el botón de volver cierra las métricas', (tester) async {
    final salida = await abrir(tester);
    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    expect(salida.cerrada, isTrue);
  });
}

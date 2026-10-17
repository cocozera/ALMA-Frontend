import 'dart:convert';
import 'dart:io';

import 'package:alma_frontend/modelos/sesion.dart';
import 'package:alma_frontend/pantallas/historial.dart';
import 'package:alma_frontend/servicios/api.dart';
import 'package:alma_frontend/servicios/voz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Historial agrupado por dia, simple y accesible.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => HttpOverrides.global = null);

  test('el dia se dice con palabras y la hora aparte', () {
    final ahora = DateTime.now();
    expect(diaDe(ahora), 'Hoy');
    expect(diaDe(ahora.subtract(const Duration(days: 1))), 'Ayer');
    expect(diaDe(DateTime(2024, 10, 14, 8, 5)), '14 de octubre de 2024');
    expect(horaDe(DateTime(2026, 10, 14, 8, 5)), '8:05');
    expect(diaDe(null), 'Sin fecha');
  });

  group('pantalla', () {
    late HttpServer servidor;
    late List<Map<String, Object?>> escaneos;

    setUp(() async {
      final ahora = DateTime.now();
      String hace(int dias) =>
          ahora.subtract(Duration(days: dias)).toUtc().toIso8601String();
      escaneos = [
        {'id': 3, 'fecha': hace(0), 'nivel': 'completo', 'confiable': true,
         'marca': 'IBUPIRAC', 'droga': 'ibuprofeno', 'dosis': '600 mg', 'campos': []},
        {'id': 2, 'fecha': hace(0), 'nivel': 'parcial', 'confiable': false,
         'marca': 'ALERCAS', 'droga': 'fexofenadina', 'dosis': null, 'campos': []},
        {'id': 1, 'fecha': hace(1), 'nivel': 'completo', 'confiable': true,
         'marca': 'TAFIROL', 'droga': 'paracetamol', 'dosis': '500 mg',
         'reporte_campo': 'todo', 'reportado_en': hace(1), 'campos': []},
      ];
      servidor = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      servidor.listen((p) async {
        await utf8.decoder.bind(p).join();
        p.response.headers.contentType = ContentType.json;
        p.response.write(jsonEncode(escaneos));
        await p.response.close();
      });
      Sesion.actual.api = AlmaApi(
          baseUrl: 'http://${servidor.address.host}:${servidor.port}')
        ..token = 'token';
      voz = VozMuda();
      lector = LectorMudo();
    });

    tearDown(() => servidor.close(force: true));

    Future<void> abrir(WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: PantallaHistorial()));
      for (var i = 0; i < 8; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 60)));
        await tester.pump();
      }
      await tester.pumpAndSettle();
    }

    testWidgets('un encabezado por dia, que TalkBack reconoce', (tester) async {
      final manejador = tester.ensureSemantics();
      await abrir(tester);
      expect(find.text('Hoy'), findsOneWidget);
      expect(find.text('Ayer'), findsOneWidget);
      final hoy = tester.getSemantics(find.text('Hoy'));
      expect(hoy.flagsCollection.isHeader, isTrue);
      manejador.dispose();
    });

    testWidgets('cada dato en su renglon y botones con palabra', (tester) async {
      await abrir(tester);
      expect(find.text('Dosis: 600 mg', findRichText: true), findsOneWidget);
      expect(find.text('Principio activo: ibuprofeno', findRichText: true),
          findsOneWidget);
      expect(find.text('Escuchar'), findsNWidgets(3));
      expect(find.text('Opciones'), findsNWidgets(3));
      expect(find.text('Reportado como error'), findsOneWidget);
      expect(find.byIcon(Icons.flag_outlined), findsOneWidget);
    });

    testWidgets('con TalkBack, Escuchar lo dice TalkBack', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await abrir(tester);
      await tester.tap(find.text('Escuchar').first);
      await tester.pump();
      expect((voz as VozMuda).dicho, isEmpty);
      expect((lector as LectorMudo).dicho.single, contains('IBUPIRAC'));
    });

    testWidgets('cumple las guías de accesibilidad', (tester) async {
      final manejador = tester.ensureSemantics();
      await abrir(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      manejador.dispose();
    });
  });
}

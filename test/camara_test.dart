import 'dart:async';

import 'package:alma_frontend/modelos/sesion.dart';
import 'package:alma_frontend/pantallas/captura.dart';
import 'package:alma_frontend/servicios/api.dart';
import 'package:alma_frontend/servicios/voz.dart';
import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Camara simulada que anota en orden lo que le piden.
class _CamaraFalsa extends CameraPlatform {
  final List<String> pasos = [];

  @override
  Future<List<CameraDescription>> availableCameras() async => const [
        CameraDescription(
            name: '0',
            lensDirection: CameraLensDirection.back,
            sensorOrientation: 90),
      ];
  @override
  Future<int> createCameraWithSettings(
          CameraDescription d, MediaSettings s) async =>
      1;
  @override
  Future<void> initializeCamera(int id,
      {ImageFormatGroup imageFormatGroup = ImageFormatGroup.unknown}) async {}
  @override
  Stream<CameraInitializedEvent> onCameraInitialized(int id) => Stream.value(
      const CameraInitializedEvent(1, 1280, 720, ExposureMode.auto, true,
          FocusMode.auto, true));
  @override
  Stream<CameraErrorEvent> onCameraError(int id) =>
      StreamController<CameraErrorEvent>().stream;
  @override
  Stream<CameraClosingEvent> onCameraClosing(int id) =>
      StreamController<CameraClosingEvent>().stream;
  @override
  Stream<DeviceOrientationChangedEvent> onDeviceOrientationChanged() =>
      const Stream.empty();
  @override
  Stream<CameraImageData> onStreamedFrameAvailable(int id,
          {CameraImageStreamOptions? options}) =>
      const Stream.empty();
  @override
  Future<void> setFocusMode(int id, FocusMode mode) async => pasos.add('foco $mode');
  @override
  Future<void> setExposureMode(int id, ExposureMode mode) async {}
  @override
  Future<void> setFlashMode(int id, FlashMode mode) async {}
  @override
  Future<double> getMinZoomLevel(int id) async => 1;
  @override
  Future<double> getMaxZoomLevel(int id) async => 4;
  @override
  Future<XFile> takePicture(int id) async {
    pasos.add('foto');
    return XFile.fromData(Uint8List.fromList(List.filled(64, 1)),
        name: 'foto.jpg', mimeType: 'image/jpeg');
  }
  @override
  Future<void> pausePreview(int id) async => pasos.add('congelar');
  @override
  Future<void> resumePreview(int id) async => pasos.add('reanudar');
  @override
  Widget buildPreview(int id) => const ColoredBox(color: Colors.black);
  @override
  Future<void> dispose(int id) async {}
}

void main() {
  setUp(() {
    voz = VozMuda();
    reiniciarGuiaCamara();
  });

  test('la guía completa la primera vez, después solo "Cámara lista"', () {
    expect(textoAperturaCamara(primeraVez: true),
        contains('Apuntá al frente de la caja'));
    expect(textoAperturaCamara(primeraVez: true), contains('Sacar la foto'));
    expect(textoAperturaCamara(primeraVez: false), 'Cámara lista.');
  });

  test('con encuadre automático la apertura dice que la foto sale sola', () {
    final texto = textoAperturaCamara(primeraVez: true, automatico: true);
    expect(texto, contains('se saca sola'));
    expect(texto, isNot(contains('Sacar la foto')));
    expect(textoAperturaCamara(primeraVez: false, automatico: true),
        'Cámara lista.');
  });

  test('el zoom se dice en palabras', () {
    expect(textoZoom(1), 'Sin zoom');
    expect(textoZoom(1.5), 'Zoom de 1,5 veces');
    expect(textoZoom(2, minimo: 2), 'Sin zoom');
  });

  testWidgets('la pantalla cumple las guías de accesibilidad', (tester) async {
    final manejador = tester.ensureSemantics();
    await tester.pumpWidget(const MaterialApp(home: PantallaCaptura()));
    await tester.pump(const Duration(milliseconds: 100));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    manejador.dispose();
  });

  testWidgets('el visor ya no saca la foto y explica sus gestos a TalkBack',
      (tester) async {
    final manejador = tester.ensureSemantics();
    await tester.pumpWidget(const MaterialApp(home: PantallaCaptura()));
    await tester.pump(const Duration(milliseconds: 100));

    final visor = find.semantics.byLabel(RegExp('Visor de la cámara'));
    expect(visor, findsOne);
    final nodo = visor.evaluate().single;
    expect(nodo.label, contains('enfocar'));
    expect(nodo.label, contains('acercar o alejar'));
    expect(nodo.label, isNot(startsWith('Sacar la foto')));
    expect(find.semantics.byLabel(RegExp('^Sacar la foto')), findsOne);
    expect(find.semantics.byLabel(RegExp('^Linterna')), findsNothing);
    manejador.dispose();
  });

  for (final tam in const [Size(800, 600), Size(360, 640), Size(320, 568)]) {
    testWidgets('entra sin cortarse en ${tam.width.toInt()} x ${tam.height.toInt()}',
        (tester) async {
      tester.view.physicalSize = tam;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: PantallaCaptura()));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      expect(find.text('Sacar la foto'), findsOneWidget);
    });
  }

  testWidgets('al sacar la foto el visor se congela, vibra y lo avisa',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final camara = _CamaraFalsa();
    CameraPlatform.instance = camara;
    final muda = VozMuda();
    voz = muda;
    final vibraciones = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform, (llamada) async {
      if (llamada.method == 'HapticFeedback.vibrate') {
        vibraciones.add('${llamada.arguments}');
      }
      return null;
    });
    // Sin servidor: la identificacion falla y la camara vuelve a andar.
    Sesion.actual.api = AlmaApi(baseUrl: 'http://127.0.0.1:9');
    await tester.pumpWidget(const MaterialApp(home: PantallaCaptura()));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump();
    await tester.tap(find.text('Sacar la foto'));
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 500));
    }
    final foto = camara.pasos.indexOf('foto');
    expect(foto, greaterThanOrEqualTo(0));
    expect(camara.pasos.elementAt(foto + 1), 'congelar');
    // Trabar el foco antes de la foto tardaba segundos en telefonos economicos.
    expect(camara.pasos.take(foto), isNot(contains('foco ${FocusMode.locked}')));
    expect(camara.pasos, contains('reanudar'));
    expect(camara.pasos.indexOf('reanudar'), greaterThan(foto));
    expect(muda.dicho, contains(fraseFotoSacada));
    expect(vibraciones, contains('HapticFeedbackType.heavyImpact'));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 20));
  });

  testWidgets('lo elegido con Auto se mantiene al volver a la cámara',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    CameraPlatform.instance = _CamaraFalsa();
    Sesion.actual.fotoAutomatica = true;
    Sesion.actual.avisoGuiaPendiente = false;
    // El reconocedor de texto es nativo: en las pruebas no hace nada.
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('google_mlkit_text_recognizer'), (_) async => null);
    final manejador = tester.ensureSemantics();
    Future<void> abrir() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: PantallaCaptura()));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pump();
    }

    await abrir();
    expect(find.semantics.byLabel(RegExp('^Encuadre automático prendido')),
        findsOne);
    await tester.tap(find.text('Auto'));
    await tester.pump();
    expect(Sesion.actual.fotoAutomatica, isFalse);

    await abrir();
    expect(find.semantics.byLabel(RegExp('^Encuadre automático apagado')),
        findsOne);
    manejador.dispose();
    Sesion.actual.fotoAutomatica = true;
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}

import 'package:alma_frontend/modelos/identificacion.dart';
import 'package:alma_frontend/modelos/sesion.dart';
import 'package:alma_frontend/pantallas/resultado.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Cubre el recorrido de varias tomas del mismo envase: la pantalla de
/// resultado ofrece sumar una foto, y el historial no duplica la caja.
void main() {
  Campo campo(String? valor) =>
      Campo(valor: valor, confianza: 1, textoOcr: '', verificado: true);

  Identificacion identificacion({
    required NivelLectura nivel,
    String? marca,
    String? droga,
  }) {
    return Identificacion(
      confiable: false,
      nivel: nivel,
      mensaje: 'Es ${droga ?? 'algo'}.',
      marca: campo(marca),
      droga: campo(droga),
      dosis: campo('600 mg'),
      alertas: const [],
      advertencias: const [],
    );
  }

  /// Abre el resultado. [alCerrar] recibe lo que la pantalla contesta al
  /// cerrarse: es el dato con el que la captura decide si conserva las tomas.
  Future<void> abrir(
    WidgetTester tester,
    Identificacion id, {
    required bool puedeAgregarFoto,
    void Function(bool?)? alCerrar,
  }) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (contexto) => ElevatedButton(
          onPressed: () async {
            final respuesta = await Navigator.of(contexto).push<bool>(
              MaterialPageRoute<bool>(
                builder: (_) => PantallaResultado(
                  identificacion: id,
                  puedeAgregarFoto: puedeAgregarFoto,
                ),
              ),
            );
            alCerrar?.call(respuesta);
          },
          child: const Text('abrir'),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  testWidgets('un resultado parcial ofrece sumar otra foto', (tester) async {
    final id = identificacion(nivel: NivelLectura.parcial, droga: 'ibuprofeno');
    await abrir(tester, id, puedeAgregarFoto: true);

    expect(find.text('AGREGAR OTRA FOTO'), findsOneWidget);
    expect(find.text('VOLVER A ESCANEAR'), findsOneWidget);
  });

  testWidgets('agregar otra foto pide conservar las tomas anteriores',
      (tester) async {
    bool? respuesta;
    var cerrado = false;
    await abrir(
      tester,
      identificacion(nivel: NivelLectura.parcial, droga: 'ibuprofeno'),
      puedeAgregarFoto: true,
      alCerrar: (valor) {
        respuesta = valor;
        cerrado = true;
      },
    );

    await tester.tap(find.text('AGREGAR OTRA FOTO'));
    await tester.pumpAndSettle();

    expect(cerrado, isTrue);
    expect(respuesta, isTrue);
  });

  testWidgets('volver a escanear descarta las tomas anteriores',
      (tester) async {
    bool? respuesta;
    var cerrado = false;
    await abrir(
      tester,
      identificacion(nivel: NivelLectura.parcial, droga: 'ibuprofeno'),
      puedeAgregarFoto: true,
      alCerrar: (valor) {
        respuesta = valor;
        cerrado = true;
      },
    );

    await tester.tap(find.text('VOLVER A ESCANEAR'));
    await tester.pumpAndSettle();

    expect(cerrado, isTrue);
    // Cualquier cosa que no sea `true` hace que la captura empiece de cero.
    expect(respuesta, isNot(isTrue));
  });

  testWidgets('un resultado completo no ofrece sumar fotos', (tester) async {
    final id = identificacion(
        nivel: NivelLectura.completo, marca: 'IBUPIRAC', droga: 'ibuprofeno');
    await abrir(tester, id, puedeAgregarFoto: false);

    expect(find.text('AGREGAR OTRA FOTO'), findsNothing);
    expect(find.text('VOLVER A ESCANEAR'), findsOneWidget);
  });

  testWidgets('los cuatro botones entran en una pantalla chica',
      (tester) async {
    // Un equipo modesto y con el texto del sistema agrandado: el caso peor.
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final id = Identificacion(
      confiable: false,
      nivel: NivelLectura.parcial,
      mensaje: 'Es ibuprofeno 600 miligramos. No pude leer la marca.',
      marca: campo(null),
      droga: campo('ibuprofeno'),
      dosis: campo('600 mg'),
      alertas: const ['No se pudo leer la marca con claridad, volvé a intentar'],
      advertencias: const ['La dosis leída no figura en el registro oficial'],
    );
    await abrir(tester, id, puedeAgregarFoto: true);

    // Un desborde de layout falla el test por si solo; esto fija que ademas
    // las cuatro acciones sigan alcanzables.
    expect(find.text('ESCUCHAR DE NUEVO'), findsOneWidget);
    expect(find.text('AGREGAR OTRA FOTO'), findsOneWidget);
    expect(find.text('VOLVER A ESCANEAR'), findsOneWidget);
    expect(find.text('REPORTAR RESULTADO'), findsOneWidget);
  });

  test('la segunda lectura del mismo envase no duplica el historial', () {
    final sesion = Sesion.actual;
    sesion.eliminarCuenta();

    sesion.registrar(
        identificacion(nivel: NivelLectura.parcial, droga: 'ibuprofeno'));
    expect(sesion.historial, hasLength(1));

    sesion.registrar(
      identificacion(
          nivel: NivelLectura.completo,
          marca: 'IBUPIRAC',
          droga: 'ibuprofeno'),
      reemplaza: true,
    );

    expect(sesion.historial, hasLength(1));
    expect(sesion.historial.first.marca?.valor, 'IBUPIRAC');
    sesion.eliminarCuenta();
  });

  test('sin datos leidos no se registra ni se pisa lo anterior', () {
    final sesion = Sesion.actual;
    sesion.eliminarCuenta();
    sesion.registrar(
        identificacion(nivel: NivelLectura.parcial, droga: 'ibuprofeno'));

    const vacia = Identificacion(
      confiable: false,
      nivel: NivelLectura.insuficiente,
      mensaje: 'No pude leer el envase.',
      marca: null,
      droga: null,
      dosis: null,
      alertas: [],
      advertencias: [],
    );
    sesion.registrar(vacia, reemplaza: true);

    expect(sesion.historial, hasLength(1));
    expect(sesion.historial.first.droga?.valor, 'ibuprofeno');
    sesion.eliminarCuenta();
  });
}

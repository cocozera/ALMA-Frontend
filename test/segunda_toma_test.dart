import 'package:alma_frontend/modelos/identificacion.dart';
import 'package:alma_frontend/pantallas/resultado.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Cubre la pantalla de resultado: el recorrido de varias tomas del mismo
/// envase, y que los cuatro estados de lectura se encabecen como corresponde.
void main() {
  Campo campo(String? valor, {bool verificado = true}) =>
      Campo(valor: valor, confianza: 1, textoOcr: '', verificado: verificado);

  Identificacion identificacion({
    required NivelLectura nivel,
    String? marca,
    String? droga,
    bool confiable = false,
  }) {
    return Identificacion(
      confiable: confiable,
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

    expect(find.text('Otra foto'), findsOneWidget);
    expect(find.text('Escanear'), findsOneWidget);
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

    await tester.tap(find.text('Otra foto'));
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

    await tester.tap(find.text('Escanear'));
    await tester.pumpAndSettle();

    expect(cerrado, isTrue);
    // Cualquier cosa que no sea `true` hace que la captura empiece de cero.
    expect(respuesta, isNot(isTrue));
  });

  testWidgets('un resultado completo no ofrece sumar fotos', (tester) async {
    final id = identificacion(
        nivel: NivelLectura.completo, marca: 'IBUPIRAC', droga: 'ibuprofeno');
    await abrir(tester, id, puedeAgregarFoto: false);

    expect(find.text('Otra foto'), findsNothing);
    expect(find.text('Escanear'), findsOneWidget);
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
    expect(find.text('Escuchar otra vez'), findsOneWidget);
    expect(find.text('Otra foto'), findsOneWidget);
    expect(find.text('Escanear'), findsOneWidget);
    expect(find.text('Reportar'), findsOneWidget);

    // Los tres de la fila se reparten el ancho por igual y en un solo
    // renglon. Sin esto no se detecta que uno quede aplastado: no desborda,
    // pero el texto se parte letra por letra.
    double ancho(String t) => tester.getSize(find.ancestor(
          of: find.text(t),
          matching: find.byType(ElevatedButton),
        )).width;
    final anchos = ['Otra foto', 'Escanear', 'Reportar'].map(ancho).toList();
    for (final a in anchos) {
      expect(a, closeTo(anchos.first, 1));
      expect(a, greaterThan(60));
    }
    for (final t in ['Otra foto', 'Escanear', 'Reportar']) {
      final r = tester.renderObject<RenderBox>(find.text(t));
      expect(r.size.width, lessThanOrEqualTo(ancho(t)));
    }
  });

  group('los cuatro estados de lectura se encabezan distinto', () {
    testWidgets('completo y confiable: reconocido', (tester) async {
      await abrir(
        tester,
        identificacion(
          nivel: NivelLectura.completo,
          marca: 'IBUPIRAC',
          droga: 'ibuprofeno',
          confiable: true,
        ),
        puedeAgregarFoto: false,
      );

      expect(find.text('Medicamento reconocido'), findsOneWidget);
    });

    testWidgets('completo con la dosis sin verificar: sin confirmar',
        (tester) async {
      final id = Identificacion(
        confiable: false,
        nivel: NivelLectura.completo,
        mensaje: 'Es TAFIROL FORTE, paracetamol 650 miligramos.',
        marca: campo('TAFIROL FORTE'),
        droga: campo('paracetamol'),
        dosis: campo('650 mg', verificado: false),
        alertas: const [],
        advertencias: const ['La dosis leída no figura en el registro oficial'],
      );
      await abrir(tester, id, puedeAgregarFoto: false);

      expect(find.text('Reconocido, sin confirmar'), findsOneWidget);
      // La salvedad tiene que estar a la vista, no solo en la voz.
      expect(find.text('Sin confirmar en el registro oficial'), findsOneWidget);
    });

    testWidgets('parcial: lectura incompleta', (tester) async {
      await abrir(
        tester,
        identificacion(nivel: NivelLectura.parcial, droga: 'mupirocina'),
        puedeAgregarFoto: false,
      );

      expect(find.text('Lectura incompleta'), findsOneWidget);
      // El campo que falta se dice, en vez de dejar el lugar vacio.
      expect(find.text('No se pudo leer'), findsOneWidget);
    });

    testWidgets('insuficiente: no se pudo leer el envase', (tester) async {
      final id = Identificacion(
        confiable: false,
        nivel: NivelLectura.insuficiente,
        mensaje: 'No pude leer el envase. Probá de nuevo enfocando el frente.',
        marca: null,
        droga: null,
        dosis: null,
        alertas: const ['No se encontró marca en el texto'],
        advertencias: const [],
      );
      await abrir(tester, id, puedeAgregarFoto: false);

      expect(find.text('No pude leer el envase'), findsOneWidget);
      // Sin nada leido no hay resultado que reportar como erroneo.
      final reportar = tester.widget<ElevatedButton>(
        find.ancestor(
          of: find.text('Reportar'),
          matching: find.byType(ElevatedButton),
        ),
      );
      expect(reportar.onPressed, isNull);
    });

    testWidgets('el titulo que manda el backend tiene prioridad',
        (tester) async {
      // La redaccion la define el backend: si manda un titulo, se usa ese.
      final id = Identificacion(
        confiable: true,
        nivel: NivelLectura.completo,
        tituloEstado: 'Redacción nueva del backend',
        mensaje: 'Es IBUPIRAC.',
        marca: campo('IBUPIRAC'),
        droga: campo('ibuprofeno'),
        dosis: campo('600 mg'),
        alertas: const [],
        advertencias: const [],
      );
      await abrir(tester, id, puedeAgregarFoto: false);

      expect(find.text('Redacción nueva del backend'), findsOneWidget);
      expect(find.text('Medicamento reconocido'), findsNothing);
    });
  });

  // Los dos casos de historial en memoria que habia aca se fueron con la
  // conexion a la base: el historial lo guarda el backend al recibir el token,
  // y la app ya no lleva una copia propia. Lo que los reemplaza esta en
  // `cuenta_test.dart`: que el token viaje en /identificar es justamente lo
  // que hace que el escaneo quede guardado.
}

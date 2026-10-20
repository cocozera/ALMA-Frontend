import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'backend_falso.dart';

/// Lo que devolvio la pantalla al cerrarse.
class Salida<T> {
  bool cerrada = false;
  T? valor;
}

/// Abre la pantalla encima de otra, para ver como vuelve y con que.
Future<Salida<T>> abrirEncima<T>(WidgetTester tester, Widget pantalla) async {
  tester.view.physicalSize = const Size(800, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final salida = Salida<T>();
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (contexto) => TextButton(
          onPressed: () async {
            salida.valor = await Navigator.of(contexto)
                .push<T>(MaterialPageRoute<T>(builder: (_) => pantalla));
            salida.cerrada = true;
          },
          child: const Text('abajo'),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('abajo'));
  // Primero espera de verdad lo que la pantalla pida al abrirse.
  await esperarBackend(tester);
  return salida;
}

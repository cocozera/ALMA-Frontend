import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Respuesta del backend falso.
class Respuesta {
  Respuesta(this.codigo, [this.cuerpo]);

  final int codigo;

  final Object? cuerpo;
}

/// Backend falso que anota cada pedido y responde lo que se le diga.
class BackendFalso {
  BackendFalso._(this._servidor) {
    _servidor.listen(_atender);
  }

  final HttpServer _servidor;

  Respuesta Function(HttpRequest) responder = (_) => Respuesta(200, {});

  /// Cada pedido como 'METODO /ruta'.
  final List<String> pedidos = [];

  String get url => 'http://${_servidor.address.host}:${_servidor.port}';

  static Future<BackendFalso> arrancar() async =>
      BackendFalso._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  Future<void> _atender(HttpRequest peticion) async {
    pedidos.add('${peticion.method} ${peticion.uri.path}');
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

/// Espera real para que termine la consulta en curso.
Future<void> esperarBackend(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 60)));
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

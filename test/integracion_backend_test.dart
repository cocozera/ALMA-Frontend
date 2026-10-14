@Tags(['integracion'])
library;

import 'dart:io';

import 'package:alma_frontend/servicios/api.dart';
import 'package:flutter_test/flutter_test.dart';

/// Recorrido contra el backend real.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const url = 'http://127.0.0.1:8000';
  final sufijo = DateTime.now().millisecondsSinceEpoch;
  final email = 'prueba$sufijo@uade.edu.ar';
  final api = AlmaApi(baseUrl: url);
  Salud? salud;

  setUpAll(() async {
    HttpOverrides.global = null;
    try {
      salud = await AlmaApi(baseUrl: url).salud();
    } on ErrorApi {
      salud = null;
    }
  });

  /// Si no hay backend con base, se saltea.
  bool sinBackend() {
    final estado = salud;
    if (estado == null) {
      markTestSkipped('Backend apagado: se omite la prueba de integración.');
      return true;
    }
    if (!estado.persistencia) {
      markTestSkipped('Backend con ALMA_PERSISTIR=0: no hay base que probar.');
      return true;
    }
    return false;
  }

  test('recorrido de cuenta contra el backend real', () async {
    if (sinBackend()) return;

    api.token = await api.registrar(
      email: email,
      password: 'secreta123',
      nombre: 'Prueba',
      apellido: 'Integracion',
    );
    expect(api.token, isNotEmpty);

    final perfil = await api.perfil();
    expect(perfil.email, email);
    expect(perfil.apellido, 'Integracion');

    final otro = AlmaApi(baseUrl: url);
    await expectLater(
      otro.registrar(
        email: email,
        password: 'secreta123',
        nombre: 'Otro',
        apellido: 'Distinto',
      ),
      throwsA(isA<ErrorApi>().having((e) => e.yaExiste, 'yaExiste', isTrue)),
    );

    final token = await api.iniciarSesion(
      email: email.toUpperCase(),
      password: 'secreta123',
    );
    expect(token, isNotEmpty);

    expect(await api.escaneos(), isEmpty);
    await api.vaciarHistorial();

    await api.eliminarCuenta();
    await expectLater(
      api.perfil(),
      throwsA(isA<ErrorApi>()
          .having((e) => e.sesionVencida, 'sesionVencida', isTrue)),
    );
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('los endpoints de "mis medicamentos" ya no existen', () async {
    if (sinBackend()) return;
    final cliente = HttpClient();
    try {
      for (final ruta in ['/usuario/guardados', '/usuario/preferencias']) {
        final respuesta = await (await cliente.getUrl(Uri.parse('$url$ruta')))
            .close();
        expect(respuesta.statusCode, 404, reason: '$ruta debería dar 404');
        await respuesta.drain<void>();
      }
    } finally {
      cliente.close();
    }
  }, timeout: const Timeout(Duration(seconds: 30)));

  test('identificar con token deja el escaneo en el historial', () async {
    if (sinBackend()) return;
    final foto = File('../ALMA-Backend/data/fotos_holdout/'
        'DBI_Metformina_clorhidrato_500mg.jpeg');
    if (!foto.existsSync()) {
      markTestSkipped('No está la foto de prueba del backend.');
      return;
    }

    final propio = AlmaApi(baseUrl: url);
    propio.token = await propio.registrar(
      email: 'escaneo$sufijo@uade.edu.ar',
      password: 'secreta123',
      nombre: 'Prueba',
      apellido: 'Escaneo',
    );

    final identificacion = await propio.identificar([
      ImagenCaptura(await foto.readAsBytes(), nombre: 'caja.jpeg'),
    ]);
    expect(identificacion.mensaje, isNotEmpty);

    final historial = await propio.escaneos();
    expect(historial, hasLength(1));
    expect(historial.first.marca, identificacion.marca?.valor);
    expect(historial.first.droga, identificacion.droga?.valor);
    expect(historial.first.dosis, identificacion.dosis?.valor);

    final anonimo = AlmaApi(baseUrl: url);
    final suelta = await anonimo.identificar([
      ImagenCaptura(await foto.readAsBytes(), nombre: 'caja.jpeg'),
    ]);
    expect(suelta.mensaje, isNotEmpty);
    expect(await propio.escaneos(), hasLength(1));

    await propio.borrarEscaneo(historial.first.id);
    expect(await propio.escaneos(), isEmpty);
    await propio.eliminarCuenta();
  }, timeout: const Timeout(Duration(minutes: 3)));
}

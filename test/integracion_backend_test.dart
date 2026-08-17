@Tags(['integracion'])
library;

import 'dart:io';

import 'package:alma_frontend/servicios/api.dart';
import 'package:flutter_test/flutter_test.dart';

/// Recorrido completo contra el backend de verdad, con la base conectada.
///
/// Se saltea solo si el backend no está levantado, para que `flutter test` siga
/// andando sin el; con el backend arriba corre y verifica el contrato de punta
/// a punta. Las cuentas que crea las borra al terminar.
///
/// Para levantar el backend, desde `../ALMA-Backend`:
///   DATABASE_URL="postgresql+psycopg2://alma:alma@localhost:5432/alma" \
///   PYTHONPATH=src .venv/bin/uvicorn alma_api.main:app
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const url = 'http://127.0.0.1:8000';
  // Un email distinto por corrida: el registro da 409 si ya existe.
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

  /// `true` si hay backend con base conectada; si no, saltea el caso.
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

    // Registro: el apellido es obligatorio desde la conexion con la base.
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

    // Repetir el email tiene que dar 409, no un error generico.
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

    // Login con la misma cuenta, probando que el email no distingue mayusculas.
    final token = await api.iniciarSesion(
      email: email.toUpperCase(),
      password: 'secreta123',
    );
    expect(token, isNotEmpty);

    // Historial: arranca vacio y acepta que se lo vacie igual.
    expect(await api.escaneos(), isEmpty);
    await api.vaciarHistorial();

    // Baja de cuenta: despues de esto el token ya no sirve para nada.
    await api.eliminarCuenta();
    await expectLater(
      api.perfil(),
      throwsA(isA<ErrorApi>()
          .having((e) => e.sesionVencida, 'sesionVencida', isTrue)),
    );
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('los endpoints de "mis medicamentos" ya no existen', () async {
    if (sinBackend()) return;
    // El backend eliminó la tabla y las rutas. Si algún día vuelven, este caso
    // falla y avisa que se puede reponer la pantalla.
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
    // Una foto real del conjunto de prueba del backend.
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

    // Lo que importa: el token viajó, así que el backend lo guardó. Es el
    // fallo tipico cuando el historial aparece vacio en la app.
    final historial = await propio.escaneos();
    expect(historial, hasLength(1));
    expect(historial.first.marca, identificacion.marca?.valor);
    expect(historial.first.droga, identificacion.droga?.valor);
    expect(historial.first.dosis, identificacion.dosis?.valor);

    // Y sin token la identificacion funciona igual, pero no se guarda.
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

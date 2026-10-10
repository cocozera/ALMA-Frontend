import 'package:alma_frontend/servicios/actualizacion.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  http.Client publicado(String cuerpo, {int codigo = 200}) =>
      MockClient((_) async => http.Response(cuerpo, codigo));

  const json = '{"build": 12, "version": "1.0.0 (12)", '
      '"apk": "https://ejemplo.test/alma-12.apk"}';

  test('ofrece la version publicada si es mas nueva', () async {
    final nueva =
        await buscarActualizacion(instalado: 11, cliente: publicado(json));
    expect(nueva?.build, 12);
    expect(nueva?.apk, 'https://ejemplo.test/alma-12.apk');
  });

  test('no ofrece nada si ya esta al dia', () async {
    expect(
        await buscarActualizacion(instalado: 12, cliente: publicado(json)),
        isNull);
  });

  test('un archivo roto o sin internet no traba la app', () async {
    expect(
        await buscarActualizacion(
            instalado: 1, cliente: publicado('no es json')),
        isNull);
    expect(
        await buscarActualizacion(
            instalado: 1, cliente: publicado('', codigo: 404)),
        isNull);
    expect(
        await buscarActualizacion(
            instalado: 1,
            cliente: MockClient((_) async => throw Exception('sin red'))),
        isNull);
  });
}

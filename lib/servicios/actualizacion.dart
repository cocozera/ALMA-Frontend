import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:ota_update/ota_update.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../widgets/botones.dart';
import '../widgets/dialogo_opciones.dart';
import 'voz.dart';

/// Donde el CI publica la ultima version: `version.json` junto al APK.
const String urlVersionPublicada = String.fromEnvironment(
  'ALMA_ACTUALIZACIONES_URL',
  defaultValue:
      'https://storage.googleapis.com/alma-apk-9c17c3f7/version.json',
);

/// La version que publico el CI, de `version.json`.
class VersionPublicada {
  const VersionPublicada({
    required this.build,
    required this.nombre,
    required this.apk,
  });

  /// Numero que crece con cada publicacion; es el que se compara.
  final int build;

  /// Como se la nombra, por ejemplo "1.0.0 (12)".
  final String nombre;

  /// URL del APK para descargar.
  final String apk;

  factory VersionPublicada.desdeJson(Map<String, dynamic> json) =>
      VersionPublicada(
        build: (json['build'] as num).toInt(),
        nombre: json['version'] as String? ?? '',
        apk: json['apk'] as String,
      );
}

/// Devuelve la version publicada si es mas nueva que [instalado], o `null`.
///
/// Cualquier falla (sin internet, archivo roto) se toma como "no hay
/// actualizacion": nunca puede trabar el uso normal de la app.
Future<VersionPublicada?> buscarActualizacion({
  required int instalado,
  http.Client? cliente,
  String url = urlVersionPublicada,
}) async {
  final c = cliente ?? http.Client();
  try {
    final respuesta = await c
        .get(Uri.parse(url), headers: {'Cache-Control': 'no-cache'})
        .timeout(const Duration(seconds: 8));
    if (respuesta.statusCode != 200) return null;
    final publicada = VersionPublicada.desdeJson(
        jsonDecode(respuesta.body) as Map<String, dynamic>);
    return publicada.build > instalado ? publicada : null;
  } catch (_) {
    return null;
  } finally {
    if (cliente == null) c.close();
  }
}

/// Se pregunta una sola vez por apertura de la app.
bool _yaSeBusco = false;

/// Al abrir la app: si hay una version nueva, pregunta si instalarla.
///
/// Solo en Android: el APK no aplica a la version web ni a las pruebas.
Future<void> ofrecerActualizacion(BuildContext context) async {
  if (_yaSeBusco || kIsWeb || !Platform.isAndroid) return;
  _yaSeBusco = true;
  final info = await PackageInfo.fromPlatform();
  final nueva = await buscarActualizacion(
      instalado: int.tryParse(info.buildNumber) ?? 0);
  if (nueva == null || !context.mounted) return;

  final instalar = await mostrarOpciones<bool>(
    context,
    titulo: 'Hay una versión nueva de ALMA',
    cuerpo: '¿Querés instalarla? Se descarga y después Android te pide '
        'confirmar.',
    icono: Icons.system_update,
    opciones: const [
      OpcionDialogo(
        texto: 'Instalar',
        icono: Icons.download,
        valor: true,
        estilo: EstiloBoton.afirmativo,
      ),
      OpcionDialogo(
        texto: 'Ahora no',
        icono: Icons.chevron_left,
        valor: false,
        estilo: EstiloBoton.secundarioOscuro,
        semantica: 'Ahora no. Te lo vuelvo a preguntar la próxima vez.',
      ),
    ],
  );
  if (instalar != true || !context.mounted) return;
  _descargar(context, nueva);
}

void _descargar(BuildContext context, VersionPublicada nueva) {
  avisar(context, 'Descargando la versión nueva. Puede tardar un minuto.');
  var anunciado = false;
  late final StreamSubscription<OtaEvent> suscripcion;
  suscripcion = OtaUpdate()
      .execute(nueva.apk, destinationFilename: 'alma.apk')
      .listen((evento) {
    if (!context.mounted) return;
    switch (evento.status) {
      case OtaStatus.DOWNLOADING:
        break;
      case OtaStatus.INSTALLING:
      case OtaStatus.INSTALLATION_DONE:
        if (!anunciado) {
          anunciado = true;
          avisar(context, 'Listo. Confirmá la instalación en la pantalla.');
        }
        suscripcion.cancel();
      case OtaStatus.PERMISSION_NOT_GRANTED_ERROR:
        avisar(
          context,
          'Para actualizar, permití que ALMA instale aplicaciones y volvé a '
          'abrirla.',
        );
        suscripcion.cancel();
      default:
        avisar(context, 'No se pudo descargar la versión nueva. Probá más '
            'tarde.');
        suscripcion.cancel();
    }
  }, onError: (_) {
    if (context.mounted) {
      avisar(context, 'No se pudo descargar la versión nueva. Probá más '
          'tarde.');
    }
  });
}

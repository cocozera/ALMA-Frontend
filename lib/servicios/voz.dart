import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../modelos/identificacion.dart';

/// Voz de la app: hoy via lector de pantalla, mas adelante TTS on-device.
void anunciar(BuildContext contexto, String texto) {
  SemanticsService.sendAnnouncement(
      View.of(contexto), texto, TextDirection.ltr);
}

/// Lo que se dice al terminar una identificacion. El texto lo arma el backend
/// en `mensaje`, con las salvedades ya incorporadas; el armado local es el
/// respaldo por si la respuesta no lo trae.
String textoDeResultado(Identificacion id) {
  if (id.mensaje.isNotEmpty) return id.mensaje;
  if (!id.hayDatos) {
    return 'No se pudo leer con claridad. Volvé a intentar la captura.';
  }
  final salvedades = [...id.advertencias, ...id.alertas].join(' ');
  return '${_datos(id)}${salvedades.isEmpty ? '' : ' $salvedades'}';
}

/// Lo que se dice al repetir una identificacion ya guardada. No se usa
/// `mensaje` porque pide repetir la captura, y esa foto ya no existe.
String textoDeHistorial(Identificacion id) {
  // Las advertencias si van: la salvedad tiene que viajar con el dato.
  final salvedades = id.advertencias.join(' ');
  return '${_datos(id)}${salvedades.isEmpty ? '' : ' $salvedades'}';
}

/// Enumera unicamente los campos que se pudieron leer.
String _datos(Identificacion id) {
  final partes = <String>[];
  if (id.marca?.valor != null) partes.add('Marca ${id.marca!.valor}');
  if (id.droga?.valor != null) partes.add('droga ${id.droga!.valor}');
  if (id.dosis?.valor != null) partes.add('dosis ${id.dosis!.valor}');
  return partes.isEmpty ? 'No se pudo leer ningún dato.' : '${partes.join(', ')}.';
}

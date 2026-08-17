import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../modelos/cuenta.dart';
import '../modelos/identificacion.dart';

/// Voz de la app: hoy via lector de pantalla, mas adelante TTS on-device.
void anunciar(BuildContext contexto, String texto) {
  SemanticsService.sendAnnouncement(
      View.of(contexto), texto, TextDirection.ltr);
}

/// Comunica algo que paso (un error, una confirmacion) por los dos canales.
///
/// El cartel solo no alcanza: quien no ve la pantalla no se entera de que
/// aparecio, asi que ademas se anuncia.
void avisar(BuildContext contexto, String texto) {
  ScaffoldMessenger.of(contexto).showSnackBar(SnackBar(content: Text(texto)));
  anunciar(contexto, texto);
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
  final datos = _datos(
    marca: id.marca?.valor,
    droga: id.droga?.valor,
    dosis: id.dosis?.valor,
  );
  return '$datos${salvedades.isEmpty ? '' : ' $salvedades'}';
}

/// Lo que se dice al repetir un escaneo ya guardado.
///
/// No se usa el `mensaje` de la identificacion original (el backend no lo
/// guarda, y ademas pide repetir la captura de una foto que ya no existe),
/// pero la salvedad sobre la dosis si viaja: tiene que ir pegada al dato.
String textoDeEscaneo(Escaneo escaneo) {
  final datos = _datos(
    marca: escaneo.marca,
    droga: escaneo.droga,
    dosis: escaneo.dosis,
  );
  final sinConfirmar = escaneo.dosis != null && !escaneo.verificado('dosis');
  return sinConfirmar
      ? '$datos La dosis no se pudo confirmar en el registro oficial.'
      : datos;
}

/// Lo que se dice al repetir un medicamento de "mis medicamentos".
String textoDeGuardado(Guardado guardado) => _datos(
      marca: guardado.marca,
      droga: guardado.droga,
      dosis: guardado.dosis,
    );

/// Enumera unicamente los campos que se pudieron leer.
String _datos({String? marca, String? droga, String? dosis}) {
  final partes = <String>[];
  if (marca != null) partes.add('Marca $marca');
  if (droga != null) partes.add('droga $droga');
  if (dosis != null) partes.add('dosis $dosis');
  return partes.isEmpty ? 'No se pudo leer ningún dato.' : '${partes.join(', ')}.';
}

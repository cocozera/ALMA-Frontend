import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../modelos/reporte.dart';
import '../modelos/sesion.dart';
import '../servicios/api.dart';
import '../servicios/voz.dart';
import '../widgets/botones.dart';
import '../widgets/dialogo_opciones.dart';

/// Lo elegido en el dialogo: un dato a reportar, o `campo: null` para retirar
/// el reporte que ya habia.
typedef EleccionReporte = ({CampoReporte? campo});

/// Etiquetas de las opciones: las mismas que encabezan las tarjetas del
/// resultado, para que se reconozca de que dato se habla.
String _etiqueta(CampoReporte campo) => switch (campo) {
      CampoReporte.marca => 'El nombre',
      CampoReporte.droga => 'El principio activo',
      CampoReporte.dosis => 'La dosis',
      CampoReporte.todo => 'Todo',
    };

/// Pregunta que dato estuvo mal. Con [actual] marca el ya reportado y ofrece
/// ademas retirarlo. Devuelve `null` si se cancelo.
Future<EleccionReporte?> mostrarReporte(
  BuildContext context, {
  CampoReporte? actual,
}) {
  return mostrarOpciones<EleccionReporte?>(
    context,
    titulo: '¿Qué dato estuvo mal?',
    // Lo que viaja es solo cual dato fallo: ni la foto ni el texto leido.
    cuerpo: 'Nos sirve para mejorar la lectura. Solo se envía cuál dato '
        'falló.',
    icono: Icons.priority_high,
    colorIcono: ColoresAlma.rojo,
    opciones: [
      for (final campo in CampoReporte.values)
        OpcionDialogo(
          texto: _etiqueta(campo),
          icono: campo == actual
              ? Icons.check_circle
              : Icons.radio_button_unchecked,
          valor: (campo: campo),
          semantica: campo == actual
              ? '${_etiqueta(campo)}. Es lo que reportaste.'
              : _etiqueta(campo),
        ),
      if (actual != null)
        const OpcionDialogo(
          texto: 'Quitar el reporte',
          icono: Icons.undo,
          valor: (campo: null),
          estilo: EstiloBoton.destructivo,
          semantica: 'Quitar el reporte. Para cuando se reportó por error.',
        ),
      const OpcionDialogo(
        texto: 'Cancelar',
        icono: Icons.chevron_left,
        valor: null,
        estilo: EstiloBoton.secundarioOscuro,
      ),
    ],
  );
}

/// Pregunta que dato estuvo mal y lo manda al backend.
///
/// Devuelve como quedo el reporte: el dato elegido, `null` si se retiro, o
/// [actual] sin cambios si se cancelo o fallo el envio. Los dos desenlaces se
/// avisan por cartel y por voz.
Future<CampoReporte?> reportarEscaneo(
  BuildContext context, {
  required int escaneoId,
  CampoReporte? actual,
}) async {
  final eleccion = await mostrarReporte(context, actual: actual);
  if (eleccion == null || !context.mounted) return actual;
  final sesion = Sesion.actual;
  final campo = eleccion.campo;
  try {
    if (campo == null) {
      await sesion.api.retirarReporte(escaneoId);
    } else {
      await sesion.api.reportarEscaneo(escaneoId, campo);
    }
    if (context.mounted) {
      avisar(
        context,
        campo == null
            ? 'Se quitó el reporte.'
            : 'Gracias. ${textoReportado(campo)}',
      );
    }
    return campo;
  } on ErrorApi catch (e) {
    final vencio = await sesion.cerrarSiVencio(e);
    if (context.mounted) {
      avisar(
        context,
        vencio
            ? 'Tu sesión venció. Volvé a iniciar sesión para reportar.'
            : e.mensaje,
      );
    }
    return actual;
  }
}

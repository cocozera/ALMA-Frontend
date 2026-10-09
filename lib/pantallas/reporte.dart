import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../modelos/reporte.dart';
import '../modelos/sesion.dart';
import '../servicios/api.dart';
import '../servicios/voz.dart';
import '../widgets/botones.dart';
import '../widgets/dialogo_opciones.dart';

/// Lo que se dice y se muestra cuando el reporte quedo enviado.
const String textoReportado =
    'Gracias, quedó reportado que la lectura estuvo mal. Lo vamos a usar '
    'para mejorar.';

/// Reporta el escaneo con un solo toque: no se pregunta que dato fallo,
/// porque quien no ve o no lee no tiene por que saberlo. Si ya estaba
/// reportado, ofrece quitar el reporte (por si se toco sin querer).
///
/// Devuelve como quedo: [CampoReporte.todo] si quedo reportado, `null` si se
/// quito, o [actual] sin cambios si se cancelo o fallo el envio.
Future<CampoReporte?> reportarEscaneo(
  BuildContext context, {
  required int escaneoId,
  CampoReporte? actual,
}) async {
  if (actual != null) {
    final quitar = await mostrarOpciones<bool>(
      context,
      titulo: 'Ya reportaste este resultado',
      cuerpo: '¿Querés quitar el reporte?',
      icono: Icons.check_circle,
      colorIcono: ColoresAlma.verde,
      opciones: const [
        OpcionDialogo(
          texto: 'Quitar el reporte',
          icono: Icons.undo,
          valor: true,
          estilo: EstiloBoton.destructivo,
          semantica: 'Quitar el reporte. Para cuando se reportó por error.',
        ),
        OpcionDialogo(
          texto: 'Dejarlo así',
          icono: Icons.chevron_left,
          valor: false,
          estilo: EstiloBoton.secundarioOscuro,
        ),
      ],
    );
    if (quitar != true || !context.mounted) return actual;
    return await quitarReporte(context, escaneoId: escaneoId) ? null : actual;
  }

  final enviado = await _enviar(
    context,
    () => Sesion.actual.api.reportarEscaneo(escaneoId),
  );
  if (!enviado) return null;
  if (!context.mounted) return CampoReporte.todo;

  // El cartel se anuncia solo al abrirse; "Fue sin querer" deshace el toque.
  final deshacer = await mostrarOpciones<bool>(
    context,
    titulo: 'Reporte enviado',
    cuerpo: textoReportado,
    icono: Icons.check_circle,
    colorIcono: ColoresAlma.verde,
    opciones: const [
      OpcionDialogo(
        texto: 'Aceptar',
        icono: Icons.check,
        valor: false,
        estilo: EstiloBoton.afirmativo,
      ),
      OpcionDialogo(
        texto: 'Fue sin querer',
        icono: Icons.undo,
        valor: true,
        estilo: EstiloBoton.secundarioOscuro,
        semantica: 'Fue sin querer. Quita el reporte.',
      ),
    ],
  );
  if (deshacer != true || !context.mounted) return CampoReporte.todo;
  return await quitarReporte(context, escaneoId: escaneoId)
      ? null
      : CampoReporte.todo;
}

/// Quita el reporte de un escaneo y lo avisa. Devuelve si se pudo.
Future<bool> quitarReporte(
  BuildContext context, {
  required int escaneoId,
}) async {
  final ok = await _enviar(
    context,
    () => Sesion.actual.api.retirarReporte(escaneoId),
  );
  if (ok && context.mounted) avisar(context, 'Se quitó el reporte.');
  return ok;
}

/// Hace la llamada y, si falla, lo avisa por cartel y por voz.
Future<bool> _enviar(
  BuildContext context,
  Future<void> Function() llamada,
) async {
  final sesion = Sesion.actual;
  try {
    await llamada();
    return true;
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
    return false;
  }
}
